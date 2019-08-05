class DeliveryNotePdf < Prawn::Document
  def initialize(document, current_company)
    super(margin: [50, 50, 50, 70])
    @delivery_note = document
    @current_company = current_company
    @header_size = 18
    @label_size = 12
    @caption_size = 10
    @text_size = 11
    # title
    other_info
    render_file "Bon_de_livraison_#{@delivery_note.beautiful_number}.pdf"
  end

  def title
    stroke_horizontal_rule
    pad(10) { text "#{I18n.t('activerecord.models.delivery_note')} #{Prawn::BASEDIR}", style: :bold, size: @header_size }
    stroke_horizontal_rule
    move_down 5
    text "#{@delivery_note.beautiful_number}", size: @label_size, align: :center
  end

  def other_info
    # TO IMPORT THE LOGO OF THE COMPANY
    # logo = "#{Rails.root}/app/pdfs/Pictures/logoBlockbrainsPetit.png"
    # image logo
    canvas do
      # fill_circle [bounds.left, bounds.top], 30
      # fill_circle [bounds.right, bounds.top], 30
      # fill_circle [bounds.right, bounds.bottom], 30
      # fill_circle [0, 0], 30
    end
    move_down 50
    float do
      bounding_box([0, cursor], width: 200) do
        font ('Helvetica') do
          indent(15) do
            pad(12) { text "#{I18n.t('activerecord.models.customer').to_s}", align: :left, size: @label_size }
            float { text "#{@delivery_note&.order&.customer&.name}\n", align: :left, size: @caption_size, style: :bold }
          end
        end
        indent(15) do
          float { text "\n#{@delivery_note&.order&.customer&.email}", align: :left, size: @caption_size }
        end
        move_down 50
        indent(15) do
          float { text "#{I18n.t('activerecord.pdfs.delivery_note_pdf.order_number')}\n", size: @caption_size }
          float { text "\n#{@delivery_note&.order&.beautiful_number}\n\n", size: @caption_size, style: :bold }
        end
        stroke_bounds
      end
    end

    formatted_text_box [
      { text: "#{I18n.t('backend.delivery_notes.show.warehouse_shop')}", size: @label_size, align: :left, kerning: true },
      { text: "\t\s#{@delivery_note.warehouse.name}\n", size: @label_size, align: :right, kerning: true, styles: [:bold] },
      { text: "#{I18n.t('activerecord.pdfs.delivery_note_pdf.total_quantity')} :", size: @label_size, align: :left, kerning: true },
      { text: "\t\s#{show_total}", size: @label_size, align: :right, kerning: true, styles: [:bold] }
    ], at: [0, 480]
    stroke do
      pad(20) { text "#{I18n.t('activerecord.models.delivery_note')}", style: :bold, size: @header_size, align: :right }
      horizontal_line 266, 500, at: 590
    end
    formatted_text_box [
      { text: "#{I18n.t('activerecord.models.company')}", size: @label_size, align: :right, leading: 10, kerning: true },
      { text: "#{@current_company.name} \n", size: @label_size, align: :right, styles: [:bold], kerning: true },
      { text: "#{I18n.t('activerecord.pdfs.delivery_note_pdf.delivery_note_number')}", size: @label_size, align: :right, leading: 10, kerning: true },
      { text: "\t##{@delivery_note.beautiful_number} \n", size: @label_size, align: :right, styles: [:bold], kerning: true },
      { text: "#{I18n.t('activerecord.attributes.delivery_note.date')}", size: 14, kerning: true },
      { text: "\t\s#{@delivery_note&.duedate}", styles: [:bold], size: @label_size, kerning: true }
    ], at: [266, 570]
    move_down 150
    length = @delivery_note.transactions.count
    line_items(length)
    move_down 200
    footer
  end

  def line_items(length)
    table line_item_rows do
      row(0).font_style = :bold
      row(0).font = 'Helvetica'
      row(0).color = 'DDDDDD'
      columns(1..3).align = :right
      self.row_colors = ['DDDDDD', 'FFFFFF']
      self.column_widths = [340, 140]
      row(0..length).size = @text_size
      row(0..length).padding = 10
      row(0).size = @title_size
      self.header = true
    end
  end

  def line_item_rows
    [["#{I18n.t('activerecord.pdfs.delivery_note_pdf.product_designation')}", "#{I18n.t('activerecord.pdfs.delivery_note_pdf.quantity') }"]] +
    @delivery_note.transactions.map do |tran|
      [tran.product.name, tran.quantity]
    end
  end

  def show_total
    total = 0
    [["#{I18n.t('activerecord.pdfs.delivery_note_pdf.product_designation')}", "#{I18n.t('activerecord.pdfs.delivery_note_pdf.quantity') }"]] +
    @delivery_note.transactions.map do |tran|
      [tran.product.name, tran.quantity]
      total += tran.quantity
    end
    return total
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "#{I18n.t('activerecord.attributes.delivery_note.note')}: #{@delivery_note.note}", style: :bold, size: 14
  end
end
