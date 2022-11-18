require 'rails_helper'

RSpec.describe 'Operator View', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    @current_company.manufacturing_operator_view_feature = true
    @current_company.save
    seed_downtime_issue
    seed_final_product
    seed_customer
    seed_machine
    seed_order(@customer)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production_admin)
      @user.add_role(:production)
      @user.save
      @order.workorders.create!(product: @product, quantity: 30, user_id: @user.id, status: :pending)
      @order.workorders.create!(product: @product, quantity: 30, user_id: @user.id, machine_id: @machine.id, status: :pending)
      @component = create(:raw_material)
      @component2 = create(:raw_material)
      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 0.3, unit: 'kg')
      @association2 = seed_association(component_id: @component2.id, final_product_id: @product.id, proportion: 0.12, unit: 'kg')
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to launch a production' do
    visit operator_view_path(@machine.id)

    find('.start-prod').click

    find('.add-production').click

    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0002'
    fill_in 'duration_hours', with: '2'
    fill_in 'duration_minutes', with: '0'
    fill_in 'production[quantity]', with: '20'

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

    find('.add-production').click

    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0003'
    fill_in 'duration_hours', with: '1'
    fill_in 'duration_minutes', with: '0'
    fill_in 'production[quantity]', with: '23'
    fill_in 'production[total_weight]', with: '12'

    find('.create-prod').click

    visit production_path(1)
    expect(page).to have_text('12 kg')
    expect(page).to have_text('521,739 g')

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(ConsumedArticle.last.quantity.round(5)).to eq(3.42857)
      expect(ConsumedArticle.first.quantity.round(5)).to eq(8.57143)
    end
  end

  it 'enable user to create production with unit_weight' do
    visit operator_view_path(@machine.id)

    find('.start-prod').click

    find('.add-production').click

    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0004'
    fill_in 'duration_hours', with: '0'
    fill_in 'duration_minutes', with: '30'
    fill_in 'production[quantity]', with: '13'
    fill_in 'production[unit_weight]', with: '430'

    find('.create-prod').click

    visit production_path(1)

    expect(page).to have_text('5,59 kg')
    expect(page).to have_text('430 g')

    Apartment::Tenant.switch(@current_company.subdomain) do
      expect(ConsumedArticle.last.quantity.round(5)).to eq(1.59714)
      expect(ConsumedArticle.first.quantity.round(5)).to eq(3.99286)
    end
  end
end
