class CreateMachines < ActiveRecord::Migration[5.2]
  def change
    create_table :machines do |t|
      t.string :name
      t.string :description
      t.references :company
      t.timestamps
    end
  end
end
