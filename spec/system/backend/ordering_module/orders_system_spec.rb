require 'rails_helper'

RSpec.describe 'Orders Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_order_user
    @customers = []
    @products = []
    @orders = []

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"

    2.times { @products << seed_product }
    2.times { @customers << seed_customer }
    2.times { @orders << seed_order(@customers[0]) }
  end

  it 'enables me to list orders' do
    visit orders_path
    sign_in @user

    @orders.each do |order|
      expect(page).to have_text(order.customer.name.capitalize)
      expect(page).to have_text(order.beautiful_number)
      expect(page).to have_text(order.note)
    end
  end

  it 'enables me to edit orders' do
    order = @orders.first
    note = Faker::Company.catch_phrase

    visit order_path(order)
    sign_in @user

    expect(page).to have_text(@customers[0].name)
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(order.note)

    click_on 'edit'

    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    fill_in 'order[note]', with: note

    find("select[name*='product_id']").select @products[0].name
    find("input[name*='quantity']").fill_in(with: 3411)

    click_on 'commit'

    expect(page).to have_text('Commande a été modifiée avec succès')

    visit order_path(order)
    sign_in @user

    expect(page).to have_text(@customers[1].name)
    expect(page).to have_text(@order_user.full_name)
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(note)

    expect(page).to have_text(@products[0].name)
    expect(page).to have_text('3 411')
  end

  it 'enables me to delete orders' do
    @user.add_role(:orders)
    order = @orders[0]

    visit order_path(order)
    sign_in @user
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(order.beautiful_number)
  end

  it 'enables me to see history order ' do
    order = @orders.first
    new_note = Faker::Company.catch_phrase

    visit order_path(order)

    click_on 'edit'

    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    fill_in 'order[note]', with: new_note

    find("select[name*='product_id']").select @products[0].name
    find("input[name*='quantity']").fill_in(with: '5000')

    click_on 'commit'

    visit order_path(order)
    sign_in @user

    click_link 'history'
    expect(page).to have_text(new_note)
  end

  it 'enables me to view deleted portals' do
    order = @orders.first

    visit order_path(order)

    accept_alert do
      click_on 'delete'
    end

    click_on 'Destroyed order'
    expect(page).to have_text('destroy')

    click_on 'history'

    expect(page).to have_text('Supprimé')
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(order.customer_id)
    expect(page).to have_text(order.reference)
    expect(page).to have_text(order.uuid)
  end

  it 'enables me to add customer from orders form' do
    visit new_order_path

    click_on 'add_customer'

    fill_in 'customer[name]', with: 'company1'

    click_on 'OK'
    Apartment::Tenant.switch! @current_company.subdomain

    visit customers_path
    sign_in @user
    sleep 1
    expect(page).to have_text('company1')
  end
end
