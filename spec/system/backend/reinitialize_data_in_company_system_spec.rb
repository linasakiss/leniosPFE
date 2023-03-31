require 'rails_helper'

RSpec.describe 'reinitialize_data_in_company', type: :system, js: true do
  include SpecHelpers

  before do
    set_up_education_acount_and_sign_in
    @products_orange = seed_product(name: 'jem_fruit', quantity: 50, is_final_product: true)
    @product_mango = seed_product(name: 'chep_mango', quantity: 20, is_semi_finished: true)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  xit 'enables reinitialize_data_in_company' do
    visit "/companies/#{@current_company.id}"

    click_link 'Réinitialiser Tous les Données'

    accept_alert
    sleep(2)

    expect(page).to have_text('La réinitialisation des données est effectuée avec succès')

    visit overview_products_navigator_index_path

    expect(page).to_not have_text('jem_fruit')
    expect(page).to_not have_text('chep_mango')
  end
end
