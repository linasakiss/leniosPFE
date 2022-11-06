require 'rails_helper'

RSpec.describe 'import products', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables to describe import products in xlsx format ' do
    visit overview_products_navigator_index_path

    # visit articles_overview_path

    click_link 'upload'

    attach_file('products_import[file]', 'spec/fixtures/files/test_import_products.xlsx')

    sleep(2)

    click_button 'commit'
    sleep(2)
    expect(page).to have_text('produits on été importés avec succès!')
    expect(page).to have_text('4BD0050AZ0047CR282')
    expect(page).to have_text('BIDON 500ML BLANC AZZURATOU 47G CARREE DIN28')
  end
end
