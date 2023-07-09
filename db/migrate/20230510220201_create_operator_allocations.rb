class CreateOperatorAllocations < ActiveRecord::Migration[6.1]
  def change
    create_table :operator_allocations do |t|
      t.references :operator, null: false, foreign_key: true
      t.references :function, null: false, foreign_key: true
      t.references :machine, foreign_key: true
      t.references :shift, foreign_key: true
      t.datetime :from
      t.datetime :to
      t.boolean :absent, default: false
      t.float :duration

      t.timestamps
    end

    add_index :operator_allocations, :absent
  end
end
