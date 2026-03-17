# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 2026_02_18_110000) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "hstore"
  enable_extension "plpgsql"
  enable_extension "uuid-ossp"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum", null: false
    t.datetime "created_at", null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "adminusers", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "firstname", default: "", null: false
    t.string "lastname", default: "", null: false
    t.index ["email"], name: "index_adminusers_on_email", unique: true
    t.index ["reset_password_token"], name: "index_adminusers_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_adminusers_on_unlock_token", unique: true
  end

  create_table "alerts", force: :cascade do |t|
    t.integer "max_value"
    t.integer "min_value"
    t.integer "threshold"
    t.string "alert_type"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.string "alertable_type"
    t.bigint "alertable_id"
    t.integer "notified_user_ids", default: [], array: true
    t.boolean "activated"
    t.index ["alertable_type", "alertable_id"], name: "index_alerts_on_alertable"
  end

  create_table "allocated_products", force: :cascade do |t|
    t.bigint "product_id"
    t.bigint "workorder_id"
    t.bigint "association_id"
    t.bigint "batch_id"
    t.float "quantity", default: 0.0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "iteration_id"
    t.index ["association_id"], name: "index_allocated_products_on_association_id"
    t.index ["batch_id"], name: "index_allocated_products_on_batch_id"
    t.index ["iteration_id"], name: "index_allocated_products_on_iteration_id"
    t.index ["product_id"], name: "index_allocated_products_on_product_id"
    t.index ["workorder_id"], name: "index_allocated_products_on_workorder_id"
  end

  create_table "apps", force: :cascade do |t|
    t.string "name", default: "", null: false
    t.string "api_key", default: "", null: false
    t.string "access_token", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_apps_on_user_id"
    t.index ["uuid"], name: "index_apps_on_uuid"
  end

  create_table "area_downtime_categories", force: :cascade do |t|
    t.bigint "area_id", null: false
    t.bigint "downtime_category_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["area_id"], name: "index_area_downtime_categories_on_area_id"
    t.index ["downtime_category_id"], name: "index_area_downtime_categories_on_downtime_category_id"
  end

  create_table "areas", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.jsonb "settings"
    t.integer "sort"
  end

  create_table "associations", id: :serial, force: :cascade do |t|
    t.integer "component_id"
    t.integer "final_product_id"
    t.float "proportion"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "unit", default: "pcs"
    t.boolean "wastable", default: false
    t.boolean "variable_consumption", default: false
    t.boolean "scrapable", default: false
    t.boolean "flat"
    t.boolean "non_conformity_consumable", default: false
    t.boolean "global_waste_consumable"
    t.bigint "bom_id"
    t.string "reference"
    t.float "sequence"
    t.float "tolerance", default: 0.0
    t.integer "order"
    t.boolean "reusable"
    t.jsonb "custom_properties", default: {}, null: false
    t.bigint "operation_id"
    t.index ["bom_id"], name: "index_associations_on_bom_id"
    t.index ["component_id"], name: "index_associations_on_component_id"
    t.index ["final_product_id"], name: "index_associations_on_final_product_id"
    t.index ["operation_id"], name: "index_associations_on_operation_id"
  end

  create_table "batch_groups", force: :cascade do |t|
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "number"
    t.float "quantity"
    t.float "locked_quantity"
    t.bigint "supplier_id"
    t.datetime "expiration_date"
    t.datetime "production_date"
    t.bigint "product_id"
    t.jsonb "details"
    t.bigint "packaging_id"
    t.bigint "batch_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.string "code"
    t.bigint "warehouse_id"
    t.index ["batch_id"], name: "index_batch_groups_on_batch_id"
    t.index ["packaging_id"], name: "index_batch_groups_on_packaging_id"
    t.index ["product_id"], name: "index_batch_groups_on_product_id"
    t.index ["supplier_id"], name: "index_batch_groups_on_supplier_id"
    t.index ["uuid"], name: "index_batch_groups_on_uuid", unique: true
    t.index ["warehouse_id"], name: "index_batch_groups_on_warehouse_id"
  end

  create_table "batches", force: :cascade do |t|
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "number"
    t.float "quantity", default: 0.0
    t.float "locked_quantity", default: 0.0
    t.bigint "supplier_id"
    t.datetime "expiration_date"
    t.datetime "production_date"
    t.bigint "product_id"
    t.jsonb "details"
    t.bigint "batch_group_id"
    t.string "code"
    t.string "foreign_number"
    t.string "printer_id"
    t.string "reference"
    t.jsonb "custom_properties", default: {}, null: false
    t.datetime "created_at", precision: 6
    t.datetime "updated_at", precision: 6
    t.float "unit_price"
    t.datetime "next_quality_check_date"
    t.boolean "quality_check_validated"
    t.string "foreign_id"
    t.boolean "image_stock_source", default: false
    t.datetime "image_stock_time"
    t.string "currency"
    t.index ["batch_group_id"], name: "index_batches_on_batch_group_id"
    t.index ["foreign_number"], name: "index_batches_on_foreign_number"
    t.index ["number"], name: "index_batches_on_number", unique: true
    t.index ["printer_id"], name: "index_batches_on_printer_id"
    t.index ["product_id"], name: "index_batches_on_product_id"
    t.index ["reference"], name: "index_batches_on_reference", unique: true, where: "((reference)::text <> ''::text)"
    t.index ["supplier_id"], name: "index_batches_on_supplier_id"
    t.index ["uuid"], name: "index_batches_on_uuid"
  end

  create_table "boms", force: :cascade do |t|
    t.string "name"
    t.string "reference"
    t.boolean "deleted", default: false
    t.integer "status", default: 0
    t.bigint "product_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["product_id"], name: "index_boms_on_product_id"
    t.index ["reference"], name: "index_boms_on_reference", unique: true, where: "((reference IS NOT NULL) AND ((reference)::text <> ''::text))"
  end

  create_table "category_consumed_articles", force: :cascade do |t|
    t.bigint "product_category_id", null: false
    t.bigint "production_id", null: false
    t.float "quantity"
    t.string "unit"
    t.float "waste_rate"
    t.float "loss_rate"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["product_category_id"], name: "index_category_consumed_articles_on_product_category_id"
    t.index ["production_id"], name: "index_category_consumed_articles_on_production_id"
  end

  create_table "companies", id: :serial, force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.string "subdomain"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "company_type_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "locale_lang", default: "fr"
    t.string "email"
    t.integer "phone_number"
    t.string "address"
    t.jsonb "settings", default: "{}", null: false
    t.jsonb "features", default: "{}", null: false
    t.boolean "connected_factory", default: false
    t.jsonb "customized_titles"
    t.jsonb "production_waste_titles", default: "{}", null: false
    t.index ["company_type_id"], name: "index_companies_on_company_type_id"
    t.index ["uuid"], name: "index_companies_on_uuid", unique: true
  end

  create_table "company_types", force: :cascade do |t|
    t.string "name"
    t.boolean "ordering", default: false
    t.boolean "manufacturing", default: false
    t.boolean "expenses", default: false
    t.boolean "stock", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "supply", default: true
    t.boolean "portals", default: false
    t.boolean "iot", default: false
    t.boolean "quality_control"
  end

  create_table "company_users", id: :serial, force: :cascade do |t|
    t.integer "user_id"
    t.integer "company_id"
    t.index ["company_id", "user_id"], name: "index_company_users_on_company_id_and_user_id"
    t.index ["company_id"], name: "index_company_users_on_company_id"
    t.index ["user_id"], name: "index_company_users_on_user_id"
  end

  create_table "consumed_article_batches", force: :cascade do |t|
    t.bigint "consumed_article_id", null: false
    t.bigint "batch_id", null: false
    t.float "quantity"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["batch_id"], name: "index_consumed_article_batches_on_batch_id"
    t.index ["consumed_article_id", "batch_id"], name: "index_consumed_article_batches_unique", unique: true
    t.index ["consumed_article_id"], name: "index_consumed_article_batches_on_consumed_article_id"
  end

  create_table "consumed_articles", force: :cascade do |t|
    t.bigint "production_id"
    t.float "quantity"
    t.float "cost"
    t.float "scrap_rate"
    t.string "unit"
    t.bigint "product_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "reference"
    t.float "loss_rate"
    t.jsonb "custom_properties", default: {}, null: false
    t.index ["product_id", "production_id"], name: "index_consumed_articles_on_product_id_and_production_id", unique: true
    t.index ["product_id"], name: "index_consumed_articles_on_product_id"
    t.index ["production_id"], name: "index_consumed_articles_on_production_id"
  end

  create_table "counters", force: :cascade do |t|
    t.float "value"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "custom_properties", force: :cascade do |t|
    t.string "label"
    t.string "internal_name"
    t.string "related_model"
    t.integer "field_type", default: 0, null: false
    t.boolean "required", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sort"
    t.index ["label"], name: "index_custom_properties_on_label", unique: true
  end

  create_table "customers", force: :cascade do |t|
    t.string "name"
    t.string "contact_name"
    t.string "telephone"
    t.string "email"
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "note"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "reference"
    t.integer "foreign_id"
    t.index ["company_id"], name: "index_customers_on_company_id"
    t.index ["foreign_id"], name: "index_customers_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["reference"], name: "index_customers_on_reference", unique: true, where: "((reference IS NOT NULL) AND ((reference)::text <> ''::text))"
    t.index ["uuid"], name: "index_customers_on_uuid", unique: true
  end

  create_table "dashboard_panels", force: :cascade do |t|
    t.string "title"
    t.string "css_class"
    t.string "path"
    t.integer "machine_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["machine_id"], name: "index_dashboard_panels_on_machine_id"
  end

  create_table "dashboards", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "delayed_jobs", force: :cascade do |t|
    t.integer "priority", default: 0, null: false
    t.integer "attempts", default: 0, null: false
    t.text "handler", null: false
    t.text "last_error"
    t.datetime "run_at"
    t.datetime "locked_at"
    t.datetime "failed_at"
    t.string "locked_by"
    t.string "queue"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string "tenant"
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "delivery_notes", force: :cascade do |t|
    t.integer "number"
    t.integer "company_id"
    t.integer "warehouse_id"
    t.integer "order_id"
    t.string "note"
    t.datetime "duedate"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.integer "foreign_id"
    t.string "reference"
    t.index ["company_id"], name: "index_delivery_notes_on_company_id"
    t.index ["foreign_id"], name: "index_delivery_notes_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["order_id"], name: "index_delivery_notes_on_order_id"
    t.index ["reference"], name: "index_delivery_notes_on_reference", unique: true
    t.index ["uuid"], name: "index_delivery_notes_on_uuid", unique: true
    t.index ["warehouse_id"], name: "index_delivery_notes_on_warehouse_id"
  end

  create_table "demand_line_items", force: :cascade do |t|
    t.bigint "product_id"
    t.float "quantity", default: 0.0
    t.bigint "order_id"
    t.datetime "duedate"
    t.integer "demand_days_period", default: 1
    t.integer "status", default: 0
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "data", default: {}, null: false
    t.string "reference"
    t.float "total_sell_price", default: 0.0
    t.float "estimated_min"
    t.float "estimated_max"
    t.float "remaining_min"
    t.float "remaining_max"
    t.index ["order_id"], name: "index_demand_line_items_on_order_id"
    t.index ["product_id"], name: "index_demand_line_items_on_product_id"
    t.index ["uuid"], name: "index_demand_line_items_on_uuid"
  end

  create_table "destination_locations", force: :cascade do |t|
    t.string "documentable_type", null: false
    t.bigint "documentable_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["documentable_type", "documentable_id"], name: "index_destination_locations_on_documentable"
  end

  create_table "document_categories", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "documents", force: :cascade do |t|
    t.string "title"
    t.string "file"
    t.bigint "document_category_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["document_category_id"], name: "index_documents_on_document_category_id"
  end

  create_table "downtime_categories", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.boolean "planned", default: false
    t.jsonb "data"
    t.index ["name"], name: "index_downtime_categories_on_name", unique: true
  end

  create_table "downtime_issue_configs", force: :cascade do |t|
    t.integer "machine_id"
    t.float "duration"
    t.integer "downtime_issue_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["downtime_issue_id"], name: "index_downtime_issue_configs_on_downtime_issue_id"
    t.index ["machine_id"], name: "index_downtime_issue_configs_on_machine_id"
  end

  create_table "downtime_issues", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "slug"
    t.integer "oee_type", default: 0
    t.float "rate"
    t.bigint "downtime_category_id"
    t.integer "sort"
    t.index ["downtime_category_id"], name: "index_downtime_issues_on_downtime_category_id"
  end

  create_table "downtimes", force: :cascade do |t|
    t.bigint "downtime_issue_id"
    t.float "duration"
    t.datetime "end_datetime"
    t.string "note"
    t.boolean "planned", default: false
    t.bigint "machine_id"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0
    t.bigint "downtime_category_id"
    t.jsonb "ot_data", default: {}, null: false
    t.integer "parent_downtime_id"
    t.integer "child_downtime_id"
    t.bigint "shift_id"
    t.boolean "micro", default: false
    t.index ["downtime_category_id"], name: "index_downtimes_on_downtime_category_id"
    t.index ["downtime_issue_id"], name: "index_downtimes_on_downtime_issue_id"
    t.index ["end_datetime"], name: "index_downtimes_on_end_datetime"
    t.index ["machine_id"], name: "index_downtimes_on_machine_id"
    t.index ["parent_downtime_id"], name: "index_downtimes_on_parent_downtime_id"
    t.index ["planned"], name: "index_downtimes_on_planned"
    t.index ["shift_id"], name: "index_downtimes_on_shift_id"
    t.index ["user_id"], name: "index_downtimes_on_user_id"
  end

  create_table "downtimes_workorders", force: :cascade do |t|
    t.bigint "downtime_id"
    t.bigint "workorder_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["downtime_id"], name: "index_downtimes_workorders_on_downtime_id"
    t.index ["workorder_id"], name: "index_downtimes_workorders_on_workorder_id"
  end

  create_table "draft_companies", force: :cascade do |t|
    t.string "subdomain"
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "energies", force: :cascade do |t|
    t.float "consumption_energy"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "formulas", force: :cascade do |t|
    t.string "formula"
    t.string "formula_type"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "functions", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.string "reference"
    t.boolean "deleted", default: false
    t.index ["reference"], name: "index_functions_on_reference", unique: true, where: "((reference)::text <> ''::text)"
  end

  create_table "goals", force: :cascade do |t|
    t.string "name"
    t.string "goalable_type"
    t.bigint "goalable_id"
    t.integer "goal_type"
    t.integer "goal_timeframe"
    t.float "target"
    t.jsonb "settings", default: "{}", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "day"
    t.integer "week"
    t.integer "month"
    t.integer "year"
    t.float "current_achievement", default: 0.0
    t.index ["day"], name: "index_goals_on_day"
    t.index ["goalable_type", "goalable_id"], name: "index_goals_on_goalable_type_and_goalable_id"
    t.index ["month"], name: "index_goals_on_month"
    t.index ["week"], name: "index_goals_on_week"
    t.index ["year"], name: "index_goals_on_year"
  end

  create_table "integrations", force: :cascade do |t|
    t.string "type", null: false
    t.jsonb "connection_paramaters", default: "{}", null: false
    t.jsonb "hidden_fields", default: "{}", null: false
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "flow_parameters", default: "{}", null: false
    t.jsonb "connection_warehouse"
    t.index ["id", "type"], name: "index_integrations_on_id_and_type"
  end

  create_table "inventories", force: :cascade do |t|
    t.datetime "date"
    t.string "number"
    t.string "note"
    t.integer "status", default: 0
    t.boolean "sync_stock", default: true
    t.float "balance_accuracy"
    t.bigint "user_id"
    t.bigint "warehouse_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "processing"
    t.index ["processing"], name: "index_inventories_on_processing"
    t.index ["status"], name: "index_inventories_on_status"
    t.index ["sync_stock"], name: "index_inventories_on_sync_stock"
    t.index ["user_id"], name: "index_inventories_on_user_id"
    t.index ["uuid"], name: "index_inventories_on_uuid"
    t.index ["warehouse_id"], name: "index_inventories_on_warehouse_id"
  end

  create_table "inventory_items", force: :cascade do |t|
    t.bigint "product_id"
    t.float "quantity"
    t.float "balance_accuracy"
    t.bigint "inventory_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "comment"
    t.bigint "batch_id"
    t.index ["batch_id"], name: "index_inventory_items_on_batch_id"
    t.index ["inventory_id"], name: "index_inventory_items_on_inventory_id"
    t.index ["product_id"], name: "index_inventory_items_on_product_id"
  end

  create_table "iterations", force: :cascade do |t|
    t.integer "number", default: 0
    t.float "quantity"
    t.bigint "workorder_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["workorder_id"], name: "index_iterations_on_workorder_id"
  end

  create_table "machines", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.integer "sort"
    t.boolean "deleted", default: false
    t.string "reference"
    t.boolean "connected", default: false
    t.jsonb "settings", default: "{}", null: false
    t.integer "area_id"
    t.integer "default_scale_id"
    t.float "longitude"
    t.float "latitude"
    t.float "share_per_hour"
    t.float "oee"
    t.float "ooe"
    t.float "opening_time"
    t.float "planned_time"
    t.float "non_conformity_threshold"
    t.bigint "printer_id"
    t.index ["area_id"], name: "index_machines_on_area_id"
    t.index ["company_id"], name: "index_machines_on_company_id"
    t.index ["name"], name: "index_machines_on_name", unique: true
    t.index ["printer_id"], name: "index_machines_on_printer_id"
    t.index ["reference"], name: "index_machines_on_reference", unique: true, where: "((reference IS NOT NULL) AND ((reference)::text <> ''::text))"
    t.index ["uuid"], name: "index_machines_on_uuid", unique: true
  end

  create_table "machines_operators", force: :cascade do |t|
    t.bigint "machine_id", null: false
    t.bigint "operator_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["machine_id"], name: "index_machines_operators_on_machine_id"
    t.index ["operator_id"], name: "index_machines_operators_on_operator_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.string "origin_type", null: false
    t.bigint "origin_id", null: false
    t.string "message"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.boolean "read", default: false
    t.index ["origin_type", "origin_id"], name: "index_notifications_on_origin"
  end

  create_table "oauth_access_grants", force: :cascade do |t|
    t.bigint "resource_owner_id", null: false
    t.bigint "application_id", null: false
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", force: :cascade do |t|
    t.bigint "resource_owner_id"
    t.bigint "application_id", null: false
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.string "scopes"
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.string "previous_refresh_token", default: "", null: false
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "operation_associations", force: :cascade do |t|
    t.string "unit"
    t.float "proportion"
    t.bigint "operation_id"
    t.bigint "product_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["operation_id", "product_id"], name: "index_operation_associations_on_operation_id_and_product_id", unique: true
    t.index ["operation_id"], name: "index_operation_associations_on_operation_id"
    t.index ["product_id"], name: "index_operation_associations_on_product_id"
  end

  create_table "operation_quality_controls", force: :cascade do |t|
    t.integer "type"
    t.float "v_min"
    t.float "v_max"
    t.boolean "control_value"
    t.string "frequency_type"
    t.float "duration"
    t.float "quantity"
    t.float "sample_quantity"
    t.string "unit"
    t.bigint "operation_id"
    t.bigint "quality_defect_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.integer "control_type", default: [], array: true
    t.index ["operation_id"], name: "index_operation_quality_controls_on_operation_id"
    t.index ["quality_defect_id"], name: "index_operation_quality_controls_on_quality_defect_id"
  end

  create_table "operations", force: :cascade do |t|
    t.string "name"
    t.integer "operation_type"
    t.integer "step"
    t.bigint "product_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "bom_id"
    t.string "control_type"
    t.integer "production_operation_id"
    t.integer "production_quality_id"
    t.jsonb "settings", default: []
    t.index ["bom_id"], name: "index_operations_on_bom_id"
    t.index ["product_id"], name: "index_operations_on_product_id"
    t.index ["production_operation_id"], name: "index_operations_on_production_operation_id"
    t.index ["production_quality_id"], name: "index_operations_on_production_quality_id"
  end

  create_table "operations_machines", force: :cascade do |t|
    t.boolean "default"
    t.float "batch_size"
    t.float "batch_duration"
    t.bigint "operation_id"
    t.bigint "machine_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "setup_time", default: 0.0
    t.boolean "recurring_setup_time", default: false
    t.jsonb "custom_properties", default: {}, null: false
    t.string "reference"
    t.index ["machine_id"], name: "index_operations_machines_on_machine_id"
    t.index ["operation_id"], name: "index_operations_machines_on_operation_id"
    t.index ["reference"], name: "index_operations_machines_on_reference", unique: true, where: "((reference)::text <> ''::text)"
  end

  create_table "operator_allocations", force: :cascade do |t|
    t.bigint "operator_id", null: false
    t.bigint "function_id", null: false
    t.bigint "machine_id"
    t.bigint "shift_id"
    t.datetime "from"
    t.datetime "to"
    t.boolean "absent", default: false
    t.float "duration"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.jsonb "custom_properties", default: {}, null: false
    t.index ["absent"], name: "index_operator_allocations_on_absent"
    t.index ["function_id"], name: "index_operator_allocations_on_function_id"
    t.index ["machine_id"], name: "index_operator_allocations_on_machine_id"
    t.index ["operator_id"], name: "index_operator_allocations_on_operator_id"
    t.index ["shift_id"], name: "index_operator_allocations_on_shift_id"
  end

  create_table "operator_allocations_machines", force: :cascade do |t|
    t.bigint "operator_allocation_id", null: false
    t.bigint "machine_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["machine_id"], name: "index_operator_allocations_machines_on_machine_id"
    t.index ["operator_allocation_id"], name: "index_operator_allocations_machines_on_operator_allocation_id"
  end

  create_table "operators", force: :cascade do |t|
    t.string "full_name"
    t.string "number"
    t.bigint "function_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.boolean "deleted", default: false
    t.float "hourly_labor_cost"
    t.index ["function_id"], name: "index_operators_on_function_id"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "number"
    t.bigint "customer_id"
    t.integer "step"
    t.datetime "duedate"
    t.string "priority"
    t.string "note"
    t.string "color"
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.boolean "internal", default: false
    t.integer "sort"
    t.string "reference"
    t.jsonb "data", default: {}, null: false
    t.jsonb "custom_properties", default: {}, null: false
    t.string "ordered_by_type"
    t.bigint "ordered_by_id"
    t.integer "foreign_id"
    t.jsonb "totals_cache"
    t.index ["company_id"], name: "index_orders_on_company_id"
    t.index ["customer_id"], name: "index_orders_on_customer_id"
    t.index ["foreign_id"], name: "index_orders_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["internal"], name: "index_orders_on_internal"
    t.index ["ordered_by_type", "ordered_by_id"], name: "index_orders_on_ordered_by_type_and_ordered_by_id"
    t.index ["reference"], name: "index_orders_on_reference", unique: true
    t.index ["uuid"], name: "index_orders_on_uuid", unique: true
  end

  create_table "origin_documents", force: :cascade do |t|
    t.string "documentable_type", null: false
    t.bigint "documentable_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["documentable_type", "documentable_id"], name: "index_origin_documents_on_documentable"
  end

  create_table "origin_locations", force: :cascade do |t|
    t.string "documentable_type", null: false
    t.bigint "documentable_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["documentable_type", "documentable_id"], name: "index_origin_locations_on_documentable"
  end

  create_table "packagings", force: :cascade do |t|
    t.string "name"
    t.string "packaging_type"
    t.jsonb "properties"
    t.float "quantity"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.bigint "product_id"
    t.bigint "batch_group_id"
    t.index ["batch_group_id"], name: "index_packagings_on_batch_group_id"
    t.index ["product_id"], name: "index_packagings_on_product_id"
  end

  create_table "panels", force: :cascade do |t|
    t.string "title"
    t.string "css_class"
    t.string "path"
    t.integer "dashboard_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["dashboard_id"], name: "index_panels_on_dashboard_id"
  end

  create_table "partner_requests", force: :cascade do |t|
    t.string "full_name"
    t.string "company"
    t.string "email"
    t.string "telephone"
    t.integer "status"
    t.bigint "company_type_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_type_id"], name: "index_partner_requests_on_company_type_id"
  end

  create_table "portal_order_items", force: :cascade do |t|
    t.bigint "portal_order_id"
    t.bigint "portal_product_id"
    t.uuid "product_uuid"
    t.integer "quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["portal_order_id"], name: "index_portal_order_items_on_portal_order_id"
    t.index ["portal_product_id"], name: "index_portal_order_items_on_portal_product_id"
    t.index ["product_uuid"], name: "index_portal_order_items_on_product_uuid"
  end

  create_table "portal_orders", force: :cascade do |t|
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "duedate"
    t.integer "status", default: 0
    t.uuid "customer_supply_order_uuid"
    t.uuid "supplier_order_uuid"
    t.string "note"
    t.string "number"
    t.uuid "customer_user_uuid"
    t.bigint "portal_id"
    t.uuid "user_uuid"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "data", default: {}, null: false
    t.index ["portal_id"], name: "index_portal_orders_on_portal_id"
    t.index ["status"], name: "index_portal_orders_on_status"
    t.index ["user_uuid"], name: "index_portal_orders_on_user_uuid"
    t.index ["uuid"], name: "index_portal_orders_on_uuid"
  end

  create_table "portal_products", force: :cascade do |t|
    t.bigint "portal_id"
    t.uuid "product_uuid"
    t.integer "min_quantity"
    t.integer "max_quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "note"
    t.index ["portal_id"], name: "index_portal_products_on_portal_id"
    t.index ["product_uuid"], name: "index_portal_products_on_product_uuid"
  end

  create_table "portal_users", force: :cascade do |t|
    t.bigint "portal_id"
    t.uuid "user_uuid"
    t.string "password"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status"
    t.index ["portal_id"], name: "index_portal_users_on_portal_id"
    t.index ["user_uuid"], name: "index_portal_users_on_user_uuid"
  end

  create_table "portals", force: :cascade do |t|
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.integer "supplier_id"
    t.integer "customer_id"
    t.uuid "supplier_customer_id"
    t.boolean "public", default: false
    t.boolean "interactive", default: true
    t.boolean "show_global_status", default: true
    t.boolean "show_stock", default: false
    t.boolean "show_production_status", default: false
    t.integer "minimum_delivery_days", default: 15
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_portals_on_customer_id"
    t.index ["public"], name: "index_portals_on_public"
    t.index ["supplier_customer_id"], name: "index_portals_on_supplier_customer_id"
    t.index ["supplier_id"], name: "index_portals_on_supplier_id"
    t.index ["uuid"], name: "index_portals_on_uuid"
  end

  create_table "prices", id: :serial, force: :cascade do |t|
    t.integer "product_id"
    t.float "amount"
    t.string "price_type"
    t.boolean "archived", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source_type"
    t.bigint "source_id"
    t.jsonb "data", default: "{}", null: false
    t.bigint "supplier_id"
    t.string "currency"
    t.index ["product_id"], name: "index_prices_on_product_id"
    t.index ["source_type", "source_id"], name: "index_prices_on_source_type_and_source_id"
    t.index ["supplier_id"], name: "index_prices_on_supplier_id"
  end

  create_table "printers", force: :cascade do |t|
    t.string "name"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.string "printed_by_type"
    t.bigint "printed_by_id"
    t.string "url"
    t.integer "printer_type", default: 0
    t.jsonb "printing_attributes", default: "{}", null: false
    t.index ["printed_by_type", "printed_by_id"], name: "index_printers_on_printed_by"
    t.index ["uuid"], name: "index_printers_on_uuid"
  end

  create_table "product_categories", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "final_product", default: false
    t.boolean "raw_material", default: false
    t.string "color"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.integer "sort"
    t.string "reference"
    t.index ["reference"], name: "index_product_categories_on_reference", unique: true
  end

  create_table "productions", force: :cascade do |t|
    t.float "quantity"
    t.float "duration"
    t.bigint "product_id"
    t.bigint "user_id"
    t.bigint "company_id"
    t.bigint "order_id"
    t.bigint "machine_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "date"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.bigint "workorder_id"
    t.float "defective_quantity", default: 0.0
    t.float "labor_time", default: 0.0
    t.string "number"
    t.float "total_weight"
    t.float "performance"
    t.float "quality"
    t.integer "status", default: 0
    t.jsonb "ot_data", default: {}, null: false
    t.float "unit_weight"
    t.float "consumed_electricity"
    t.float "defective_weight", default: 0.0
    t.float "global_waste", default: 0.0
    t.bigint "operation_id"
    t.float "total_duration", default: 0.0
    t.jsonb "custom_properties", default: {}, null: false
    t.float "productivity"
    t.string "user_weight", default: ""
    t.float "total_qty", default: 0.0
    t.string "reference"
    t.bigint "bom_id"
    t.string "bom_reference"
    t.bigint "batch_id"
    t.bigint "shift_id"
    t.bigint "packaging_id"
    t.float "packaging_quantity", default: 0.0
    t.string "quantity_type", default: ""
    t.integer "validation_agent_id"
    t.string "comment"
    t.integer "report_status"
    t.float "consumed_electricity_cost"
    t.string "consumed_electricity_unit"
    t.float "cost"
    t.integer "foreign_id"
    t.float "setup_time"
    t.index ["batch_id"], name: "index_productions_on_batch_id"
    t.index ["bom_id"], name: "index_productions_on_bom_id"
    t.index ["company_id"], name: "index_productions_on_company_id"
    t.index ["foreign_id"], name: "index_productions_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["machine_id"], name: "index_productions_on_machine_id"
    t.index ["operation_id"], name: "index_productions_on_operation_id"
    t.index ["order_id"], name: "index_productions_on_order_id"
    t.index ["packaging_id"], name: "index_productions_on_packaging_id"
    t.index ["product_id"], name: "index_productions_on_product_id"
    t.index ["shift_id"], name: "index_productions_on_shift_id"
    t.index ["user_id"], name: "index_productions_on_user_id"
    t.index ["uuid"], name: "index_productions_on_uuid", unique: true
    t.index ["workorder_id"], name: "index_productions_on_workorder_id"
  end

  create_table "products", id: :serial, force: :cascade do |t|
    t.string "name"
    t.float "quantity", default: 0.0
    t.string "tag_name"
    t.boolean "is_component"
    t.boolean "is_final_product"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "company_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "reference"
    t.string "customer_reference"
    t.string "code"
    t.hstore "custom_fields"
    t.bigint "foreign_portal_id"
    t.bigint "product_category_id"
    t.boolean "is_semi_finished"
    t.bigint "default_warehouse_id"
    t.float "weight"
    t.jsonb "custom_properties", default: {}, null: false
    t.integer "expiration_date"
    t.string "unit"
    t.jsonb "quality_att", default: {}
    t.boolean "stock_min_alert_exists", default: false
    t.boolean "stock_max_alert_exists", default: false
    t.boolean "dlc_alert_exists", default: false
    t.integer "foreign_id"
    t.integer "alert_duration", default: 0, null: false
    t.index ["code"], name: "index_products_on_code"
    t.index ["company_id"], name: "index_products_on_company_id"
    t.index ["custom_fields"], name: "index_products_on_custom_fields"
    t.index ["customer_reference"], name: "index_products_on_customer_reference"
    t.index ["default_warehouse_id"], name: "index_products_on_default_warehouse_id"
    t.index ["foreign_id"], name: "index_products_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["foreign_portal_id"], name: "index_products_on_foreign_portal_id"
    t.index ["product_category_id"], name: "index_products_on_product_category_id"
    t.index ["reference"], name: "index_products_on_reference", unique: true, where: "((reference IS NOT NULL) AND ((reference)::text <> ''::text))"
    t.index ["uuid"], name: "index_products_on_uuid", unique: true
  end

  create_table "products_categories", force: :cascade do |t|
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.uuid "product_uuid"
    t.uuid "product_category_uuid"
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_category_uuid", "product_uuid"], name: "idx_prod_cats_on_category_uuid_and_product_uuid"
    t.index ["product_category_uuid"], name: "index_products_categories_on_product_category_uuid"
    t.index ["product_uuid"], name: "index_products_categories_on_product_uuid"
    t.index ["uuid"], name: "index_products_categories_on_uuid"
  end

  create_table "quality_checks", force: :cascade do |t|
    t.datetime "dateTime"
    t.boolean "conform"
    t.string "note"
    t.float "value"
    t.integer "production_id"
    t.bigint "quality_defect_id", null: false
    t.bigint "product_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.bigint "operation_id"
    t.bigint "machine_id"
    t.string "control_agent"
    t.string "comment"
    t.integer "status"
    t.string "checkable_type"
    t.bigint "checkable_id"
    t.boolean "assigned", default: false
    t.string "control_type"
    t.index ["checkable_type", "checkable_id"], name: "index_quality_checks_on_checkable"
    t.index ["machine_id"], name: "index_quality_checks_on_machine_id"
    t.index ["operation_id"], name: "index_quality_checks_on_operation_id"
    t.index ["product_id"], name: "index_quality_checks_on_product_id"
    t.index ["production_id"], name: "index_quality_checks_on_production_id"
    t.index ["quality_defect_id"], name: "index_quality_checks_on_quality_defect_id"
    t.index ["user_id"], name: "index_quality_checks_on_user_id"
  end

  create_table "quality_defects", force: :cascade do |t|
    t.string "name"
    t.string "quality_defect_type"
    t.string "color"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.integer "criteria_type"
    t.index ["name"], name: "index_quality_defects_on_name", unique: true
  end

  create_table "roles", force: :cascade do |t|
    t.string "name"
    t.string "resource_type"
    t.bigint "resource_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "permitted_modules", default: "{}", null: false
    t.jsonb "permitted_actions", default: "{}", null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_roles_on_name_and_resource_type_and_resource_id"
    t.index ["resource_type", "resource_id"], name: "index_roles_on_resource_type_and_resource_id"
  end

  create_table "scales", force: :cascade do |t|
    t.string "name"
    t.string "url"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.bigint "machine_id"
    t.index ["machine_id"], name: "index_scales_on_machine_id"
  end

  create_table "sensors", force: :cascade do |t|
    t.string "name"
    t.integer "machine_id"
    t.string "reference"
    t.string "type"
    t.string "sensor_type"
    t.string "status"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.jsonb "ot_data", default: {}, null: false
    t.jsonb "configs", default: "{}", null: false
    t.index ["id", "type"], name: "index_sensors_on_id_and_type"
    t.index ["machine_id"], name: "index_sensors_on_machine_id"
    t.index ["reference"], name: "index_sensors_on_reference"
  end

  create_table "shifts", force: :cascade do |t|
    t.string "name"
    t.time "from"
    t.time "to"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.boolean "deleted", default: false
  end

  create_table "stock_pickings", force: :cascade do |t|
    t.bigint "product_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "duedate"
    t.string "origin_location_type"
    t.bigint "origin_location_id"
    t.string "destination_location_type"
    t.bigint "destination_location_id"
    t.float "quantity"
    t.integer "status", default: 0
    t.float "remaining_quantity"
    t.bigint "batch_id"
    t.string "origin_document_type"
    t.bigint "origin_document_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["batch_id"], name: "index_stock_pickings_on_batch_id"
    t.index ["destination_location_type", "destination_location_id"], name: "index_destination_location"
    t.index ["origin_document_type", "origin_document_id"], name: "index_origin_document"
    t.index ["origin_location_type", "origin_location_id"], name: "index_origin_location"
    t.index ["product_id"], name: "index_stock_pickings_on_product_id"
    t.index ["uuid"], name: "index_stock_pickings_on_uuid"
  end

  create_table "sub_productions", force: :cascade do |t|
    t.bigint "product_id"
    t.float "quantity"
    t.bigint "production_id"
    t.bigint "operation_id"
    t.string "unit"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.float "defective_quantity", default: 0.0
    t.bigint "workorder_id"
    t.index ["operation_id"], name: "index_sub_productions_on_operation_id"
    t.index ["product_id"], name: "index_sub_productions_on_product_id"
    t.index ["production_id"], name: "index_sub_productions_on_production_id"
    t.index ["workorder_id"], name: "index_sub_productions_on_workorder_id"
  end

  create_table "subscription_types", force: :cascade do |t|
    t.string "name"
    t.integer "user_included", default: 0
    t.float "base_price", default: 0.0
    t.boolean "ordering", default: false
    t.boolean "manufacturing", default: false
    t.boolean "stock", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "portal", default: false
    t.boolean "supply", default: false
    t.boolean "bi", default: false
    t.jsonb "data", default: {}, null: false
  end

  create_table "subscriptions", force: :cascade do |t|
    t.datetime "start_date"
    t.datetime "end_date"
    t.integer "state", default: 0
    t.float "total_price", default: 0.0
    t.bigint "subscription_type_id"
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_subscriptions_on_company_id"
    t.index ["subscription_type_id"], name: "index_subscriptions_on_subscription_type_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "name"
    t.string "contact_name"
    t.string "email"
    t.string "telephone"
    t.string "portal_url"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "foreign_id"
    t.string "reference"
    t.index ["foreign_id"], name: "index_suppliers_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["reference"], name: "index_suppliers_on_reference", unique: true
    t.index ["uuid"], name: "index_suppliers_on_uuid"
  end

  create_table "table_company_users", id: :serial, force: :cascade do |t|
    t.integer "company_id"
    t.integer "user_id"
    t.index ["company_id"], name: "index_table_company_users_on_company_id"
    t.index ["user_id"], name: "index_table_company_users_on_user_id"
  end

  create_table "team_resources", force: :cascade do |t|
    t.bigint "function_id", null: false
    t.integer "number"
    t.bigint "team_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["function_id"], name: "index_team_resources_on_function_id"
    t.index ["team_id"], name: "index_team_resources_on_team_id"
  end

  create_table "team_resources_machines", force: :cascade do |t|
    t.bigint "team_resource_id", null: false
    t.bigint "machine_id", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["machine_id"], name: "index_team_resources_machines_on_machine_id"
    t.index ["team_resource_id"], name: "index_team_resources_machines_on_team_resource_id"
  end

  create_table "teams", force: :cascade do |t|
    t.string "name"
    t.boolean "archived", default: false
    t.bigint "shift_id"
    t.bigint "area_id"
    t.datetime "valid_from"
    t.datetime "valid_till"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["area_id"], name: "index_teams_on_area_id"
    t.index ["shift_id"], name: "index_teams_on_shift_id"
  end

  create_table "transactions", id: :serial, force: :cascade do |t|
    t.float "quantity"
    t.integer "transaction_type"
    t.integer "product_id", null: false
    t.integer "warehouse_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "note"
    t.integer "user_id"
    t.bigint "order_id"
    t.datetime "date"
    t.integer "delivery_note_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.bigint "inventory_id"
    t.string "transactionable_type"
    t.bigint "transactionable_id"
    t.float "remaining_quantity", default: 0.0
    t.bigint "batch_id"
    t.jsonb "meta_params", default: "{}", null: false
    t.string "transactorable_type"
    t.bigint "transactorable_id"
    t.string "reference"
    t.jsonb "custom_properties", default: {}, null: false
    t.bigint "stock_picking_id"
    t.integer "foreign_id"
    t.datetime "next_quality_check_date"
    t.boolean "quality_check_validated"
    t.index ["batch_id"], name: "index_transactions_on_batch_id"
    t.index ["delivery_note_id"], name: "index_transactions_on_delivery_note_id"
    t.index ["foreign_id"], name: "index_transactions_on_foreign_id", where: "(foreign_id IS NOT NULL)"
    t.index ["inventory_id"], name: "index_transactions_on_inventory_id"
    t.index ["order_id"], name: "index_transactions_on_order_id"
    t.index ["product_id"], name: "index_transactions_on_product_id"
    t.index ["reference"], name: "index_transactions_on_reference", unique: true, where: "((reference)::text <> ''::text)"
    t.index ["stock_picking_id"], name: "index_transactions_on_stock_picking_id"
    t.index ["transactionable_type", "transactionable_id"], name: "index_transactionable_type_and_transactionable_id"
    t.index ["transactorable_type", "transactorable_id"], name: "index_transactions_on_transactorable_type_and_transactorable_id"
    t.index ["user_id"], name: "index_transactions_on_user_id"
    t.index ["uuid"], name: "index_transactions_on_uuid", unique: true
    t.index ["warehouse_id"], name: "index_transactions_on_warehouse_id"
  end

  create_table "users", id: :serial, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.string "firstname"
    t.string "lastname"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.boolean "pending", default: false
    t.boolean "password_changed", default: true
    t.hstore "terms_accepted"
    t.bigint "company_id"
    t.jsonb "preferences", default: {}, null: false
    t.boolean "deleted", default: false
    t.index ["company_id"], name: "index_users_on_company_id"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
    t.index ["uuid"], name: "index_users_on_uuid", unique: true
  end

  create_table "users_roles", id: false, force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "role_id"
    t.index ["role_id"], name: "index_users_roles_on_role_id"
    t.index ["user_id", "role_id"], name: "index_users_roles_on_user_id_and_role_id"
    t.index ["user_id"], name: "index_users_roles_on_user_id"
  end

  create_table "versions", force: :cascade do |t|
    t.string "item_type", null: false
    t.bigint "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object"
    t.datetime "created_at"
    t.text "object_changes"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "warehouses", id: :serial, force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "company_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "note"
    t.boolean "deleted", default: false
    t.bigint "parent_id"
    t.string "code"
    t.string "reference"
    t.integer "warehouses_products_count", default: 0
    t.bigint "printer_id"
    t.integer "foreign_id"
    t.index ["code"], name: "index_warehouses_on_code"
    t.index ["company_id"], name: "index_warehouses_on_company_id"
    t.index ["foreign_id"], name: "index_warehouses_on_foreign_id", unique: true, where: "(foreign_id IS NOT NULL)"
    t.index ["parent_id"], name: "index_warehouses_on_parent_id"
    t.index ["printer_id"], name: "index_warehouses_on_printer_id"
    t.index ["reference"], name: "index_warehouses_on_reference"
    t.index ["uuid"], name: "index_warehouses_on_uuid", unique: true
  end

  create_table "warehouses_products", force: :cascade do |t|
    t.bigint "warehouse_id"
    t.bigint "product_id"
    t.float "quantity", default: 0.0
    t.float "min_quantity"
    t.float "max_quantity"
    t.boolean "stock_max_alert_exists", default: false
    t.boolean "stock_min_alert_exists", default: false
    t.boolean "dlc_alert_exists", default: false
    t.text "description"
    t.index ["product_id"], name: "index_warehouses_products_on_product_id"
    t.index ["warehouse_id"], name: "index_warehouses_products_on_warehouse_id"
  end

  create_table "wastes", force: :cascade do |t|
    t.bigint "product_id"
    t.bigint "production_id"
    t.float "quantity"
    t.string "unit"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "scrap_quantity"
    t.integer "waste_type", default: 0
    t.string "reference"
    t.index ["product_id"], name: "index_wastes_on_product_id"
    t.index ["production_id"], name: "index_wastes_on_production_id"
    t.index ["reference"], name: "index_wastes_on_reference", unique: true, where: "(reference IS NOT NULL)"
  end

  create_table "workorders", force: :cascade do |t|
    t.bigint "company_id"
    t.bigint "order_id"
    t.bigint "product_id"
    t.float "quantity"
    t.integer "number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0
    t.bigint "user_id"
    t.bigint "machine_id"
    t.boolean "internal", default: false
    t.float "produced_quantity", default: 0.0
    t.datetime "estimated_finish_datetime"
    t.datetime "planned_finish_datetime"
    t.datetime "planned_start_datetime"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.uuid "parent_uuid"
    t.datetime "starting_datetime_deadline"
    t.integer "step"
    t.jsonb "data", default: "{}", null: false
    t.bigint "demand_line_item_id"
    t.jsonb "consumed_article_id", default: [], null: false
    t.string "name"
    t.string "reference"
    t.datetime "duedate"
    t.string "bom_reference"
    t.bigint "bom_id"
    t.integer "current_iteration_id"
    t.float "cost"
    t.index ["bom_id"], name: "index_workorders_on_bom_id"
    t.index ["company_id"], name: "index_workorders_on_company_id"
    t.index ["demand_line_item_id"], name: "index_workorders_on_demand_line_item_id"
    t.index ["internal"], name: "index_workorders_on_internal"
    t.index ["machine_id"], name: "index_workorders_on_machine_id"
    t.index ["order_id"], name: "index_workorders_on_order_id"
    t.index ["parent_uuid"], name: "index_workorders_on_parent_uuid"
    t.index ["product_id"], name: "index_workorders_on_product_id"
    t.index ["status", "updated_at"], name: "index_workorders_on_status_and_updated_at"
    t.index ["status"], name: "index_workorders_on_status"
    t.index ["updated_at"], name: "index_workorders_on_updated_at"
    t.index ["user_id"], name: "index_workorders_on_user_id"
    t.index ["uuid"], name: "index_workorders_on_uuid", unique: true
  end

  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "allocated_products", "associations"
  add_foreign_key "allocated_products", "batches"
  add_foreign_key "allocated_products", "iterations"
  add_foreign_key "allocated_products", "products"
  add_foreign_key "allocated_products", "workorders"
  add_foreign_key "apps", "users"
  add_foreign_key "area_downtime_categories", "areas"
  add_foreign_key "area_downtime_categories", "downtime_categories"
  add_foreign_key "associations", "boms"
  add_foreign_key "associations", "operations"
  add_foreign_key "batch_groups", "warehouses"
  add_foreign_key "batches", "batch_groups"
  add_foreign_key "batches", "products"
  add_foreign_key "batches", "suppliers"
  add_foreign_key "boms", "products"
  add_foreign_key "category_consumed_articles", "product_categories"
  add_foreign_key "category_consumed_articles", "productions"
  add_foreign_key "companies", "company_types"
  add_foreign_key "consumed_article_batches", "batches"
  add_foreign_key "consumed_article_batches", "consumed_articles"
  add_foreign_key "consumed_articles", "productions"
  add_foreign_key "consumed_articles", "products"
  add_foreign_key "customers", "companies"
  add_foreign_key "demand_line_items", "orders"
  add_foreign_key "demand_line_items", "products"
  add_foreign_key "documents", "document_categories"
  add_foreign_key "downtime_issues", "downtime_categories"
  add_foreign_key "downtimes", "downtime_categories"
  add_foreign_key "downtimes", "downtime_issues"
  add_foreign_key "downtimes", "machines"
  add_foreign_key "downtimes", "shifts"
  add_foreign_key "downtimes", "users"
  add_foreign_key "downtimes_workorders", "downtimes"
  add_foreign_key "downtimes_workorders", "workorders"
  add_foreign_key "inventories", "users"
  add_foreign_key "inventories", "warehouses"
  add_foreign_key "inventory_items", "batches"
  add_foreign_key "inventory_items", "inventories"
  add_foreign_key "inventory_items", "products"
  add_foreign_key "iterations", "workorders"
  add_foreign_key "machines", "printers"
  add_foreign_key "machines_operators", "machines"
  add_foreign_key "machines_operators", "operators"
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "operation_associations", "operations"
  add_foreign_key "operation_associations", "products"
  add_foreign_key "operation_quality_controls", "operations"
  add_foreign_key "operation_quality_controls", "quality_defects"
  add_foreign_key "operations", "boms"
  add_foreign_key "operations", "operations", column: "production_operation_id"
  add_foreign_key "operations", "operations", column: "production_quality_id"
  add_foreign_key "operations", "products"
  add_foreign_key "operations_machines", "machines"
  add_foreign_key "operations_machines", "operations"
  add_foreign_key "operator_allocations", "functions"
  add_foreign_key "operator_allocations", "machines"
  add_foreign_key "operator_allocations", "operators"
  add_foreign_key "operator_allocations", "shifts"
  add_foreign_key "operator_allocations_machines", "machines"
  add_foreign_key "operator_allocations_machines", "operator_allocations"
  add_foreign_key "operators", "functions"
  add_foreign_key "orders", "companies"
  add_foreign_key "orders", "customers"
  add_foreign_key "packagings", "batch_groups"
  add_foreign_key "packagings", "products"
  add_foreign_key "portal_order_items", "portal_orders"
  add_foreign_key "portal_order_items", "portal_products"
  add_foreign_key "portal_orders", "portals"
  add_foreign_key "portal_products", "portals"
  add_foreign_key "portal_users", "portals"
  add_foreign_key "prices", "products"
  add_foreign_key "prices", "suppliers"
  add_foreign_key "productions", "batches"
  add_foreign_key "productions", "boms"
  add_foreign_key "productions", "companies"
  add_foreign_key "productions", "machines"
  add_foreign_key "productions", "operations"
  add_foreign_key "productions", "orders"
  add_foreign_key "productions", "packagings"
  add_foreign_key "productions", "products"
  add_foreign_key "productions", "shifts"
  add_foreign_key "productions", "users"
  add_foreign_key "products", "companies"
  add_foreign_key "products", "product_categories"
  add_foreign_key "products", "warehouses", column: "default_warehouse_id"
  add_foreign_key "quality_checks", "machines"
  add_foreign_key "quality_checks", "operations"
  add_foreign_key "quality_checks", "products"
  add_foreign_key "quality_checks", "quality_defects"
  add_foreign_key "quality_checks", "users"
  add_foreign_key "stock_pickings", "batches"
  add_foreign_key "stock_pickings", "products"
  add_foreign_key "sub_productions", "operations"
  add_foreign_key "sub_productions", "productions"
  add_foreign_key "sub_productions", "products"
  add_foreign_key "sub_productions", "workorders"
  add_foreign_key "subscriptions", "companies"
  add_foreign_key "subscriptions", "subscription_types"
  add_foreign_key "team_resources", "functions"
  add_foreign_key "team_resources", "teams"
  add_foreign_key "team_resources_machines", "machines"
  add_foreign_key "team_resources_machines", "team_resources"
  add_foreign_key "teams", "areas"
  add_foreign_key "teams", "shifts"
  add_foreign_key "transactions", "inventories"
  add_foreign_key "transactions", "orders"
  add_foreign_key "transactions", "products"
  add_foreign_key "transactions", "stock_pickings"
  add_foreign_key "warehouses", "companies"
  add_foreign_key "warehouses", "printers"
  add_foreign_key "warehouses_products", "products"
  add_foreign_key "warehouses_products", "warehouses"
  add_foreign_key "wastes", "productions"
  add_foreign_key "wastes", "products"
  add_foreign_key "workorders", "boms"
  add_foreign_key "workorders", "companies"
  add_foreign_key "workorders", "machines"
  add_foreign_key "workorders", "orders"
  add_foreign_key "workorders", "products"
  add_foreign_key "workorders", "users"
end
