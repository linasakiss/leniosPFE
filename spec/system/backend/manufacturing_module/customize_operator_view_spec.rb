require 'rails_helper'

RSpec.describe 'Customize Operator View', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    @current_company.update(manufacturing_operator_view_feature: true)
    Apartment::Tenant.switch(@current_company.subdomain) do
      seed_downtime_issue
      seed_final_product
      seed_bom(product: @product)
      seed_customer
      seed_machine
      seed_area(machine_ids: [@machine.id])
      seed_downtime_category(area_ids: [@area.id])
      seed_order(@customer)
      @user.add_role(:production_admin)
      @user.add_role(:production)
      @user.save
      @order.workorders.create!(product: @product, quantity: 30, user_id: @user.id, status: :pending)
      @order.workorders.create!(product: @product, quantity: 30, user_id: @user.id, machine_id: @machine.id, status: :pending)
      @component1 = create(:raw_material)
      @component2 = create(:raw_material)
      @component3 = create(:raw_material)
      @association1 = seed_association(component_id: @component1.id, final_product_id: @product.id, proportion: 0.3, unit: 'kg', global_waste_consumable: true, non_conformity_consumable: true, wastable: false, variable_consumption: true)
      @association2 = seed_association(component_id: @component2.id, final_product_id: @product.id, proportion: 0.3, unit: 'kg', global_waste_consumable: true, non_conformity_consumable: true, wastable: false, variable_consumption: false)
      @association3 = seed_association(component_id: @component3.id, final_product_id: @product.id, proportion: 0.1, unit: 'kg', global_waste_consumable: false, non_conformity_consumable: false, wastable: true, variable_consumption: false)
      @bom.associations << [@association1, @association2, @association3]
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enable me to have_checked_field  add production' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    @machine_2 = seed_machine(settings: { add_production: false, add_downtime: false, add_chrono_downtime: false, add_downtime_category: false })
    visit machines_path
    click_on @machine_2.name

    find('#add_production_checkbox').click

    seed_workorder(machine_id: @machine_2.id, status: 1)

    visit operator_view_path(@machine_2.id)
    expect(page).to have_text('AJOUTER UNE PRODUCTION')
  end

  it 'enable me to have_checked_field add a downtime ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    @machine_2 = seed_machine(settings: { add_production: false, add_downtime: false, add_chrono_downtime: false, add_downtime_category: false })

    visit machines_path
    click_on @machine_2.name

    find('#add_downtime_checkbox').click
    Apartment::Tenant.switch!(@current_company.subdomain)

    seed_workorder(machine_id: @machine_2.id, status: 1)

    visit operator_view_path(@machine_2.id)
    expect(page).to have_text('AJOUTER UN ARRÊT')
  end

  it 'enable me to have_checked_field add a chrono downtime ' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    @machine_2 = seed_machine(settings: { add_production: false, add_downtime: false, add_chrono_downtime: false, add_downtime_category: false })

    visit machines_path
    click_on @machine_2.name

    find('#add_chrono_downtime_checkbox').click
    Apartment::Tenant.switch!(@current_company.subdomain)

    seed_workorder(machine_id: @machine_2.id, status: 1)

    visit operator_view_path(@machine_2.id)
    expect(page).to have_css('i.material-icons', text: 'timer')
  end

  it 'enable me to have_checked_field add a downtime category ' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    machine = seed_machine(area_id: @area.id, settings: { add_production: false, add_downtime: false, add_chrono_downtime: false, add_downtime_category: false })
    seed_product
    seed_workorder(machine_id: machine.id, quantity: 10, product_id: @product.id, status: 'production')
    @user.add_role(:production_admin)
    @user.save

    Apartment::Tenant.switch!(@current_company.subdomain)

    visit '/areas'
    click_link 'edit'
    fill_in 'area[name]', with: @area.name
    select @machine.name, from: 'area_machine_ids'
    within '.actions' do
      click_button 'commit'
    end

    visit machines_path
    click_on machine.name

    find('#add_downtime_category_checkbox').click

    seed_workorder(machine_id: @machine.id, status: 1)

    visit operator_view_path(@machine.id)
    expect(page).to have_css('i.material-icons', text: 'warning')
  end
end
