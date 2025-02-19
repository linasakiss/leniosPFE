require 'rails_helper'

RSpec.describe 'Warehouses alert', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    seed_warehouse
    seed_products
    seed_warehouse_products
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to check stock min alert' do
    visit stock_warehouses_overview_path

    # Add a product to the first warehouse
    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '50'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    # Add a product to the seconde warehouse
    within "##{dom_id(@warehouse2)}" do
      click_on 'add_box'
    end

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '250'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name, count: 2)

    within "##{dom_id(@warehouse)}" do
      expect(page).to have_text('50')
      expect(page).to have_css('span.bg-orange-500', count: 1)
      expect(page).to have_css('span.bg-red-600.rounded-full', text: '1')
    end

    within "##{dom_id(@warehouse2)}" do
      expect(page).to have_text('250')
      expect(page).to have_css('span.bg-gray-500', count: 1)
      expect(page).not_to have_css('span.bg-red-600.rounded-full')
    end

    find('a.relative.inline-flex').click

    expect(page).to have_css('span.badge', text: 'total 1')
    expect(page).to have_text(@product.name)
    expect(page).to have_text(@product.reference)
    expect(page).to have_text('50')
    expect(page).to have_text('200')
    expect(page).to have_text('300')
    expect(page).to have_text('-150')
    expect(page).to have_css('i.material-icons', text: 'download')
  end

  it 'enables me to check stock max alert' do
    visit stock_warehouses_overview_path

    # Add a product to the first warehouse
    find('i.material-icons', text: 'add_box', match: :first).click

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '300'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    # Add a product to the seconde warehouse
    within "##{dom_id(@warehouse2)}" do
      click_on 'add_box'
    end

    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '250'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name, count: 2)

    within "##{dom_id(@warehouse)}" do
      expect(page).to have_text('300')
      expect(page).to have_css('span.bg-red-500', count: 1)
      expect(page).to have_css('span.bg-red-600.rounded-full', text: '1')
    end

    within "##{dom_id(@warehouse2)}" do
      expect(page).to have_text('250')
      expect(page).to have_css('span.bg-gray-500', count: 1)
      expect(page).not_to have_css('span.bg-red-600.rounded-full')
    end

    find('a.relative.inline-flex').click

    expect(page).to have_css('span.badge', text: 'total 1')
    expect(page).to have_text(@product.name)
    expect(page).to have_text(@product.reference)
    expect(page).to have_text('300', count: 2)
    expect(page).to have_text('200')
    expect(page).to have_text('0')
    expect(page).to have_css('i.material-icons', text: 'publish')
  end

  it 'enables me to check DLC near alert' do
    visit stock_warehouses_overview_path

    # Add a product to the first warehouse
    find('i.material-icons', text: 'add_box', match: :first).click

    find('.lever').click
    fill_in 'transaction[batch_attributes][expiration_date]', with: Time.zone.today.strftime('%Y-%m-%d')
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '300'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    within "##{dom_id(@warehouse2)}" do
      click_on 'add_box'
    end

    find('.lever').click
    fill_in 'transaction[batch_attributes][expiration_date]', with: (Time.zone.today >> 3).strftime('%Y-%m-%d')
    find('#product_select_id').select(@product.name)
    fill_in 'transaction[quantity]', with: '250'
    fill_in 'transaction[note]', with: 'inbound transaction test'

    click_button 'Entrée en stock'

    expect(page).to have_text(@product.name, count: 2)

    within "##{dom_id(@warehouse)}" do
      expect(page).to have_text('300')
      expect(page).to have_css('span.bg-red-500', count: 1)
      expect(page).to have_css('i.material-icons', text: 'timelapse', count: 1)
      expect(page).to have_css('span.bg-red-600.rounded-full', text: '2')
    end

    within "##{dom_id(@warehouse2)}" do
      expect(page).to have_text('250')
      expect(page).to have_css('span.bg-gray-500', count: 1)
      expect(page).not_to have_css('span.bg-red-600.rounded-full')
    end

    find('a.relative.inline-flex').click
    find('#dlc_tab_link').click

    expect(page).to have_css('span.badge', text: 'total 1')
    expect(page).to have_text(@product.name)
    expect(page).to have_text(Time.zone.today, count: 2)
    expect(page).to have_text('Expiré')
    expect(page).to have_text('0')
    expect(page).to have_css('i.material-icons', text: 'error')
  end
end
