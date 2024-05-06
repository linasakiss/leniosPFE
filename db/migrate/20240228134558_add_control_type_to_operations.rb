class AddControlTypeToOperations < ActiveRecord::Migration[6.1]
  def change
    add_column :operations, :control_type, :string
  end
end
