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

    def self.product_finder(product_name, current_company, warehouse, transaction)
      if product_name.present?
        product = current_company.products.find_by(name: product_name)
        return redirect_to warehouse, alert: "L'article choisit n'a pas été trouvé. Veuillez tout d'abbord l'ajouter au systeme" if product.blank?
        transaction.product = product
      end
      product
    end
  end
end
