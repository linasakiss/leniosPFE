namespace :db_architecture_migration do
  require 'progress_bar'

  desc 'create existing companies tenants'
  task create_existing_companies_tenant: :environment do
    Company.all.each do |company|
      Apartment::Tenant.create(company.subdomain)
    end
  end

  ####    User   ####

  desc 'Migrate company users'
  task migrate_users: :environment do

    p '------------Migrating Users------------'
    bar = ProgressBar.new User.count

    Company.all.each do |company|
      password = { password: '12345678' }
      users = company.employees
      users.each do |user|
        Apartment::Tenant.switch(company.subdomain) do
          User.create(user.attributes.merge(password))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('users')
      end
    end
  end

  desc 'Destroy company users'
  task destroy_users: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        User.delete_all
      end
    end
  end

  ####    Warehouse   ####

  desc 'Migrate company warehouses'
  task migrate_warehouses: :environment do

    p '------------Migrating warehouses------------'
    bar = ProgressBar.new Warehouse.count

    Company.all.each do |company|
      warehouses = company.warehouses
      warehouses.each do |warehouse|
        Apartment::Tenant.switch(company.subdomain) do
          Warehouse.create(warehouse.attributes.except('company_id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('warehouses')
      end
    end
  end

  desc 'Destroy company warehouses'
  task destroy_warehouses: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Warehouse.delete_all
      end
    end
  end

  ####    Product    ####

  desc 'Migrate company products'
  task migrate_products: :environment do

    p '------------Migrating Products------------'
    bar = ProgressBar.new Product.count

    Company.all.each do |company|
      products = company.products
      products.each do |product|
        Apartment::Tenant.switch(company.subdomain) do
          Product.create(product.attributes.except('company_id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('products')
      end
    end
  end

  desc 'Destroy company products'
  task destroy_products: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Product.delete_all
      end
    end
  end

  ####    Customer    #####

  desc 'Migrate company customers'
  task migrate_customers: :environment do

    p '------------Migrating Customers------------'
    bar = ProgressBar.new Customer.count

    Company.all.each do |company|
      customers = company.customers
      customers.each do |customer|
        Apartment::Tenant.switch(company.subdomain) do
          Customer.create(customer.attributes.except('company_id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('customers')
      end
    end
  end

  desc 'Destroy company customers'
  task destroy_customers: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Customer.delete_all
      end
    end
  end

  ####    Order   ####

  desc 'Migrate company orders'
  task migrate_orders: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Orders------------'
    bar = ProgressBar.new Order.count

    Company.all.each do |company|
      orders = company.orders
      result = orders.map { |instance| transform_id_to_uuid(instance, 'Customer') }
      result.each do |order|
        Apartment::Tenant.switch(company.subdomain) do
          Order.create(transform_uuid_to_id(order, 'Customer').except('company_id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('orders')
      end
    end
  end

  desc 'Destroy company orders'
  task destroy_orders: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Order.delete_all
      end
    end
  end

  ####    Assosiation    #####

  desc 'Migrate product associations'
  task migrate_assosiations: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Associations------------'
    bar = ProgressBar.new Association.count

    Association.all.each do |association|
      tenant = association.component.company.subdomain
      result =  transform_id_to_uuid(association, 'Product', 'component')
      result =  transform_id_to_uuid(result, 'Product', 'final_product')
      Apartment::Tenant.switch(tenant) do
        result = transform_uuid_to_id(result, 'Product', 'component')
        result = transform_uuid_to_id(result, 'Product', 'final_product')
        Association.create(result)
        bar.increment!
      end
    end
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('associations')
      end
    end
  end

  desc 'destroy product associations'
  task destroy_assosiations: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Association.delete_all
      end
    end
  end

  ####     DeliveryNote    #####

  desc 'Migrate Delivery Notes'
  task migrate_delivery_notes: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Delivery Notes------------'
    bar = ProgressBar.new DeliveryNote.count

    Company.all.each do |company|
      delivery_notes = company.delivery_notes
      result =  delivery_notes.map { |instance| transform_id_to_uuid(instance, 'Warehouse') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'Order') }
      Apartment::Tenant.switch(company.subdomain) do
        result = result.map { |instance| transform_uuid_to_id(instance, 'Warehouse') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'Order') }
        result.each do |delivery_note|
          DeliveryNote.create(delivery_note.except('company_id'))
          bar.increment!
        end
        ActiveRecord::Base.connection.reset_pk_sequence!('delivery_notes')
      end
    end
  end

  desc 'destroy delivery Notes'
  task destroy_delivery_notes: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        DeliveryNote.delete_all
      end
    end
  end

  ####    Machine    #####

  desc 'Migrate company machines'
  task migrate_machines: :environment do

    p '------------Migrating Machines------------'
    bar = ProgressBar.new Machine.count

    Company.all.each do |company|
      machines = company.machines
      machines.each do |machine|
        Apartment::Tenant.switch(company.subdomain) do
          Machine.create(machine.attributes.except('company_id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('machines')
      end
    end
  end

  desc 'destroy company machines'
  task destroy_machines: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Machine.delete_all
      end
    end
  end

  ####     Price   ####

  desc 'Migrate product prices'
  task migrate_prices: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Prices------------'
    bar = ProgressBar.new Price.count

    Price.all.each do |price|
      result = transform_id_to_uuid(price, 'Product')
      Apartment::Tenant.switch(price.product.company.subdomain) do
        instance = transform_uuid_to_id(result, 'Product')
        Price.create(instance)
        bar.increment!
      end
    end
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('prices')
      end
    end
  end

  desc 'destroy product prices'
  task destroy_prices: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Price.delete_all
      end
    end
  end

  ####     Workorder   ####

  desc 'Migrate workorders'
  task migrate_workorders: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Workorders------------'
    bar = ProgressBar.new Workorder.count

    Company.all.each do |company|
      workorders = company.workorders
      result =  workorders.map { |instance| transform_id_to_uuid(instance, 'Product') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'Order') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'User') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'Machine') }
      Apartment::Tenant.switch(company.subdomain) do
        result = result.map { |instance| transform_uuid_to_id(instance, 'Product') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'Order') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'User') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'Machine') }
        result.each do |workorder|
          Workorder.create(workorder.except('company_id', 'id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('workorders')
      end
    end
  end

  desc 'destroy workorders'
  task destroy_workorders: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Workorder.delete_all
      end
    end
  end

  ###   Production    #####

  desc 'Migrate productions'
  task migrate_productions: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Productions------------'
    bar = ProgressBar.new Production.count

    Company.all.each do |company|
      productions = company.productions
      result =  productions.map { |instance| transform_id_to_uuid(instance, 'Product') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'Order') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'User') }
      result =  result.map { |instance| transform_id_to_uuid(instance, 'Machine') }
      Apartment::Tenant.switch(company.subdomain) do
        result = result.map { |instance| transform_uuid_to_id(instance, 'Product') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'Order') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'User') }
        result = result.map { |instance| transform_uuid_to_id(instance, 'Machine') }
        result.each do |production|
          Production.create!(production.except('company_id', 'id'))
          bar.increment!
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('productions')
      end
    end
  end

  desc 'destroy productions'
  task destroy_productions: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Production.delete_all
      end
    end
  end

  ####    WarehouseProduct ####

  desc 'Migrate warehouse products'
  task migrate_warehouse_products: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Warehouses products------------'
    bar = ProgressBar.new WarehousesProduct.count

    Company.all.each do |company|
      warehouses = company.warehouses
      warehouses.each do |warehouse|
        warehouses_products = warehouse.warehouses_products
        result = warehouses_products.map { |instance| transform_id_to_uuid(instance, 'Product')}
        warehouse_uuid = warehouse.uuid
        Apartment::Tenant.switch(company.subdomain) do
          warehouses_products = result.map { |instance| transform_uuid_to_id(instance, 'Product') }
          warehouse = Warehouse.find_by(uuid: warehouse_uuid)
          warehouses_products.each do |wp|
            warehouse.warehouses_products.create(wp.except('warehouse_id'))
            bar.increment!
          end
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('warehouses_products')
      end
    end
  end

  desc 'destroy warehouse products'
  task destroy_warehouse_products: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        WarehousesProduct.delete_all
      end
    end
  end

  ####    Transaction    ####

  desc 'migrate transactions products'
  task migrate_transactions: :environment do
    include RakeTasksHelpers::DBArchitectureMigrationHelper

    p '------------Migrating Transactions------------'
    bar = ProgressBar.new Transaction.count

    Company.all.each do |company|
      company.warehouses.each do |warehouse|
        transactions = warehouse.transactions
        result =  transactions.map { |instance| transform_id_to_uuid(instance, 'Product') }
        result =  result.map { |instance| transform_id_to_uuid(instance, 'Order') }
        result =  result.map { |instance| transform_id_to_uuid(instance, 'User') }
        result =  result.map { |instance| transform_id_to_uuid(instance, 'Warehouse') }
        result =  result.map { |instance| transform_id_to_uuid(instance, 'DeliveryNote') }
        Apartment::Tenant.switch(company.subdomain) do
          result =  result.map { |instance| transform_uuid_to_id(instance, 'Product') }
          result =  result.map { |instance| transform_uuid_to_id(instance, 'Order') }
          result =  result.map { |instance| transform_uuid_to_id(instance, 'User') }
          result =  result.map { |instance| transform_uuid_to_id(instance, 'Warehouse') }
          result =  result.map { |instance| transform_uuid_to_id(instance, 'DeliveryNote') }

          # result.sort_by!{ |transaction| transaction['id'] }
          result.each do |transaction|
            Transaction.create!(transaction)
            bar.increment!
          end
        end
      end
      Apartment::Tenant.switch(company.subdomain) do
        ActiveRecord::Base.connection.reset_pk_sequence!('warehouses_products')
      end
    end
  end

  desc 'destroy transactions'
  task destroy_transactions: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Transaction.delete_all
      end
    end
  end

  desc 'Fix DB pKeys'
  task fix_db_pkeys: :environment do
    DB_TABLES = %w[associations customers delivery_notes machines orders prices productions products transactions users warehouses warehouses_products workorders].freeze

    p '------------Fixing DB Primary key counter------------'
    bar = ProgressBar.new (Company.count * DB_TABLES.count)

    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        DB_TABLES.each do |table_name|
          ActiveRecord::Base.connection.execute "SELECT setval('#{table_name}_id_seq', (SELECT MAX(id) FROM #{table_name}));"
          bar.increment!
        end
      end
    end
  end
end
