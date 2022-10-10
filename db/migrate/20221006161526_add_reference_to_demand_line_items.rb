class AddReferenceToDemandLineItems < ActiveRecord::Migration[5.2]
  def change
    add_column :demand_line_items, :reference, :string
  end
end
