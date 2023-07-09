module SpecHelpers
  include DeviseSpecHelpers
  include ActionView::Helpers::NumberHelper

  def setup_account
    @current_company = create(:company)
    seed_user
  end

  def mock_influx_client
    client = double('influx_client')
    allow(InfluxDB2::Client).to receive(:new) { client }
    write_api = double('write_api')
    allow(client).to receive(:create_write_api) { write_api }
    allow(write_api).to receive(:write) { true }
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

  def seed_operation_machine
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation_machine = create(:operations_machine)
    end
  end

  def seed_operation_machines(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation_machine = create(:operations_machine, options)
    end
  end

  def seed_operation(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @operation = create(:operation, options)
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

  def seed_transactions
    Apartment::Tenant.switch(@current_company.subdomain) do
      @transaction = create(:transaction)
    end
  end

  def seed_customer
    Apartment::Tenant.switch(@current_company.subdomain) do
      @customer = create(:customer)
    end
  end

  def seed_sensor
    Apartment::Tenant.switch(@current_company.subdomain) do
      @sensor = create(:sensor)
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

  def seed_machine
    Apartment::Tenant.switch(@current_company.subdomain) do
      @machine = create(:machine)
    end
  end

  def seed_machine_with_area
    Apartment::Tenant.switch(@current_company.subdomain) do
      @machine = create(:area)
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

  def formatted_number(number)
    number_with_delimiter(number, delimiter: ' ').concat(' ').gsub(',0 ', '')
  end

  def seed_goal(options = {})
    Apartment::Tenant.switch(@current_company.subdomain) do
      @goal = create(:goal, options)
    end
  end

  def seed_custom_properties(model)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @custom_property = create(:custom_property, related_model: model)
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
end
