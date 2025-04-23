require 'rails_helper'

RSpec.describe 'Supplier management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_supplier
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a supplier' do
    visit '/suppliers'
    expect(page).to have_selector('#new-supplier', visible: true)
    find('#new-supplier').click

    fill_in 'supplier[name]', with: 'Bepack'
    fill_in 'supplier[contact_name]', with: 'ines belkhiria'
    fill_in 'supplier[telephone]', with: '20461876'
    fill_in 'supplier[email]', with: 'rspec@gmail.com'
    click_button 'commit'

    expect(page).to have_text('Fournisseur a été créé avec succès')
    expect(page).to have_text('rspec@gmail.com')
    expect(page).to have_text('20461876')
    expect(page).to have_text('Bepack')
    expect(page).to have_text('ines belkhiria')
  end

  it 'enables me to edit a supplier' do
    visit '/suppliers'

    click_link @supplier.name

    click_link 'edit'

    fill_in 'supplier[name]', with: 'new_supplier'
    fill_in 'supplier[contact_name]', with: 'Jon'
    fill_in 'supplier[telephone]', with: '21309867'
    fill_in 'supplier[email]', with: 'rspec2@gmail.com'

    click_button 'commit'

    expect(page).to have_text('Fournisseur a été modifié avec succès')
    expect(page).to have_text('new_supplier')
    expect(page).to have_text('Jon')
    expect(page).to have_text('21309867')
    expect(page).to have_text('spec2@gmail.com')
  end

  it 'enables me to delete a supplier' do
    visit supplier_path(@supplier)
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(@supplier.name)
  end

  it 'narrows results by a supplier search' do
    visit suppliers_path

    fill_in :search, with: @supplier.name

    page.execute_script("$('#search-form').submit()")

    expect(page).to have_text(@supplier.name)
  end
end
