require 'rails_helper'

RSpec.describe 'Warehouses management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_warehouse
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to search warehouses', js: true do
    visit stock_warehouses_overview_path
    # simulate enter using capybara
    find('#search-form', visible: false).fill_in(with: @warehouse.name.to_s).native.send_keys(:return)

    expect(page).to have_text(@warehouse.name.to_s)
    expect(page).to_not have_text(@warehouse2.name.to_s)
  end

  it 'enables me to create warehouses' do
    visit stock_warehouses_overview_path

    click_on 'ajouter un entrepôt'

    fill_in 'warehouse[name]', with: 'My test warehouse 1'
    fill_in 'warehouse[description]', with: 'My test warehouse description 1'

    find('.submit-transction-form').click

    expect(page).to have_text('My test warehouse 1')
    expect(page).to have_text('My test warehouse description 1')

    visit stock_warehouses_overview_path

    click_on 'ajouter un entrepôt'

    fill_in 'warehouse[name]', with: 'My test warehouse 2'
    fill_in 'warehouse[description]', with: 'My test warehouse description 2'

    find('.submit-transction-form').click

    expect(page).to have_text('My test warehouse 2')
    expect(page).to have_text('My test warehouse description 2')
  end

  it 'enables me to edit warehouses' do
    visit "/warehouses/#{@warehouse.id}"
    click_on 'edit'

    fill_in 'warehouse[name]', with: 'modified name'
    fill_in 'warehouse[description]', with: 'modified description'

    find('.submit-transction-form').click

    expect(page).to have_text('modified name')
    expect(page).to have_text('modified description')
  end

  it 'enables me to delete warehouses', js: true do
    visit "/warehouses/#{@warehouse.id}"

    click_on 'Supprimer cet Entrepot'
    page.driver.browser.switch_to.alert.accept

    expect(page).to_not have_text(@warehouse.name)
    expect(page).to_not have_text(@warehouse.description)
    expect(page).to have_text('Entrepot détruit avec succès')
  end
end
