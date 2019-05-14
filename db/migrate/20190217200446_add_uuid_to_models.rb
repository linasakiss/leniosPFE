class AddUuidToModels < ActiveRecord::Migration[5.2]
  MODELS = [Company, User, Warehouse, Customer, DeliveryNote, Machine, Order, Product, Production, Transaction].freeze

  def change
    ActiveRecord::Base.connection.execute 'CREATE SCHEMA IF NOT EXISTS shared_extensions;'
    # Enable UUID-OSSP
    ActiveRecord::Base.connection.execute 'CREATE EXTENSION IF NOT EXISTS "uuid-ossp" SCHEMA shared_extensions;'
    # Grant usage to public
    ActiveRecord::Base.connection.execute 'GRANT usage ON SCHEMA shared_extensions to PUBLIC;'

    add_column :companies,      :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :users,          :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :warehouses,     :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :customers,      :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :delivery_notes, :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :machines,       :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :orders,         :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :products,       :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :productions,    :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :transactions,   :uuid, :uuid, default: 'uuid_generate_v4()', null: false

    add_index :companies,      :uuid, unique: true
    add_index :users,          :uuid, unique: true
    add_index :warehouses,     :uuid, unique: true
    add_index :customers,      :uuid, unique: true
    add_index :delivery_notes, :uuid, unique: true
    add_index :machines,       :uuid, unique: true
    add_index :orders,         :uuid, unique: true
    add_index :products,       :uuid, unique: true
    add_index :productions,    :uuid, unique: true
    add_index :transactions,   :uuid, unique: true
  end
end
