class CreateBomAndTheirDependencies < ActiveRecord::Migration[6.1]
  def change
    create_table :boms do |t|
      t.string :name
      t.string :reference
      t.references :product, null: true, foreign_key: true

      t.timestamps
    end

    add_reference :productions, :bom, null: true, foreign_key: true
    add_reference :associations, :bom, null: true, foreign_key: true
    add_column :workorders, :bom_reference, :string
    add_column :productions, :bom_reference, :string
    add_reference :workorders, :bom, null: true, foreign_key: true
    add_reference :operations, :bom, null: true, foreign_key: true
    add_column :boms, :deleted, :boolean, default: false
    migrate_old_boms
  end

  def up
    drop_table :boms

    remove_reference :productions, :bom, foreign_key: true
    remove_reference :associations, :bom, foreign_key: true
    remove_column :workorders, :bom_reference, :string
    remove_column :productions, :bom_reference, :string
    remove_reference :workorders, :bom, foreign_key: true
    remove_reference :operations, :bom, foreign_key: true
    remove_column :boms, :deleted, :boolean, default: false
  end

  def migrate_old_boms
    Product.all.each do |product|
      next if product.final_product_associations.count.zero?

      bom = product.boms.new(name: product.name)
      bom.save!

      product.final_product_associations.each do |association|
        bom.associations.create(association.attributes.except('id'))
      end

      product.productions.update_all(bom_id: bom.id)
      product.operations.update_all(bom_id: bom.id)
    end
  end
end
