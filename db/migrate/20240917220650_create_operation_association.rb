class CreateOperationAssociation < ActiveRecord::Migration[6.1]
  def change
    create_table :operation_associations do |t|
      t.string :unit
      t.float :proportion
      t.references :operation, foreign_key: true
      t.references :product, foreign_key: true
      t.timestamps
    end
  end
end
