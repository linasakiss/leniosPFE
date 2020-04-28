namespace :db_examples do
  require 'progress_bar'
  require 'awesome_print'
  require 'date'
  desc "seed dummy examples"
  task seed_dummy: :environment do
    dummy_company = Company.find_or_create_by(subdomain: 'dummy', name: 'Dummy Company', description: 'un example de societe')
    Apartment::Tenant.switch(dummy_company.subdomain) do
      bar = ProgressBar.new(7)
      ap '------------Creating User------------'

      user = User.create(email: 'dummy2@company.com', password: 'test1234', firstname: 'user_name', lastname: 'user_lastname')
      bar.increment! 1
      ap user
      puts 'Done'.green

      ap '------------Creating Customers------------'
  
      customer = Customer.find_or_create_by(name: 'customer1', contact_name: 'Mr. John', telephone: '12345678', email: 'john.doe@gmail.com', note: ' my first client' )
      customer2 = Customer.find_or_create_by(name: 'Milka', contact_name: 'Mr. David', telephone: '2312345678', email: 'david.milka@gmail.com', note: ' the milka man' )
      bar.increment! 1
      ap customer
      ap customer2
      puts 'Done'.green

      ap '------------Creating Product Component ------------'
  
      product_component = Product.find_or_create_by(name: 'wood', quantity: '0', is_component: true, is_final_product: false, reference: 'reference#0111', code: '145021458' )
      product_component_1 = Product.find_or_create_by(name: 'steel', quantity: '0', is_component: true, is_final_product: false, reference: 'reference#0222', code: '1450232158' )
      bar.increment! 1
      ap product_component
      ap product_component_1
      puts 'Done'.green
      
      ap '------------Creating  Final Product------------'
      
      product_final = Product.find_or_create_by(name: 'Chair', quantity: '0', is_component: false, is_final_product: true, reference: 'reference#0123', code: '01234859713' )
      product_final_1 = Product.find_or_create_by(name: 'Computer', quantity: '0', is_component: false, is_final_product: true, reference: 'reference#912', code: '1242084')
      bar.increment! 1
      ap product_final
      ap product_final_1
      puts'Done'.green

      ap '------------Creating  Association------------'

      product_component.update(is_component: true)
      association = Association.create(component_id: product_component.id, final_product_id: product_final.id, proportion: '5')

      product_component_1.update(is_component: true)
      association1 = Association.create(component_id: product_component_1.id, final_product_id: product_final_1.id, proportion: '9')

      bar.increment! 1
      ap association
      ap association1
      puts 'Done'.green

      ap '------------Creating  Warehouse------------'

      warehouse = Warehouse.find_or_create_by(name: 'warehouse_1', description: 'my main warehouse')
      warehouse_2 = Warehouse.find_or_create_by(name: 'warehouse_2', description: 'another warehouse')
      bar.increment! 1
      ap warehouse
      ap warehouse_2
      puts 'Done'.green

      ap '------------Creating transactions Product------------'

      t = warehouse.transactions.create(
          product_id: product_component.id,
          quantity: 10,
          transaction_type: 0,
          note: 'test',
          user: user,
          date: Time.zone.now,
          uuid: "5026f362-c745-41b7-a2de-5487a5217402"
        )

        t2 = warehouse_2.transactions.create(
          product_id: product_component_1.id,
          quantity: 10,
          transaction_type: 0,
          note: 'test',
          user: user,
          date: Time.zone.now,
          uuid: "5026f362-c745-41b7-a2de-5487a5217992"
        )

        t3 = warehouse.transactions.create(
          product_id: product_final.id,
          quantity: 10,
          transaction_type: 0,
          note: 'test',
          user: user,
          date: Time.zone.now,
          uuid: "5026f362-c745-41b7-a2de-5487a5217552"
        )

        t4 = warehouse_2.transactions.create(
          product_id: product_final_1.id,
          quantity: 10,
          transaction_type: 0,
          note: 'test',
          user: user,
          date: Time.zone.now,
          uuid: "5026f362-c745-41b7-a2de-5487a5217882"
        )

        ap warehouse.transactions
        ap warehouse_2.transactions

        ap '------------Creating  Machines------------'

        machine_wood = Machine.find_or_create_by(name: 'machine_1', description: 'Wood Producer')
        steel_machine = Machine.find_or_create_by(name: ' Forgery', description: 'Steel producer')
        bar.increment! 1
        ap machine_wood
        ap steel_machine
        puts 'Done'.green

        ap '------------Creating  Orders------------'

        prod = Product.find_by(name: 'Chair')
        prod2 = Product.find_by(name: 'Computer')
        w = Workorder.find_or_create_by(machine_id: nil, user_id: user.id, quantity: 50, product_id:  prod.id, internal: false)
        w2 = Workorder.find_or_create_by(machine_id: nil, user_id: user.id, quantity: 20, product_id:  prod2.id, internal: false)
        ap w

        order = Order.find_or_initialize_by(uuid: '7392-12312-1231-2112').tap do |order|
          order.duedate = Time.now + 1.month
          order.note ='note'
          order.customer_id = customer.id
          order.workorders << w
          order.pending!
          order.save
        end

        order2 = Order.find_or_initialize_by(uuid: '5622-12312-1231-2112').tap do |order|
          order.duedate = Time.now + 1.month
          order.note ='note'
          order.customer_id = customer.id
          order.workorders << w2
          order.pending!
          order.save
        end

        ap '------------Creating  Productions------------'

        production = Production.find_or_create_by(quantity: 5, duration: 3, product_id: prod.id , user_id: User.all.first.id, order_id: order.id , machine_id: machine_wood.id , date: Time.now ,defective_quantity: 1, workorder_id: w.id)
        production2 = Production.find_or_create_by(quantity: 10, duration: 4, product_id: prod2.id , user_id: User.all.first.id, order_id: order2.id , machine_id: steel_machine.id , date: Time.now ,defective_quantity: 2, workorder_id: w2.id)
        ap production
        ap production2
    end
  end
end
