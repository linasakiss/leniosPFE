class AddWorkorderToProductions < ActiveRecord::Migration[5.2]
  def change
    add_reference :productions, :workorder, foreign_key: true
    add_column    :workorders, :internal, :boolean, default: false

    add_index :workorders, :internal
  end
end
