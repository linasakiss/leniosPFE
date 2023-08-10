class AddProductToPackagings < ActiveRecord::Migration[6.1]
  def change
    remove_column :packagings, :product_id, :integer
    add_reference :packagings, :product, foreign_key: true
  end
end
