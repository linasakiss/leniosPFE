class AddMissingIndexes < ActiveRecord::Migration[6.1]
  def change
    add_index :associations, :component_id
    add_index :associations, :final_product_id
    add_index :batches, :printer_id
    add_index :company_users, %i[company_id user_id]
    add_index :dashboard_panels, :machine_id
    add_index :delivery_notes, :company_id
    add_index :delivery_notes, :order_id
    add_index :delivery_notes, :warehouse_id
    add_index :downtimes, :parent_downtime_id
    add_index :integrations, %i[id type]
    add_index :machines, :area_id
    add_index :panels, :dashboard_id
    add_index :products, :foreign_portal_id
    add_index :products_categories, :product_category_uuid
    add_index :products_categories, :product_uuid
    add_index :products_categories, %i[product_category_uuid product_uuid], name: 'idx_prod_cats_on_category_uuid_and_product_uuid'
    add_index :quality_checks, :production_id
    add_index :sensors, %i[id type]
    add_index :transactions, :batch_id
    add_index :transactions, :delivery_note_id
    add_index :transactions, :user_id
    add_index :transactions, :warehouse_id
    add_index :users, :company_id
    add_index :workorders, :demand_line_item_id
  end
end
