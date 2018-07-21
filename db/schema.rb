# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your
# database schema. If you need to create the application database on another
# system, you should be using db:schema:load, not running all the migrations
# from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended that you check this file into your version control system.

<<<<<<< HEAD
<<<<<<< HEAD
ActiveRecord::Schema.define(version: 20180711211601) do
=======
ActiveRecord::Schema.define(version: 20180711143914) do
>>>>>>> d738552c976eb0e292055e2a96acf2c3a6912426
=======
ActiveRecord::Schema.define(version: 20180719142944) do
>>>>>>> 4b7af083b06ed4aa582d437091c5a69e0786335a

  create_table "associations", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
    t.integer  "component_id"
    t.integer  "final_product_id"
    t.float    "proportion",       limit: 24
    t.datetime "created_at",                  null: false
    t.datetime "updated_at",                  null: false
  end

<<<<<<< HEAD
  create_table "companies", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
    t.string   "name"
    t.string   "description"
    t.string   "subdomain"
    t.datetime "created_at",  null: false
    t.datetime "updated_at",  null: false
  end

  create_table "prices", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
=======
  create_table "companies", force: :cascade do |t|
    t.string   "name"
    t.string   "subdomain"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "prices", force: :cascade do |t|
>>>>>>> d738552c976eb0e292055e2a96acf2c3a6912426
    t.integer  "product_id"
<<<<<<< HEAD
    t.float    "buy_price",  limit: 24
    t.float    "sell_price", limit: 24
    t.boolean  "archived"
    t.datetime "created_at",            null: false
    t.datetime "updated_at",            null: false
=======
    t.float    "buy_price"
    t.float    "sell_price"
    t.boolean  "archived",   default: false
    t.datetime "created_at",                 null: false
    t.datetime "updated_at",                 null: false
>>>>>>> 4b7af083b06ed4aa582d437091c5a69e0786335a
    t.index ["product_id"], name: "index_prices_on_product_id", using: :btree
  end

  create_table "products", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
    t.string   "name"
    t.integer  "quantity",         default: 0
    t.string   "tag_name"
    t.boolean  "is_component"
    t.boolean  "is_final_product"
    t.datetime "created_at",                   null: false
    t.datetime "updated_at",                   null: false
  end

<<<<<<< HEAD
  create_table "table_company_users", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
    t.integer "company_id"
    t.integer "user_id"
    t.index ["company_id"], name: "index_table_company_users_on_company_id", using: :btree
    t.index ["user_id"], name: "index_table_company_users_on_user_id", using: :btree
  end

  create_table "warehouses", force: :cascade, options: "ENGINE=InnoDB DEFAULT CHARSET=utf8" do |t|
=======
  create_table "transactions", force: :cascade do |t|
    t.float    "quantity"
    t.integer  "transaction_type"
    t.integer  "product_id"
    t.integer  "warehouse_id"
    t.datetime "created_at",       null: false
    t.datetime "updated_at",       null: false
    t.string   "note"
    t.index ["product_id"], name: "index_transactions_on_product_id", using: :btree
  end

  create_table "users", force: :cascade do |t|
    t.string   "email",                  default: "", null: false
    t.string   "encrypted_password",     default: "", null: false
    t.string   "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer  "sign_in_count",          default: 0,  null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.inet     "current_sign_in_ip"
    t.inet     "last_sign_in_ip"
    t.string   "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string   "unconfirmed_email"
    t.integer  "failed_attempts",        default: 0,  null: false
    t.string   "unlock_token"
    t.datetime "locked_at"
    t.string   "firstname"
    t.string   "lastname"
    t.datetime "created_at",                          null: false
    t.datetime "updated_at",                          null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true, using: :btree
    t.index ["email"], name: "index_users_on_email", unique: true, using: :btree
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true, using: :btree
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true, using: :btree
  end

  create_table "warehouses", force: :cascade do |t|
>>>>>>> d738552c976eb0e292055e2a96acf2c3a6912426
    t.string   "name"
    t.string   "description"
    t.datetime "created_at",  null: false
    t.datetime "updated_at",  null: false
<<<<<<< HEAD
<<<<<<< HEAD
=======
    t.integer  "user_id"
>>>>>>> d738552c976eb0e292055e2a96acf2c3a6912426
=======
>>>>>>> 4b7af083b06ed4aa582d437091c5a69e0786335a
  end

  add_foreign_key "prices", "products"
  add_foreign_key "transactions", "products"
end
