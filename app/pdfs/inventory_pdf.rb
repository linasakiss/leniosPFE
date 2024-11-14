class InventoryPdf < Prawn::Document
  def initialize(document, current_company, buy_price, sell_price, range_1, range_2)
    super(margin: [50, 50, 50, 70])
    @current_company = current_company
    @inventory = document
    @inventory_number = document.number
    @inventory_date = document.date
    @warehouse = Warehouse.undeleted_warehouse.find(document.warehouse_id)
    @products = @warehouse.products
    @inventory_items = document.inventory_items
    @current_company = current_company
    @buy_price = buy_price
    @sell_price = sell_price
    # @@bad_values = bad_values
    @@bad_values_range_1 = range_1
    @@bad_values_range_2 = range_2

    product_name = I18n.t('activerecord.pdfs.inventory_pdf.product_name')
    quantity = I18n.t('activerecord.pdfs.inventory_pdf.quantity')
    buy_prices = I18n.t('activerecord.pdfs.inventory_pdf.buy_price')
    sell_prices = I18n.t('activerecord.pdfs.inventory_pdf.sell_price')
    total_cost_price = I18n.t('activerecord.pdfs.inventory_pdf.total_cost_price')
    stock_physique = I18n.t('activerecord.pdfs.inventory_pdf.stock_physique')
    theoretical_stock = I18n.t('activerecord.pdfs.inventory_pdf.theoretical_stock')
    ecart = I18n.t('activerecord.pdfs.inventory_pdf.ecart')
    precision = I18n.t('activerecord.pdfs.inventory_pdf.precision')
    comment = I18n.t('activerecord.pdfs.inventory_pdf.comment')
    @d = if @buy_price.present? == false && @sell_price.present? == false
           [[product_name, stock_physique, theoretical_stock, ecart, precision, comment]]
         elsif @buy_price.present? == false
           [[product_name, sell_prices, stock_physique, theoretical_stock, ecart, precision, comment]]
         elsif @sell_price.present? == false
           [[product_name, buy_prices, stock_physique, theoretical_stock, ecart, precision, comment]]
         else
           [[product_name, buy_prices, sell_prices, stock_physique, theoretical_stock, ecart, precision, comment]]
         end
    @header_size = 18
    @label_size = 12
    @caption_size = 10
    @text_size = 11
    title
    other_info
  end

  def title
    stroke_horizontal_rule
    pad(10) { text "#{I18n.t('activerecord.pdfs.inventory_pdf.inventory')} : #{@inventory_number}", style: :bold, size: @header_size, align: :center }
    stroke_horizontal_rule
    move_down 5
  end

  def other_info
    # TO IMPORT THE LOGO OF THE COMPANY
    # logo = "#{Rails.root}/app/pdfs/Pictures/logoBlockbrainsPetit.png"
    # image logo
    move_down 50
    float do
      bounding_box([0, cursor], width: 200) do
        font ('Helvetica') do
          indent(15) do
            pad(12) { text @inventory_number.to_s, align: :left, size: @label_size }
            float { text "#{I18n.t('activerecord.pdfs.inventory_pdf.warehouse_name')} : " "#{@warehouse.name}\n", align: :left, size: @caption_size, style: :bold }
          end
        end
        indent(15) do
          float { text "\n \n #{I18n.t('activerecord.pdfs.inventory_pdf.date')} : " "#{@inventory_date}", align: :left, size: @caption_size }
        end
        move_down 50
        stroke_bounds
      end
    end
    @inventory_items.each do |inventory|
      buy_price = inventory.product.buy_price || 'N/A'
      sell_price = inventory.product.sell_price || 'N/A'
      if @buy_price.present? == false && @sell_price.present? == false
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @buy_price.present? == false && sell_price != 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", "#{sell_price * inventory.quantity} (#{inventory.product.sell_price}) P.U", inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @buy_price.present? == false && sell_price == 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", sell_price, inventory.quantity]
      elsif @sell_price.present? == false && buy_price != 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", "#{buy_price * inventory.quantity} (#{inventory.product.buy_price}) P.U", inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @sell_price.present? == false && buy_price == 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", buy_price, inventory.quantity]
      elsif @buy_price.present? == true && @sell_price.present? == true && buy_price != 'N/A' && sell_price != 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", "#{buy_price * inventory.quantity} (#{inventory.product.buy_price}) P.U", "#{sell_price * inventory.quantity} (#{inventory.product.sell_price}) P.U", inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @buy_price.present? == true && @sell_price.present? == true && buy_price != 'N/A' && sell_price == 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", "#{buy_price * inventory.quantity} (#{inventory.product.buy_price}) P.U", sell_price.to_s, inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @buy_price.present? == true && @sell_price.present? == true && buy_price == 'N/A' && sell_price != 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", buy_price.to_s, "#{sell_price * inventory.quantity} (#{inventory.product.sell_price}) P.U", inventory.quantity, inventory.difference_previous_async, inventory.theoretical_stock_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      elsif @buy_price.present? == true && @sell_price.present? == true && buy_price == 'N/A' && sell_price == 'N/A'
        @d << ["#{inventory.product.name}\n#{inventory.product.reference.presence || 'N/A'}", buy_price.to_s, sell_price.to_s, inventory.quantity, inventory.theoretical_stock_previous_async, inventory.difference_previous_async, "#{inventory.balance_accuracy}%", inventory.comment]
      end
    end
    move_down 200

    table_data = [
      [Prawn::Table::Cell::Text.new([0, 0],
                                    content: 'Title', align: :center,
                                    inline_format: true, size: 12, font_size: :bold)], @d
    ]
    if @@bad_values_range_1.present? && @@bad_values_range_2.present?
      table(@d, header: true) do
        row(0).font_style = :bold
        # values = cells.columns(1..2).rows(1..-1)
        quantity_values = cells.columns(-1).rows(1..-1)
        good_quantity = quantity_values.filter do |cell|
          cell.content.to_i <= @@bad_values_range_2.to_i && cell.content.to_i >= @@bad_values_range_1.to_i
        end
        good_quantity.background_color = 'AAFFAA'

        bad_quantity = quantity_values.filter do |cell|
          cell.content.to_i < @@bad_values_range_1.to_i || cell.content.to_i > @@bad_values_range_2.to_i
        end
        bad_quantity.background_color = 'FFAAAA'
      end
    else
      table(@d, header: true) do
        row(0).font_style = :bold
      end
    end
    move_down 100
    footer
  end

  def line_items(length)
    table line_item_rows do
      row(0).font_style = :bold
      row(0).font = 'Helvetica'
      row(0).color = 'DDDDDD'
      columns(1..3).align = :right
      self.row_colors = %w[DDDDDD FFFFFF]
      self.column_widths = [340, 140]
      row(0..length).size = @text_size
      row(0..length).padding = 10
      row(0).size = @title_size
      self.header = true
    end
  end

  def footer
    stroke_horizontal_rule
    move_down 10

    total = 0.0
    @inventory_items.map do |inventory|
      total = inventory.quantity + total
    end
    text "#{I18n.t('activerecord.pdfs.inventory_pdf.total_quantity')} : " "#{total}", style: :bold, size: 10

    total_amount = 0.0
    @inventory_items.map do |inventory|
      if inventory.quantity && inventory.product.buy_price
        buy_price_amount =  inventory.product.buy_price * inventory.quantity || 0.0
        total_amount = buy_price_amount + total_amount
      else
        buy_price_amount = 0.0
        total_amount = buy_price_amount + total_amount
      end
    end
    if @buy_price.present?
      text "\n #{I18n.t('activerecord.pdfs.inventory_pdf.total_buy_price')} : " "#{total_amount}", style: :bold, size: 10, align: :left, kerning: true
    end

    total_sell_price = 0.0
    @inventory_items.map do |inventory|
      if inventory.quantity && inventory.product.sell_price
        sell_price_amount =  inventory.product.sell_price * inventory.quantity || 0.0
        total_sell_price = sell_price_amount + total_sell_price
      else
        sell_price_amount = 0.0
        total_sell_price = sell_price_amount + total_sell_price
      end
    end
    if @sell_price.present?
      text "\n #{I18n.t('activerecord.pdfs.inventory_pdf.total_sell_price')} : " "#{total_sell_price}", style: :bold, size: 10, align: :left, kerning: true
    end
  end
end
