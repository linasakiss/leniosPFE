require 'rails_helper'

RSpec.describe 'Panel form', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    seed_dashboard
  end

  it 'displays error messages for invalid inputs' do
    visit new_bi_custom_bi_dashboard_panel_path(@dashboard)
    click_button 'commit'

    expect(page).to have_content('Title doit être rempli(e)')
    expect(page).to have_content('Css class doit être rempli(e)')
    expect(page).to have_content('Path doit être rempli(e)')
  end

  it 'creates a panel with valid inputs' do
    visit new_bi_custom_bi_dashboard_panel_path(@dashboard)
    fill_in 'panel_title', with: 'Panel 1'
    select 'Longueur du panneau: 3', from: 'panel[css_class]'
    select 'Commande par utilisateur (Histogramme)', from: 'panel[path]'

    click_button 'commit'

    expect(page).to have_content('Panel ajoutée avec succès')

    expect(page).to have_content('Panel 1')
  end

  let(:panel) { seed_panel }

  it 'edit the panel', js: true do
    visit edit_bi_custom_bi_dashboard_panel_path(panel.dashboard, panel)
    fill_in 'panel_title', with: 'Panel 2'
    select 'Longueur du panneau: 3', from: 'panel[css_class]'
    select 'Production journaliére', from: 'panel[path]'
    click_button 'commit'

    expect(page).to have_content('Panel mis a jour avec succès')

    expect(page).to have_content('Panel 2')
  end
end
