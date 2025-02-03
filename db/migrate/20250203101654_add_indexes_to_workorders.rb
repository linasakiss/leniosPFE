class AddIndexesToWorkorders < ActiveRecord::Migration[6.1]
  def change
    add_index :workorders, :status
    add_index :workorders, :updated_at
    add_index :workorders, %i[status updated_at]
  end
end
