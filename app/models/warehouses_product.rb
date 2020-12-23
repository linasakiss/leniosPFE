class WarehousesProduct < ApplicationRecord
  belongs_to :warehouse
  belongs_to :product

  def safe_destroy(user)
    Transaction.create(transaction_type: 'out', product: product, quantity: quantity, warehouse: warehouse, user: user, date: Time.zone.now, note: I18n.t('model.warehouses_product.product_deleted_from_warehouse'))
    destroy
  end
end
