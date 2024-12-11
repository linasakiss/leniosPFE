require 'rails_helper'
RSpec.describe 'StockPickingsFromDeliveryNote', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_customer
    seed_warehouse
    seed_products
    seed_order(@customer)
    seed_delivery_note
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    @current_company.update(features: @current_company.features.merge('stock_picking_view_feature' => true))
  end

  it 'creates stock pickings for all Transactions seed ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_stock_picking_from_delivery_note
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_pickings[0].id}")
    expect(page).to have_text("Produit : #{@stock_pickings[0].product.name}")
    expect(page).to have_text("Document d'origine : DeliveryNote #{@delivery_note.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text("prélèvement de stock ###{@stock_pickings[1].id}")
    expect(page).to have_text("Produit : #{@stock_pickings[1].product.name}")
    expect(page).to have_text("Document d'origine : DeliveryNote #{@delivery_note.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text("prélèvement de stock ###{@stock_pickings[2].id}")
    expect(page).to have_text("Produit : #{@stock_pickings[2].product.name}")
    expect(page).to have_text("Document d'origine : DeliveryNote #{@delivery_note.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("DeliveryNote #{@delivery_note.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_pickings[0].quantity}")
      expect(page).to have_text('Non spécifié')
    end
  end

  it 'creates stock pickings for all Transactions' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    visit delivery_note_path(@delivery_note.id)
    click_link 'Créer un prélèvement de stock'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    [@transaction1, @transaction2, @transaction3].each_with_index do |transaction, index|
      expect(page).to have_text("prélèvement de stock ###{index + 1}")
      expect(page).to have_text("Produit : #{transaction.product.name}")
      expect(page).to have_text("Document d'origine : DeliveryNote #{@delivery_note.id}")
      expect(page).to have_text('Statut : Ouvert')
      expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    end
    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("DeliveryNote #{@delivery_note.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@transaction1.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@transaction1.quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@transaction1.quantity}")
      expect(page).to have_text('Non spécifié')
    end
    visit delivery_note_path(@delivery_note.id)
    click_link 'Créer un prélèvement de stock'
    expect(page).to have_text('Le stock picking existe déjà pour cette note de livraison.')
  end

  it 'creates stock pickings for one Transaction' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)

    visit delivery_note_path(@delivery_note.id)
    within '#transaction-panel' do
      all('.dropdown-trigger').first.click
      find('ul.dropdown-content li', text: 'Prélèvement des stocks', visible: true).click
    end
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    within '#transaction-panel' do
      all('.dropdown-trigger').first.click
      expect(page).to have_css('i.material-icons.text-green-500', text: 'check')
    end
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@transaction1.product.name}")
    expect(page).to have_text("Document d'origine : DeliveryNote #{@delivery_note.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("DeliveryNote #{@delivery_note.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@transaction1.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@transaction1.quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@transaction1.quantity}")
      expect(page).to have_text('Non spécifié')
    end
    visit delivery_note_path(@delivery_note.id)
    expect(page).to have_current_path(delivery_note_path(@delivery_note.id))
    within '#transaction-panel' do
      all('.dropdown-trigger')[1].click
      find('ul.dropdown-content li', text: 'Prélèvement des stocks', visible: true).click
    end
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    within '#transaction-panel' do
      all('.dropdown-trigger')[1].click
      expect(page).to have_css('i.material-icons.text-green-500', text: 'check')
    end
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
  end
end
