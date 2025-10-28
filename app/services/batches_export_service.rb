class BatchesExportService
  require 'axlsx'

  def initialize(state, batches = Batch.includes(:product).order('products.reference ASC, batches.created_at ASC'))
    @batches = batches
    @state = state
  end

  def call
    Axlsx::Package.new do |p|
      styles = p.workbook.styles
      header_style = styles.add_style(b: true, bg_color: 'E5E7EB', alignment: { horizontal: :center })
      centered = styles.add_style(alignment: { horizontal: :center })
      # currency_style = styles.add_style(num_fmt: 5, alignment: { horizontal: :center })

      p.workbook.add_worksheet(name: @state.to_s.capitalize) do |sheet|
        # Header
        sheet.add_row [
          I18n.t('backend.batches.export.headers.product_ref'),
          I18n.t('backend.batches.export.headers.product_name'),
          I18n.t('backend.batches.export.headers.batch'),
          I18n.t('backend.batches.export.headers.available_qty'),
          I18n.t('backend.batches.export.headers.batch_unit_price'),
          I18n.t('backend.batches.export.headers.batch_total_value')
        ], style: header_style

        # Rows grouped by product
        @batches.group_by(&:product).each do |product, batches|
          batches.each do |batch|
            total_value = batch.quantity.to_f * batch.unit_price.to_f
            sheet.add_row [
              product.reference,
              product.name,
              batch.number,
              batch.unallocated_quantity,
              batch.unit_price,
              total_value
            ], style: centered
          end
        end
      end
    end
  end
end
