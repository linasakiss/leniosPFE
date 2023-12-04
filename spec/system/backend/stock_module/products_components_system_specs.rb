require 'rails_helper'

RSpec.describe 'Products components management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create components for a product and its component then delete it' do
    visit products_navigator_path(@product)

    find('#product-structure-trigger').click

    find('a.modal-trigger.btn-flat').click

    fill_in 'product', with: 'component-a-1'
    fill_in 'association[proportion]', with: '0.5'

    within '.actions' do
      click_button 'commit'
    end
    expect(page).to have_text('component-a-1')
    wait_for_ajax
    sleep(0.5)
    expect(page).to have_text('0.5')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_1_id = Association.last.id
    end

    within "#component-#{@component_1_id}" do
      click_on 'delete'
    end

    page.driver.browser.switch_to.alert.accept

    expect(page).to_not have_css("#component-#{@component_1_id}")
  end

  it 'enables me to see history products' do
    visit products_navigator_path(@product)

    find('#product-structure-trigger').click

    find('a.modal-trigger.btn-flat').click

    fill_in 'product', with: 'component-a-1'
    fill_in 'association[proportion]', with: '0.5'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('component-a-1')
    wait_for_ajax
    sleep(0.5)
    expect(page).to have_text('0.5')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_1_id = Association.last.id
    end

    within "#component-#{@component_1_id}" do
      click_on 'edit'
    end
    fill_in 'association[proportion]', with: '10'

    within '.actions' do
      click_button 'commit'
    end

    find("#history_component-#{@product.id}").click
    find("#history_button_#{@component_1_id}").click

    expect(page).to have_text('10')
    expect(page).to have_text('0.5')
    expect(page).to have_text(@user.email)
    @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    expect(page).to have_text(@formatted_time)
  end
end
