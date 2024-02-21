class AddUrlToPrinters < ActiveRecord::Migration[6.1]
  def change
    add_column :printers, :url, :string
  end
end
