require 'rails_helper'

RSpec.describe 'Orders board Feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @customers = []
    @products = []

    2.times { @products << seed_product }
    2.times { @customers << seed_customer }
    seed_order_user

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create orders' do
    # Missing signin

    visit new_order_path

    # First Order
    select @customers[0].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    select @products[0].name, from: 'order[demand_line_items_attributes][0][product_id]'
    fill_in 'order[demand_line_items_attributes][0][quantity]', with: 34

    within '.actions' do
      click_on 'commit'
    end

    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    # Expectations by first order
    expect(page).to have_text('Commande a été ajoutée avec succès')

    find('.pending-cards')

    within '.pending-cards' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      expect(Order.last.customer.name).to eq(@customers[0].name)
      expect(Order.last.customer.name).not_to eq(@customers[1].name)
      expect(Order.last.beautiful_number).to eq('0001')
      expect(page).to have_text(I18n.l(Time.zone.now + 2.days, format: '%d %b').upcase)
    end

    click_on(class: 'extend-order-1')

    expect(page).to have_text(@products[0].name)
    expect(page).to_not have_text(@products[1].name)
    expect(page).to have_text(34)

    # Second Order

    visit new_order_path
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 10.days)
    select @products[1].name, from: 'order[demand_line_items_attributes][0][product_id]'
    fill_in 'order[demand_line_items_attributes][0][quantity]', with: 123

    within '.actions' do
      click_on 'commit'
    end
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    # Expectations by second Order
    expect(page).to have_text('Commande a été ajoutée avec succès')

    visit board_orders_path
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    sleep(1)
    within '.pending-cards' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      expect(Order.last.customer.name).to eq(@customers[1].name)
      expect(Order.last.beautiful_number).to eq('0002')
      expect(page).to have_text(I18n.l(Time.zone.now + 10.days, format: '%d %b').upcase)
    end

    Apartment::Tenant.switch(@current_company.subdomain) do
      click_on(class: "extend-order-#{Order.last.id}")

      expect(page).to have_text(@products[1].name)
      expect(page).to_not have_text(@products[0].name)
      expect(page).to have_text(123)
    end
  end

  it 'enables me to edit orders from board' do
    @order = seed_order(@customers[0])

    visit board_orders_path

    sleep(1)
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    click_on(class: "extend-order-#{@order.id}")
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    click_on 'edit'
    sleep(3)
    expect(page.current_path).to eq edit_order_path(@order)
  end

  it 'enables me to move orders between columns' do
    @orders = []
    2.times { @orders << seed_order(@customers[0]) }

    visit board_orders_path
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end

    sleep 0.8
    scroll_to(find('.pending-cards'), align: :top)
    within find('.pending-cards') do
      expect(page).to have_text(@customers[0].name)
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_no_css('.card')
    end

    Capybara.page.current_window.resize_to(600, 1120)

    sleep 0.8
    scroll_to(".card-#{@orders[0].id}", align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'arrow_forward'
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find(".card-#{@orders[0].id}"), align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'arrow_forward'
    end

    sleep 0.8
    scroll_to(find('.stocked-cards'), align: :top)
    within find('.stocked-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find(".card-#{@orders[0].id}"), align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'arrow_forward'
    end

    sleep 0.8
    scroll_to(find('.delivered-cards'), align: :top)
    within find('.delivered-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.stocked-cards'), align: :top)
    within find('.stocked-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find(".card-#{@orders[0].id}"), align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'home'
    end

    sleep 0.8
    scroll_to(find('.delivered-cards'), align: :top)
    within find('.delivered-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.stocked-cards'), align: :top)
    within find('.stocked-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find(".card-#{@orders[0].id}"), align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'settings_applications'
    end

    sleep 0.8
    scroll_to(find('.delivered-cards'), align: :top)
    within find('.delivered-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.stocked-cards'), align: :top)
    within find('.stocked-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.pending-cards'), align: :top)
    within find('.pending-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find(".card-#{@orders[0].id}"), align: :top)
    within find(".card-#{@orders[0].id}") do
      click_on 'access_time'
    end

    sleep 0.8
    scroll_to(find('.delivered-cards'), align: :top)
    within find('.delivered-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.stocked-cards'), align: :top)
    within find('.stocked-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.production-cards'), align: :top)
    within find('.production-cards') do
      expect(page).to have_no_css(".card-#{@orders[0].id}")
      expect(page).to have_no_css(".card-#{@orders[1].id}")
    end

    sleep 0.8
    scroll_to(find('.pending-cards'), align: :top)
    within find('.pending-cards') do
      expect(page).to have_css(".card-#{@orders[0].id}")
      expect(page).to have_css(".card-#{@orders[1].id}")
    end
    Capybara.page.current_window.resize_to(1400, 1990)
  end

  it 'enable me to create order with custom_property' do
    Capybara.page.current_window.resize_to(1400, 1990)

    seed_customer
    seed_product
    seed_custom_properties('Order')

    visit 'orders/new'
    select @customer.name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'

    fill_in 'order[duedate]', with: Time.zone.now + 7.days
    fill_in 'order[note]', with: 'note'
    fill_in "order[#{@custom_property.label}]", with: 'successful'
    select @product.name, from: 'order[demand_line_items_attributes][0][product_id]'
    fill_in 'order[demand_line_items_attributes][0][quantity]', with: '30'

    within '.actions' do
      click_button 'commit'
    end

    click_on(class: 'extend-order-1')
    expect(page).to have_content(@custom_property.label)
    expect(page).to have_content('successful')
    expect(page).to have_text(@order_user.full_name)
  end

  it 'display order with custom_property labe and internal_name' do
    seed_product
    seed_order(@customer)
    visit "orders/#{@order.id}"
    expect(page).to have_text('export_to')
    expect(page).to have_text('Germany')
  end

  it 'enable user to add delivered_order from order show' do
    seed_order(@customer)
    seed_warehouse
    seed_product
    @order.update(step: 'stocked')
    visit "orders/#{@order.id}"
    click_on ' Livraisons'
    click_on '+ Ajouter Un bon de livraison'
    select @warehouse.name, from: 'delivery_note_warehouse_id'
    fill_in 'delivery_note[duedate]',	with: Time.zone.today
    select @product.name, from: 'delivery_note_transactions_attributes_replace_this_product_id'
    fill_in 'delivery_note[transactions_attributes][replace_this][quantity]',	with: 100
    click_button 'commit'

    expect(page).to have_text('Le bon de livraison a été créé avec succès')
  end
end
