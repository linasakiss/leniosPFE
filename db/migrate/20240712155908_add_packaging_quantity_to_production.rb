class AddPackagingQuantityToProduction < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :packaging_quantity, :float, default: 0.0
    add_column :productions, :quantity_type, :string, default: ''
  end
end
