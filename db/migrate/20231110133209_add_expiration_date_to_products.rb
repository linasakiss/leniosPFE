class AddExpirationDateToProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :expiration_date, :integer
  end
end
