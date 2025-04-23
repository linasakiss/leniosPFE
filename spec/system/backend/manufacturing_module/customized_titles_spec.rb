require 'rails_helper'
RSpec.describe 'customized titles', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    @company = seed_company
    seed_product
    @workorder = seed_workorder(product: @product)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'customized titles' do
    visit company_path(@company)
    fill_in 'company[global_waste]', with: 'Quantity'
    fill_in 'company[defective_quantity]', with: 'Quantity 2'
    fill_in 'company[defective_weight_kg]', with: 'Quantity 3'

    find('#btn_validate').click
    expect(page).to have_content('Configuration mise à jour avec succès')

    visit production_board_path(@workorder)
    Apartment::Tenant.switch!(@current_company.subdomain)
    sleep(1)
    click_on 'airplay'

    click_on 'play_arrow'
    find('#add_production').click

    expect(page).to have_content('Quantity')
    expect(page).to have_content('Quantity 2')
    expect(page).to have_content('Quantity 3')
  end
end
