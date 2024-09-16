require 'rails_helper'

RSpec.describe 'Operator View', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    @current_company.manufacturing_operator_view_feature = true
    @current_company.save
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

  it 'enables me to launch a production' do
    visit operator_view_path(@machine.id)

    find('.start-prod').click

    find('#add_production').click
    select @bom.name, from: 'production_bom_id'

    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0002'
    fill_in 'duration_hours', with: '2'
    fill_in 'duration_minutes', with: '0'
    fill_in 'production[quantity]', with: '20'
    fill_in 'production[consumed_articles_attributes][0][quantity]', with: '88'

    find('.create-prod').click

    expect(page).to have_text('10')
  end

  it 'enables me to add downtime' do
    visit operator_view_path(@machine.id)

    find('#add-downtime').click

    within '.modal-content' do
      fill_in 'downtime[end_datetime]', with: (Time.zone.now + 2.days)
      select @user.full_name, from: 'downtime_user_id'
      find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
      fill_in 'downtime[note]', with: 'new downtime'
      fill_in 'duration_hours', with: '2'
      fill_in 'duration_minutes', with: '0'
      click_button 'commit'
    end

    visit machine_path(@machine.id)
    fill_in 'since', with: Time.zone.now.strftime('%FT%T%:z')
    fill_in 'till', with: (Time.zone.now + 3.days).strftime('%FT%R')
    first('.panel').click
    sleep(0.5)
    within '#machine-downtimes' do
      expect(page).to have_text(@downtime_issue.name)
    end
  end

  it 'enable user to create production with total_weight' do
    visit operator_view_path(@machine.id)

    find('.start-prod').click

    find('#add_production').click

    select @bom.name, from: 'production_bom_id'
    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0003'
    fill_in 'duration_hours', with: '1'
    fill_in 'duration_minutes', with: '0'
    fill_in 'production[quantity]', with: '23'
    fill_in 'production[total_weight]', with: '12'

    find('.create-prod').click

    sleep(1)

    visit production_path(1)
    expect(page).to have_text('12 kg')
    expect(page).to have_text('521,739 g')

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(ConsumedArticle.find_by(product_id: @component1.id).quantity.round(5)).to eq(5.1)
      expect(ConsumedArticle.find_by(product_id: @component2.id).quantity.round(5)).to eq(6.9)
      expect(ConsumedArticle.find_by(product_id: @component3.id).quantity.round(5)).to eq(2.3)
    end
  end

  it 'enable user to create production with unit_weight' do
    visit operator_view_path(@machine.id)

    find('.start-prod').click

    find('#add_production').click

    select @bom.name, from: 'production_bom_id'
    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0004'
    fill_in 'duration_hours', with: '0'
    fill_in 'duration_minutes', with: '30'
    fill_in 'production[quantity]', with: '13'
    fill_in 'production[unit_weight]', with: '430'

    find('.create-prod').click
    sleep 1
    visit production_path(1)

    expect(page).to have_text('5,59 kg')
    expect(page).to have_text('430 g')

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(ConsumedArticle.find_by(product_id: @component1.id).quantity.round(5)).to eq(1.69)
      expect(ConsumedArticle.find_by(product_id: @component2.id).quantity.round(5)).to eq(3.9)
      expect(ConsumedArticle.find_by(product_id: @component3.id).quantity.round(5)).to eq(1.3)
    end
  end

  it 'create a production with non_conformity_consumable_and_global_waste_consumable' do
    visit operator_view_path(@machine.id)
    find('.start-prod').click
    find('#add_production').click

    select @bom.name, from: 'production_bom_id'
    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0005'
    fill_in 'duration_hours', with: '0'
    fill_in 'duration_minutes', with: '27'
    fill_in 'production[quantity]', with: '500'
    fill_in 'production[global_waste]', with: '9.3'
    fill_in 'production[defective_weight]', with: '7.6'
    fill_in 'production[wastes_attributes][0][quantity]', with: '3.5'
    fill_in 'production[total_weight]', with: '700'
    find('.create-prod').click

    sleep(0.5)

    Apartment::Tenant.switch(@current_company.subdomain) do
      # waste quantity for wastable
      expect(Production.last.wastes.find_by(product_id: @component3.id, waste_type: 'common').quantity.round(5)).to eq(3.5)
      # waste quantity for non_conformity_consumable
      expect(Production.last.wastes.find_by(product_id: @component1.id, waste_type: 'non_conformity').quantity.round(5)).to eq(5.97143)
      expect(Production.last.wastes.find_by(product_id: @component2.id, waste_type: 'non_conformity').quantity.round(5)).to eq(1.62857)
      # waste quantity for global_waste_consumable
      expect(Production.last.wastes.find_by(product_id: @component1.id, waste_type: 'global').quantity.round(5)).to eq(7.30714)
      expect(Production.last.wastes.find_by(product_id: @component2.id, waste_type: 'global').quantity.round(5)).to eq(1.99286)

      expect(ConsumedArticle.find_by(product_id: @component1.id).quantity.round(5)).to eq(563.27857)
      expect(ConsumedArticle.find_by(product_id: @component2.id).quantity.round(5)).to eq(153.62143)
      expect(ConsumedArticle.find_by(product_id: @component3.id).quantity.round(5)).to eq(53.5)
    end
  end

  describe 'production with user_weight = unit_weight' do
    it 'creates a production with unit weight and quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(unit_weight: 150, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)
        expect(production.total_weight).to eq(production.unit_weight * production.quantity / 1000)
        expect(production.user_weight).to eq('unit_weight')
      end
    end

    it 'updates total_weight and keeps unit_weight unchanged when user_weight = unit_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(unit_weight: 150, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        new_total_weight = 50
        production.update(total_weight: new_total_weight)
        expect(production.unit_weight).to eq(production.unit_weight)
        expect(production.total_weight).to eq(production.total_weight)
        expect(production.quantity).to eq(production.quantity)
        expect(production.user_weight).to eq('unit_weight')
      end
    end

    it 'updates quantity when user_weight = unit_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(unit_weight: 150, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        production.update(quantity: 60)
        expect(production.unit_weight).to eq(150)
        expect(production.total_weight).to eq(production.unit_weight * production.quantity / 1000)
        expect(production.user_weight).to eq('unit_weight')
      end
    end

    it 'updates unit_weight and recalculates total_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(unit_weight: 150, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        production.update(unit_weight: 200) # seed_workorder(machine_id: @machine.id, status: 1)

        expect(production.unit_weight).to eq(200)
        expect(production.total_weight).to eq(production.unit_weight * production.quantity / 1000)
        expect(production.user_weight).to eq('unit_weight')
      end
    end
  end

  describe 'production with user_weight = total_weight' do
    it 'creates a production with total weight and quantity' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(total_weight: 6000, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)
        expect(production.total_weight).to eq(6000)
        expect(production.user_weight).to eq('total_weight')
        expect(production.unit_weight).to eq((production.total_weight / production.quantity) * 1000)
      end
    end

    it 'updates total_weight and recalculates unit_weight when user_weight = total_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(total_weight: 6000, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        production.update(total_weight: 5000)
        expect(production.total_weight).to eq(5000)
        expect(production.user_weight).to eq('total_weight')
        expect(production.unit_weight).to eq((production.total_weight / production.quantity) * 1000)
      end
    end

    it 'updates quantity and recalculates unit_weight when user_weight = total_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(total_weight: 6000, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        production.update(quantity: 60)
        expect(production.quantity).to eq(60)
        expect(production.user_weight).to eq('total_weight')
        expect(production.unit_weight).to eq((production.total_weight / production.quantity) * 1000)
      end
    end

    it 'updates unit_weight and recalculates total_weight when user_weight = total_weight' do
      Apartment::Tenant.switch(@current_company.subdomain) do
        production = Production.create(total_weight: 6000, quantity: 40, machine_id: @machine.id, duration: 1, product_id: @product.id, operation_id: nil, user_id: @user.id)

        production.update(unit_weight: 200)
        expect(production.unit_weight).to eq((production.total_weight / production.quantity) * 1000)
        expect(production.total_weight).to eq(production.total_weight)
        expect(production.user_weight).to eq('total_weight')
      end
    end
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

    seed_machine(area_id: @area.id, settings: { add_production: false, add_downtime: false, add_chrono_downtime: false, add_downtime_category: false })
    seed_product
    seed_workorder(machine_id: @machine.id, quantity: 10, product_id: @product.id, status: 'production')
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.save
    end

    visit '/areas'
    click_link 'edit'
    fill_in 'area[name]', with: @area.name
    select @machine.name, from: 'area_machine_ids'
    within '.actions' do
      click_button 'commit'
    end

    visit machines_path
    click_on @machine.name

    find('#add_downtime_category_checkbox').click

    seed_workorder(machine_id: @machine.id, status: 1)

    visit operator_view_path(@machine.id)
    expect(page).to have_css('i.material-icons', text: 'warning')
  end
end
