class WarehouseQuantityPdf < Prawn::Document
  def initialize(current_company)
    super(margin: [50, 50, 50, 70])
    @current_company = current_company

    @current_date = Time.zone.now.strftime('%FT%R')

    @warehouses_products = WarehousesProduct.includes(:product, :warehouse).order(warehouse_id: :asc).all
    @warehouses_names = Warehouse.undeleted_warehouse.pluck(:name)

    product_name = I18n.t('activerecord.pdfs.warehouse_products_pdf.product_name')
    quantity = I18n.t('activerecord.pdfs.warehouse_products_pdf.quantity')
    product_reference = I18n.t('activerecord.pdfs.warehouse_products_pdf.product_reference')
    warehouse_name = I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_name')
    warehouse_parent = I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_parent_name')
    warehouse_id = I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_id')

    @d = [[product_reference, product_name, warehouse_parent, warehouse_name, warehouse_id, quantity]]
    @header_size = 18
    @label_size = 12
    @caption_size = 10
    @text_size = 11
    title
    other_info
  end

  def title
    stroke_horizontal_rule
    pad(10) { text "#{I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouses_overview')}: #{@current_date}", style: :bold, size: @header_size, align: :center }
    stroke_horizontal_rule
    move_down 5
  end

  def other_info
    move_down 50
    float do
      bounding_box([0, cursor], width: 300) do
        font('Helvetica') do
          indent(15) do
            pad(12) { text "#{I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouses_count')}: #{@warehouses_names.count} \n #{I18n.t('activerecord.pdfs.warehouse_products_pdf.products_count')}: #{@warehouses_products.count}", align: :left, size: @label_size }
            float { text "#{I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouses_list')}:  #{@warehouses_names}\n", align: :left, size: @caption_size, style: :bold }
          end
        end
        indent(15) do
          float { text "\n \n Date :  #{@current_date}", align: :left, size: @caption_size }
        end
        move_down 50
        stroke_bounds
      end
    end
    @warehouses_products.each do |warehouse_product|
      if warehouse_product.quantity.positive?
        @d << [warehouse_product.product.reference, warehouse_product.product.name, warehouse_product.warehouse.parent&.name || 'NAN', warehouse_product.warehouse.name, warehouse_product.warehouse.id, warehouse_product.product.quantity]
      end
    end
    move_down 200

    table(@d, column_widths: [100, 100, 60, 80, 40, 80], header: true) do
      row(0).font_style = :bold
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
  end
end
