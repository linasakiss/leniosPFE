class CreateCustomProperties < ActiveRecord::Migration[5.2]
  def change
    create_table :custom_properties do |t|
      t.string :label, unique: true
      t.string :internal_name
      t.string :related_model
      t.integer :field_type, default: 0, null: false
      t.boolean :required, default: false
      t.timestamps
    end

    add_index :custom_properties, :label, unique: true
  end
end
