class Transaction < ApplicationRecord
  belongs_to :warehouse
  belongs_to :product

  enum transaction_type: [:in, :out]

  after_create :update_product_count

  def update_product_count
    if transaction_type == 'in'
      product.quantity += self.quantity
    elsif transaction_type == 'out'
      product.quantity -= quantity
    end
    product.save
  end 
end
