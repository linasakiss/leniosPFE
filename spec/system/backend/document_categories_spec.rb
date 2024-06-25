require 'rails_helper'

RSpec.describe 'Document Categories', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me not to create document category with an empty name' do
    visit new_document_category_path

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Nom doit être rempli(e)')
  end

  it 'enables me to create document category and upload document' do
    visit new_document_category_path

    fill_in 'document_category[name]', with: 'category_1'

    within '.actions' do
      click_button 'commit'
    end
    expect(page).to have_text('category_1')

    click_on 'category_1'
    click_on 'Ajouter un document'
    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('Titre doit être rempli(e)')
    expect(page).to have_text('File doit être rempli(e)')

    fill_in 'document[title]', with: 'document_1'
    find(:xpath, '//*[@name="document[file]"]', visible: false, match: :first).set(Rails.root.join('spec/fixtures/images/mehdi.jpg'))

    within '.actions' do
      click_button 'commit'
    end

    expect(page).to have_text('document_1')
    expect(page).to have_text('category_1')
  end
end
