class Production < ApplicationRecord
  belongs_to :product
  belongs_to :user
  belongs_to :company
  belongs_to :order, optional: true
  belongs_to :machine, optional: true

  after_create :update_stock_quantities

  def update_stock_quantities
    product.transactions.create!(transaction_type: 'in', quantity: quantity, warehouse: product.warehouses.first, order: order, user: user)
    product.final_product_associations.each do |association|
      component = association.component
      component.transactions.create!(transaction_type: 'out', quantity: quantity * association.proportion, warehouse: component.warehouses.first, order: order, user: user)
    end
  end
end
