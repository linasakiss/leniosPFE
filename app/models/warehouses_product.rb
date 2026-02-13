# app/models/warehouses_product.rb
class WarehousesProduct < ApplicationRecord
  include SpreadsheetArchitect
  belongs_to :warehouse, counter_cache: true
  belongs_to :product

  after_commit :reset_and_calculate_global_stock, on: :destroy
  def reset_and_calculate_global_stock
    product.reset_and_calculate_global_stock
    product.save!
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    result = result.includes(:product)
    if params[:product_id].present?
      result = result.where(product_id: params[:product_id])
    end
    if params[:product_category_id].present?
      result = result.joins(product: :products_categories).where(products_categories: { product_category_uuid: params[:product_category_id] })
    end
    if params[:search].present?
      result = result.joins(:product).where('products.name ILIKE :q OR products.reference ILIKE :q', q: "%#{params[:search].strip}%")
    end

    result
  end

  def safe_destroy(user)
    Transaction.create(transaction_type: 'out', product: product, quantity: quantity, warehouse: warehouse, user: user, date: Time.zone.now, note: I18n.t('model.warehouses_product.product_deleted_from_warehouse'))
    destroy
  end

  def spreadsheet_columns
    ### Column format is: [Header, Cell Data / Method (if symbol) to Call on each Instance, (optional) Cell Type]
    [
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.product_reference'), product.reference],
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.product_name'), product.name],
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_id'), warehouse.id],
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_name'), warehouse.name],
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.warehouse_parent_name'), warehouse.parent&.name],
      [I18n.t('activerecord.pdfs.warehouse_products_pdf.quantity'), quantity]
    ]
  end
end
