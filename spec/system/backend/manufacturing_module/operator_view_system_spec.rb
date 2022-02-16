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
      @order.workorders.create(product: @product, quantity: 30, user_id: @user.id)
      @order.workorders.create(product: @product, quantity: 30, user_id: @user.id, machine_id: @machine.id)
    end

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to launch a production' do
    visit production_board_path

    click_link 'add_circle_outline'

    fill_in 'order[duedate]', with: Time.zone.now + 7.days
    fill_in 'order[note]', with: 'note'
    find('select[name="order[workorders_attributes][0][product_id]"]').select(@product.name)
    fill_in 'order[workorders_attributes][0][quantity]', with: '30'

    click_button 'commit'

    visit operator_view_path(@machine.id)

    find('a.btn-floating.btn-small.light-green.modal-trigger').click

    find('a.btn-small.light-green.modal-trigger').click
    fill_in 'production[date]', with: Time.zone.now
    fill_in 'production_number', with: '0002'
    fill_in 'duration_hours', with: '2'
    fill_in 'duration_minutes', with: '0'
    fill_in 'production[quantity]', with: '20'
    fill_in 'production[weight]', with: '0'
    click_button 'commit'

    expect(page).to have_text('10')
  end

  it 'enables me to add downtime' do
    visit operator_view_path(@machine.id)
    find('a.btn-floating.btn-small.light-green.modal-trigger').click

    find('a.btn-small.red.modal-trigger').click
    within find('.modal-content') do
      fill_in 'downtime[end_datetime]', with: (Time.zone.now + 1.day)
      select @user.full_name, from: 'downtime_user_id'
      find('select[name="downtime[downtime_issue_id]"').select(@downtime_issue.name)
      fill_in 'downtime[note]', with: 'new downtime'
      fill_in 'duration_hours', with: '2'
      fill_in 'duration_minutes', with: '0'
      click_button 'commit'
    end

    visit machine_path(@machine.id)
    fill_in 'since', with: Time.zone.now
    (fill_in 'till', with: (Time.zone.now + 3.days)).native.send_keys(:return)

    expect(page).to have_css('.highlight.responsive-table')

    within find('.highlight.responsive-table') do
      expect(page).to have_text(@downtime_issue.name)
    end
  end
end
