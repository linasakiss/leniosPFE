class CreateOperations < ActiveRecord::Migration[5.2]
  def change
    create_table :operations do |t|
      t.string :name
      t.integer :operation_type
      t.integer :step
      t.references :product, foreign_key: true

      t.timestamps
    end

    create_table :operations_machines do |t|
      t.boolean :default
      t.float :batch_size
      t.float :batch_duration
      t.references :operation, foreign_key: true
      t.references :machine, foreign_key: true

      t.timestamps
    end
  end
end
