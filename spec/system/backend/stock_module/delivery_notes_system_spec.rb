require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'Delivery Notes management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_customer
    seed_warehouse
    seed_products
    seed_order(@customer)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to generate a pdf' do
    visit delivery_notes_path
    click_link 'add_circle_outline'
    select @warehouse.name, from: 'delivery_note[warehouse_id]'
    find('#select2-delivery_note_order_id-container').click
    within '#order_select' do
      select @order.customized_number, from: 'delivery_note[order_id]', visible: false
    end
    fill_in 'delivery_note[note]', with: 'NOTICE LEANIOS'
    fill_in 'delivery_note[duedate]', with: (Time.zone.now + 2.days)
    within '#workorders' do
      select @product.name, from: 'delivery_note[transactions_attributes][replace_this][product_id]'
      fill_in 'delivery_note[transactions_attributes][replace_this][quantity]', with: 55
    end
    click_on 'Créer Un Bon de Livraison'

    expect(page).to have_text('Le bon de livraison a été créé avec succès')
    expect(page).to have_text(@warehouse.name)
    expect(page).to have_text('NOTICE LEANIOS')
    expect(page).to have_text(@product.name)
    expect(page).to have_text(55)
  end
end
