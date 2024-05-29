require 'rails_helper'

RSpec.describe 'Dashboard', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'displays error messages for invalid inputs' do
    visit new_bi_custom_bi_dashboard_path(@dashboard)
    click_button 'commit'

    expect(page).to have_content('Nom doit être rempli(e)')
  end

  it 'creates a dashboard with valid inputs' do
    visit new_bi_custom_bi_dashboard_path(@dashboard)
    fill_in 'dashboard_name', with: 'Dashboard 1'
    click_button 'commit'

    expect(page).to have_content('Tableau de bord ajoutée avec succès')

    expect(page).to have_content('Dashboard 1')
  end

  before(:each) do
    @dashboard = seed_dashboard
  end

  it 'edit the dashboards', js: true do
    visit bi_custom_bi_dashboards_path(@dashboard)
    click_link 'edit'
    fill_in 'dashboard_name', with: 'Dashboard 2'
    click_button 'commit'
    expect(page).to have_content('Tableau de bord est mis a jour avec succés')
    expect(page).to have_content('Dashboard 2')
  end

  it 'delete the dashboards', js: true do
    visit bi_custom_bi_dashboards_path(@dashboard)
    accept_alert do
      click_on 'delete'
    end
    expect(page).to have_content('Tableau de bord supprimé')
  end
end
