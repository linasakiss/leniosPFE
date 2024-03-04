class CreateBomAndTheirDependencies < ActiveRecord::Migration[6.1]
  def up
    create_table :boms do |t|
      t.string :name
      t.string :reference
      t.boolean :deleted, default: false
      t.integer :status, default: 0
      t.references :product, null: true, foreign_key: true

      t.timestamps
    end

    add_reference :productions, :bom, null: true, foreign_key: true
    add_reference :associations, :bom, null: true, foreign_key: true
    add_column :workorders, :bom_reference, :string
    add_column :productions, :bom_reference, :string
    add_reference :workorders, :bom, null: true, foreign_key: true
    add_reference :operations, :bom, null: true, foreign_key: true
    add_index :boms, :reference, unique: true, where: "reference IS NOT NULL AND reference != ''"

    migrate_old_boms
  end

  def down
    remove_index :boms, column: :reference
    remove_reference :productions, :bom, foreign_key: true
    remove_reference :associations, :bom, foreign_key: true
    remove_reference :workorders, :bom, foreign_key: true
    remove_reference :operations, :bom, foreign_key: true
    remove_column :workorders, :bom_reference, :string
    remove_column :productions, :bom_reference, :string

    drop_table :boms
  end

  def migrate_old_boms
    Product.all.each do |product|
      bom = product.boms.new(name: product.name, status: 2)
      bom.save!

      next if product.final_product_associations.count.zero? && product.operations.count.zero? && product.productions.count.zero?

      product.final_product_associations.update_all(bom_id: bom.id)
      product.productions.update_all(bom_id: bom.id)
      product.operations.update_all(bom_id: bom.id)
    end
  end
end
