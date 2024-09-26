require 'rails_helper'

RSpec.describe 'QualityDefect Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_quality_defect
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create quality defect' do
    visit new_quality_defect_path

    fill_in 'quality_defect[name]', with: 'type_valeur'
    first('.select-dropdown.dropdown-trigger').click
    find('li', text: 'valeur').click
    all('.select-dropdown.dropdown-trigger').last.click
    find('li', text: 'Production').click
    fill_in 'quality_defect[color]', with: '#000000'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Critères de contrôle qualité a été crée avec succès')
    expect(page).to have_text('type_valeur')
    expect(page).to have_text('valeur')
  end

  it 'enables me not to create quality defect with an empty name' do
    visit new_quality_defect_path

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Name doit être rempli(e)')
  end

  it 'enables me to search quality defect' do
    visit quality_defects_path
    find('#search-form', visible: false).fill_in(with: @quality_defect.name).native.send_keys(:return)

    expect(page).to have_text(@quality_defect.name)
    expect(page).to_not have_text(@quality_defect.quality_defect_type)
  end

  it 'enables me not to find quality defect' do
    visit quality_defects_path
    find('#search-form', visible: false).fill_in(with: 'test').native.send_keys(:return)

    expect(page).to have_text('Aucun critères de contrôle qualité trouvé')
  end

  it 'enables me to update a quality defect' do
    visit edit_quality_defect_path(@quality_defect)

    fill_in 'quality_defect[name]', with: 'type_c/nc'
    first('.select-dropdown.dropdown-trigger').click
    find('li', text: 'Conformité / Non conformité').click
    all('.select-dropdown.dropdown-trigger').last.click
    find('li', text: 'Stock').click
    fill_in 'quality_defect[color]', with: '#FFFFFF'

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Le critères de contrôle qualité a été mis à jour avec success!')
    expect(page).to have_text('type_c/nc')
    expect(page).to have_text('Conformité / Non conformité')
  end

  it 'enables me to delete a quality defect' do
    visit quality_defects_path

    accept_alert do
      click_on 'delete', match: :first
    end

    expect(page).to have_text('Critères de contrôle qualité supprimée avec succés')
    expect(page).to_not have_text(@quality_defect.name)
  end
end
