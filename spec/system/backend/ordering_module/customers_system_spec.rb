require 'rails_helper'

RSpec.describe 'Customers management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_customer
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a customer' do
    visit '/customers'
    click_link 'add_circle_outline'

    fill_in 'customer[name]', with: 'Bepack'
    fill_in 'customer[contact_name]', with: 'ines belkhiria'
    fill_in 'customer[telephone]', with: '20461876'
    fill_in 'customer[email]', with: 'rspec@gmail.com'
    fill_in 'customer[note]', with: 'note test'
    click_button 'commit'

    expect(page).to have_text('Client a été cré avec succès')
    expect(page).to have_text('rspec@gmail.com')
    expect(page).to have_text('20461876')
    expect(page).to have_text('Bepack')
    expect(page).to have_text('ines belkhiria')
    expect(page).to have_text('note test')
  end

  it 'enables me to edit a customer' do
    visit '/customers'

    click_link @customer.name

    click_link 'edit'

    fill_in 'customer[name]', with: 'new_customer'
    fill_in 'customer[contact_name]', with: 'Jon'
    fill_in 'customer[telephone]', with: '21309867'
    fill_in 'customer[email]', with: 'rspec2@gmail.com'

    click_button 'commit'

    expect(page).to have_text('Client a été modifié avec succès')
    expect(page).to have_text('new_customer')
    expect(page).to have_text('Jon')
    expect(page).to have_text('21309867')
    expect(page).to have_text('spec2@gmail.com')
  end

  it 'enables me to delete a customer' do
    visit customer_path(@customer)
    click_on 'delete'
    accept_alert

    expect(page).to_not have_text(@customer.name)
  end

  it 'narrows results by a customer search' do
    visit customers_path

    fill_in :search, with: @customer.name

    page.execute_script("$('#search-form').submit()")

    expect(page).to have_text(@customer.name)
  end
end
