module Transactions
  class Updater
    def self.reset_quantities(transaction)
      warehouse_product = WarehousesProduct.find_or_create_by(warehouse: transaction.warehouse, product: transaction.product)
      if transaction.transaction_type == 'in'
        transaction.product.quantity -= transaction.quantity
        warehouse_product.quantity -= transaction.quantity
        transaction.product.save
        warehouse_product.save
      elsif transaction.transaction_type == 'out'
        transaction.product.quantity += transaction.quantity
        warehouse_product.quantity += transaction.quantity
        transaction.product.save
        warehouse_product.save
      end
    end

    def self.product_finder(product_name, transaction)
      if product_name.present?
        product = Product.find_by(name: product_name)
        transaction.product = product
      end
      product
    end

    def self.remaining_quantity(transaction, old_value)
      old_transactions = Transaction.where(product_id: transaction.product.id, warehouse_id: transaction.warehouse.id).where('transactions.date >= ?', transaction.date)
      new_value = transaction.quantity
      if transaction.transaction_type == 'in'
        diff = new_value - old_value
      elsif transaction.transaction_type == 'out'
        diff = old_value - new_value
      end
      old_transactions.each do |t|
        t.update_column(:remaining_quantity, t.remaining_quantity + diff)
      end
    end
  end
end
