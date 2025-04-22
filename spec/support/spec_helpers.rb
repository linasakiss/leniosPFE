module SpecHelpers
  include DeviseSpecHelpers
  include ActionView::Helpers::NumberHelper

  def select_materialize(warraper_id, selected_option)
    materialize_select_element = find("##{warraper_id}")
    materialize_select_element.find('input').click
    materialize_select_element.find('.select-wrapper li', text: selected_option).click
  end

  def setup_account
    @current_company = create(:company)
    seed_user
  end

  def mock_influx_client(params = {})
    client = double('influx_client')
    allow(InfluxDB2::Client).to receive(:new) { client }
    write_api = double('write_api')
    allow(client).to receive(:create_write_api) { write_api }
    query_api = double('query_api')
    allow(client).to receive(:create_query_api) { query_api }
    allow(query_api).to receive(:query) { params }
    allow(write_api).to receive(:write) { true }
    allow_any_instance_of(Timeseries::InfluxModel).to receive(:clean).and_return(params)
    allow_any_instance_of(OT::ProcessOtCounter).to receive(:mark_processed) do |_instance, args|
      mark_processed(args)
    end
    allow_any_instance_of(Timeseries::InfluxModel).to receive(:delete)
    client_delete_mock = instance_double('InfluxDB2::Client')
    allow(client_delete_mock).to receive(:create_delete_api) { client_delete_mock }
    allow_any_instance_of(Timeseries::InfluxModel).to receive(:where) do |_instance, args|
      if args[:counter_type] == 'good_parts'
        find_influx_point(params, 'good_parts')
      elsif args[:counter_type] == 'bad_parts'
        find_influx_point(params, 'bad_parts')
      else
        params
      end
    end
  end

  def convert_influx_point_format(points)
    result = []
    points.each_with_index do |point, index|
      result[index] = { "uuid": point[:uuid],
                        "processed": 'false',
                        "machine_id": point[:machine_id],
                        "counter_type": point[:counter_type],
                        "sensor_id": point[:sensor_id],
                        "_time": Time.zone.at(point[:timestamp]),
                        "_value": point[:count] }.to_json
      result[index] = JSON.parse(result[index])
    end
    result
  end

  def find_influx_point(points, counter_type)
    points.select { |point| point['counter_type'] == counter_type }
  end

  def mark_processed(point)
    point['processed'] = true
  end

  def setup_admin_account
    @current_company = create(:company)
    seed_admin_user
  end

  def setup_production_account
    @current_company = create(:company)
    seed_production_user
  end

  def setup_production_account_and_sign_in
    setup_production_account
    Apartment::Tenant.switch(@current_company.subdomain) do
      sign_in @production_user
    end
  end

  def setup_account_and_sign_in
    setup_account
    Apartment::Tenant.switch(@current_company.subdomain) do
      sign_in @user
    end
  end

  def manual_sign_in
    fill_in 'user_email', with: @user.email
    fill_in 'user_password', with: @user.password
    click_button 'commit'
    sleep 1
  end

  def setup_admin_account_and_sign_in
    setup_admin_account
    Apartment::Tenant.switch(@current_company.subdomain) do
      sign_in @admin_user
    end
  end

  def set_up_education_acount_and_sign_in
    @company_type = CompanyType.create(name: 'education', ordering: true, manufacturing: true, stock: true, expenses: true, portals: true)
    @current_company = create(:company, { company_type_id: @company_type.id })
    seed_user
    sign_in @user
  end

  def seed_user
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user = create(:user)
    end
  end

  def seed_admin_user
    Apartment::Tenant.switch(@current_company.subdomain) do
      @admin_user = create(:admin_user)
    end
  end

  def seed_production_user
    Apartment::Tenant.switch(@current_company.subdomain) do
      @production_user = create(:production_user)
    end
  end

  def seed_order_user
    Apartment::Tenant.switch(@current_company.subdomain) do
      @order_user = create(:order_user)
    end
  end

  def seed_pending_user
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user = create(:pending_user)
    end
  end

  def seed_warehouse
    Apartment::Tenant.switch(@current_company.subdomain) do
      @warehouse = create(:warehouse)
      @warehouse2 = create(:warehouse)
    end
  end

  def seed_product(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product = create(:final_product, options)
    end
  end

  def seed_operation_machines(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation_machine = create(:operations_machine, options)
    end
  end

  def seed_operation_quality_controls(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation_quality_control_value = create(:operation_quality_control_value, options)
      @operation_quality_control_conformity = create(:operation_quality_control_conformity, options)
    end
  end

  def seed_operation(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation = create(:operation, options)
    end
  end

  def seed_operation_type_quality(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation_quality = create(:operation_quality, options)
    end
  end

  def seed_semi_finished_product
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product = create(:semi_finished)
    end
  end

  def seed_product_category(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product_category = create(:product_category, options)
    end
  end

  def seed_products(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product = create(:final_product_with_quantity, options)
      @product_2 = create(:final_product_with_quantity, options)
      @product_3 = create(:final_product_with_quantity, options)
    end
  end

  def seed_raw_material_product_category
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product_category = create(:raw_material_product_category)
    end
  end

  def seed_final_product
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product = create(:final_product)
    end
  end

  def seed_raw_material(options = {})
    @product = create(:raw_material, options)
  end

  def seed_wastes(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @waste = create(:waste, options)
    end
  end

  def seed_association(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @association = create(:association, options)
    end
  end

  def seed_warehouse_products
    Apartment::Tenant.switch(@current_company.subdomain) do
      @product = create(:final_product)
      @warehouse.products << @product
    end
  end

  def seed_transactions(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @transaction = create(:transaction, options)
    end
  end

  def seed_customer
    Apartment::Tenant.switch(@current_company.subdomain) do
      @customer = create(:customer)
    end
  end

  def seed_sensors(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @sensor = create(:sensor, params)
      @sensor1 = create(:sensor, params)
    end
  end

  def seed_sensor(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @sensor = create(:sensor, params)
    end
  end

  def seed_company_type_public
    @company_type = create(:company_type_public)
  end

  def seed_downtime_issue
    Apartment::Tenant.switch(@current_company.subdomain) do
      @downtime_issue = create(:downtime_issue)
      @downtime_issue1 = create(:downtime_issue)
    end
  end

  def seed_downtime(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @downtime = create(:downtime, options)
    end
  end

  def seed_supplier
    Apartment::Tenant.switch(@current_company.subdomain) do
      @supplier = create(:supplier)
    end
  end

  def seed_order(customer)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @order = create(:order, customer: customer)
    end
  end

  def seed_machine(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @machine = create(:machine, params)
    end
  end

  def seed_downtime_category(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @downtime_category = create(:downtime_category, params)
    end
  end

  def seed_scale(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @scale = create(:scale, params)
    end
  end

  def seed_printer(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @printer = create(:printer, params)
    end
  end

  def seed_printer_warehouse
    @printer = create(:printer_warehouse)
  end

  def seed_shift(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @shift = create(:shift, params)
    end
  end

  def seed_area(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @area = create(:area, params)
    end
  end

  def seed_areas
    Apartment::Tenant.switch(@current_company.subdomain) do
      @area1 = create(:area)
      @area2 = create(:area)
    end
  end

  def seed_machine_with_area
    Apartment::Tenant.switch(@current_company.subdomain) do
      @machine = create(:area)
    end
  end

  def seed_dashboard_panel(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @dashboard_panel = create(:dashboard_panel, params)
    end
  end

  def seed_machines
    Apartment::Tenant.switch(@current_company.subdomain) do
      @machine = create(:machine)
      @machine2 = create(:machine)
    end
  end

  def seed_adminuser
    @adminuser = create(:adminuser)
  end

  def seed_production(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @production = create(:production, { user: @user || @production_user, machine: @machine }.merge(options))
    end
  end

  def seed_consumed_article(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @consumed_article = create(:consumed_article, options)
    end
  end

  def seed_app
    Apartment::Tenant.switch(@current_company.subdomain) do
      @app = create(:app)
    end
  end

  def seed_subscription_type
    Apartment::Tenant.switch(@current_company.subdomain) do
      @subscription_type = create(:subscription_type)
    end
  end

  def seed_subscription
    @subscription = create(:subscription)
  end

  def formatted_number(number)
    number_with_delimiter(number, delimiter: ' ').concat(' ').gsub(',0 ', '')
  end

  def seed_goal(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @goal = create(:goal, options)
    end
  end

  def seed_custom_properties(model, options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @custom_property = create(:custom_property, { related_model: model }.merge(options))
    end
  end

  def seed_dashboard
    Apartment::Tenant.switch(@current_company.subdomain) do
      @dashboard = create(:dashboard)
    end
  end

  def seed_panel
    Apartment::Tenant.switch(@current_company.subdomain) do
      @panel = create(:panel)
    end
  end

  def seed_function
    Apartment::Tenant.switch(@current_company.subdomain) do
      @function = create(:function)
    end
  end

  def seed_team(option = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @team = create(:team, option)
    end
  end

  def seed_team_resource
    Apartment::Tenant.switch(@current_company.subdomain) do
      @team_resource = create(:team_resource)
    end
  end

  def seed_operator_allocation
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operator_allocation = create(:operator_allocation)
    end
  end

  def seed_packaging(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @packaging = create(:packaging, params)
    end
  end

  def seed_workorder(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @workorder = create(:workorder, params)
    end
  end

  def seed_workorders(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @workorder = create(:workorder, params)
      @workorder1 = create(:workorder, params)
    end
  end

  def seed_batch
    Apartment::Tenant.switch(@current_company.subdomain) do
      @batch = create(:batch)
    end
  end

  def seed_batch_group
    Apartment::Tenant.switch(@current_company.subdomain) do
      @batch_group = create(:batch_group)
    end
  end

  def seed_operator
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operator = create(:operator)
    end
  end

  def seed_company
    Apartment::Tenant.switch(@current_company.subdomain) do
      @company = create(:company)
    end
  end

  def seed_bom(params = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @bom = create(:bom, params)
    end
  end

  def seed_quality_defect
    Apartment::Tenant.switch(@current_company.subdomain) do
      @quality_defect = create(:quality_defect_value_type)
      @quality_defect_conformity = create(:quality_defect_conformity_type)
    end
  end

  def seed_stock_picking_from_order
    Apartment::Tenant.switch(@current_company.subdomain) do
      order = @orders.first || create(:order)
      order.update!(step: 2)
      @stock_picking_from_order = create(:stock_picking, :from_order, origin_document: order)
    end
  end

  def seed_stock_picking_from_workorder
    Apartment::Tenant.switch(@current_company.subdomain) do
      @workorder = @order.workorders.create!(
        product: @product, quantity: 30, user_id: @user.id, machine_id: @machine.id, status: :pending
      )

      components = Array.new(3) { create(:raw_material) }
      associations = [
        { component: components[0], proportion: 0.3, global_waste_consumable: true, non_conformity_consumable: true, wastable: false, variable_consumption: true },
        { component: components[1], proportion: 0.3, global_waste_consumable: true, non_conformity_consumable: true, wastable: false, variable_consumption: false },
        { component: components[2], proportion: 0.1, global_waste_consumable: false, non_conformity_consumable: false, wastable: true, variable_consumption: false }
      ]

      associations.each do |assoc|
        @bom.associations << seed_association(
          component_id: assoc[:component].id,
          final_product_id: @product.id,
          proportion: assoc[:proportion],
          unit: 'kg',
          global_waste_consumable: assoc[:global_waste_consumable],
          non_conformity_consumable: assoc[:non_conformity_consumable],
          wastable: assoc[:wastable],
          variable_consumption: assoc[:variable_consumption]
        )
      end
      @stock_pickings = components.map.with_index do |component, idx|
        proportion = associations[idx][:proportion]
        create(
          :stock_picking_from_wo,
          :from_workorder,
          product: component,
          origin_document: @workorder,
          quantity: @workorder.quantity * proportion,
          remaining_quantity: @workorder.quantity * proportion,
          destination_location_id: @workorder.machine_id
        )
      end
    end
  end

  def seed_stock_picking_from_production
    Apartment::Tenant.switch(@current_company.subdomain) do
      production = create(:production, user: @user, machine: @machine, product: @product, workorder: @workorder)
      @stock_picking_from_production = create(:stock_picking_from_production, origin_document: production, origin_location_id: production.machine_id)
    end
  end

  def seed_delivery_note
    Apartment::Tenant.switch(@current_company.subdomain) do
      @delivery_note = create(:delivery_notes_transactions, transactions_count: 3) do |delivery_note|
        delivery_note.transactions.each_with_index do |transaction, index|
          transaction.update(
            product_id: create(:product).id,
            quantity: (200 + index * 50),
            warehouse_id: delivery_note.warehouse.id,
            transaction_type: 'out',
            user_id: create(:user).id,
            date: Time.current
          )
        end
      end
      @transaction1, @transaction2, @transaction3 = @delivery_note.transactions
    end
  end

  def seed_stock_picking_from_delivery_note
    Apartment::Tenant.switch(@current_company.subdomain) do
      @delivery_note = create(:delivery_notes_transactions, transactions_count: 3) do |delivery_note|
        delivery_note.transactions.each_with_index do |transaction, index|
          transaction.update!(
            product_id: create(:product).id,
            quantity: (200 + index * 50),
            warehouse_id: delivery_note.warehouse.id,
            transaction_type: 'out',
            user_id: create(:user).id,
            date: Time.current
          )
        end
      end
      @stock_pickings = @delivery_note.transactions.map do |trans|
        StockPicking.create!(
          product_id: trans.product_id,
          origin_document_type: 'DeliveryNote',
          origin_document_id: @delivery_note.id,
          quantity: trans.quantity,
          origin_location_type: 'Warehouse',
          origin_location_id: @delivery_note.warehouse_id,
          remaining_quantity: trans.quantity,
          status: 'open'
        )
      end
    end
  end

  def seed_stock_picking_for_user_from_warehouse
    Apartment::Tenant.switch(@current_company.subdomain) do
      user = @user
      @stock_picking_for_user_from_warehouse = create(:stock_pickings, :from_warehouse, :from_user, origin_document: user)
    end
  end

  def seed_stock_picking_for_user_from_machine
    Apartment::Tenant.switch(@current_company.subdomain) do
      user = @user
      @stock_picking_for_user_from_machine = create(:stock_pickings, :from_machine, :from_user, origin_document: user)
    end
  end
end
