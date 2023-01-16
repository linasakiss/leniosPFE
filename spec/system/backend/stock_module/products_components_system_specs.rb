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

    within "##{dom_id(@product)}" do
      click_on 'device_hub'
    end

    fill_in 'product', with: 'component-a-1'
    find('#proprtion-1-2').click

    click_on 'commit'

    expect(page).to have_text('component-a-1')
    wait_for_ajax
    sleep(0.5)
    expect(page).to have_text('0.5')

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component_1_id = Association.last.id
    end

    within "#component-#{@component_1_id}" do
      click_on 'add_circle'
    end

    fill_in 'product', with: 'component-b-1'
    find('#proprtion-1-4').click

    click_on 'commit'

    expect(page).to have_text('component-b-1')
    expect(page).to have_text('0.25')

    within "##{dom_id(@product)}" do
      click_on 'device_hub'
    end

    fill_in 'product', with: 'component-a-2'
    find('#proprtion-1-10').click

    click_on 'commit'

    expect(page).to have_text('component-a-2')
    expect(page).to have_text('0.1')

    within "#component-#{@component_1_id}" do
      click_on 'delete'
    end

    page.driver.browser.switch_to.alert.accept

    expect(page).to_not have_css("#component-#{@component_1_id}")
  end
end
