class CreateOperatorAllocationsMachines < ActiveRecord::Migration[6.1]
  def change
    create_table :operator_allocations_machines do |t|
      t.references :operator_allocation, null: false, foreign_key: true
      t.references :machine, null: false, foreign_key: true

      t.timestamps
    end
  end
end
