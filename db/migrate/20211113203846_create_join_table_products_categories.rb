class CreateJoinTableProductsCategories < ActiveRecord::Migration[5.2]
  def up
    add_column :product_categories, :uuid, :uuid, default: 'uuid_generate_v4()', null: false, index: true
    create_table :products_categories do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.uuid :product_uuid, foreign_key: true
      t.uuid :product_category_uuid, foreign_key: true
      t.bigint :company_id

      t.timestamps
    end
    current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    Product.where.not(product_category_id: nil).each do |product|
      ProductsCategory.create!(product_uuid: product.uuid, product_category_uuid: product.product_category.uuid, company_id: current_company.id)
    end
  end

  def down
    remove_column :product_categories, :uuid, :uuid
    drop_table :products_categories
  end
end
