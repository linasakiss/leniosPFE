require 'rails_helper'

RSpec.describe 'test for apps', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_app
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create apps' do
    visit apps_path
    click_on 'add_circle_outline'
    fill_in 'app[name]', with: 'name'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Application crée avec succès')
  end

  it 'enables me to edit apps' do
    visit apps_path
    click_on 'remove_red_eye'
    click_link 'edit'
    fill_in 'app[name]', with: 'name'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Application modifiée avec succès')
  end
  it 'enables me to delete apps' do
    visit apps_path
    click_on 'remove_red_eye'

    accept_alert do
      click_link 'delete'
    end

    expect(page).to have_text('Application Supprimer avec succès')
  end
end
