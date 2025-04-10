require 'rails_helper'

RSpec.describe 'StockPickingsFromOrder', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_order_user
    @customers = []
    @products = []
    @orders = []
    @stock_pickings = []
    sign_in @user
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    Apartment::Tenant.switch!(@current_company.subdomain)
    2.times { @products << seed_product }
    2.times { @customers << seed_customer }

    2.times { @orders << seed_order(@customers[0]) }
    @orders.each do |order|
      order.update!(step: 2)
    end

    @current_company.update(features: @current_company.features.merge('stock_picking_view_feature' => true))
  end

  it 'creates stock pickings for all demand line items ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    order = @orders.first
    note = Faker::Company.catch_phrase

    visit order_path(order)
    expect(page).to have_text(@customers[0].name)
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(order.note)

    click_on 'edit'
    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    fill_in 'order[note]', with: note

    all("select[name*='product_id']")[0].select @products[0].name
    all("input[name*='quantity']")[0].fill_in(with: 3411)
    click_link 'add'
    all("select[name*='product_id']")[1].select @products[1].name
    all("input[name*='quantity']")[1].fill_in(with: 1000)
    click_on 'commit'
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit order_path(order)
    end
    click_link 'precision_manufacturing'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')

    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@products[0].name}")
    expect(page).to have_text("Document d'origine : Order #{order.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text('prélèvement de stock ##2')
    expect(page).to have_text("Produit : #{@products[1].name}")
    expect(page).to have_text("Document d'origine : Order #{order.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{order.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@products[0].name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text('3411.0')
      expect(page).to have_text('Quantité:')
      expect(page).to have_text('0.0 / 3411.0')
      expect(page).to have_text('Non spécifié')
    end
  end

  it 'recreate the same stock pickings for all demand line items ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    order = @orders.first
    note = Faker::Company.catch_phrase

    visit order_path(order)

    expect(page).to have_text(@customers[0].name)
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(order.note)

    click_on 'edit'
    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    fill_in 'order[note]', with: note

    all("select[name*='product_id']")[0].select @products[0].name
    all("input[name*='quantity']")[0].fill_in(with: 3411)
    click_link 'add'
    all("select[name*='product_id']")[1].select @products[1].name
    all("input[name*='quantity']")[1].fill_in(with: 1000)
    click_on 'commit'

    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit order_path(order)
    end
    click_link 'precision_manufacturing'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    visit order_path(order)
    click_link 'precision_manufacturing'
    expect(page).to have_text('Le prélèvement de stock existe déjà pour cette commande')
  end

  it 'creates stock pickings for one demand line item ' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    order = @orders.first
    note = Faker::Company.catch_phrase

    visit order_path(order)
    expect(page).to have_text(@customers[0].name)
    expect(page).to have_text(order.beautiful_number)
    expect(page).to have_text(order.note)

    click_on 'edit'
    select @customers[1].name, from: 'order[customer_id]'
    select @order_user.full_name, from: 'order[ordered_by_id]'
    fill_in 'order[duedate]', with: (Time.zone.now + 2.days)
    fill_in 'order[note]', with: note

    all("select[name*='product_id']")[0].select @products[0].name
    all("input[name*='quantity']")[0].fill_in(with: 3411)
    click_link 'add'
    all("select[name*='product_id']")[1].select @products[1].name
    all("input[name*='quantity']")[1].fill_in(with: 1000)
    click_on 'commit'

    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit order_path(order)
    end
    first(:link, 'Prélèvement de stock').click
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_link('Prélèvement de stock')
    expect(page).to have_css('i.material-icons', text: 'check')
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@products[0].name}")
    expect(page).to have_text("Document d'origine : Order #{order.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{order.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@products[0].name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text('3411.0')
      expect(page).to have_text('Quantité:')
      expect(page).to have_text('0.0 / 3411.0')
      expect(page).to have_text('Non spécifié')
    end
    unless page.has_selector?('nav .user-profile', visible: true)
      sign_in @user
    end
    Apartment::Tenant.switch(@current_company.subdomain) do
      visit order_path(order)
    end
    first(:link, 'Prélèvement de stock').click
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_css('i.material-icons', text: 'check', count: 2)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', count: 2)
    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').last.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{order.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@products[1].name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text('1000.0')
      expect(page).to have_text('Quantité:')
      expect(page).to have_text('0.0 / 1000.0')
      expect(page).to have_text('Non spécifié')
    end
  end

  it 'creates a stock picking from order seeds ' do
    2.times { @stock_pickings << seed_stock_picking_from_order }
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_pickings[0].id}")
    expect(page).to have_text("Produit : #{@stock_pickings[0].product.name}")
    expect(page).to have_text("Document d'origine : Order #{@orders.first.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text("prélèvement de stock ###{@stock_pickings[1].id}")
    expect(page).to have_text("Produit : #{@stock_pickings[1].product.name}")
    expect(page).to have_text("Document d'origine : Order #{@orders.first.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
  end

  it 'creates Transaction for a stock picking from order ' do
    @stock_pickings << seed_stock_picking_from_order
    Apartment::Tenant.switch(@current_company.subdomain) do
      @batch0 = create(:batch, product: @stock_pickings[0].product, quantity: 300)
      @batch1 = create(:batch, product: @stock_pickings[0].product, quantity: 80)
      @batch2 = create(:batch, product: @stock_pickings[0].product, quantity: 1000)
      @batch0.save!
      @batch1.save!
      @batch2.save!
    end

    Apartment::Tenant.switch!(@current_company.subdomain)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
    visit stock_operator_view_path

    within '#stockpickingOP' do
      click_link 'precision_manufacturing'
    end
    within '#details-section' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{@orders.first.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_pickings[0].quantity}")
      expect(page).to have_text('Non spécifié')
    end
    select @batch0.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 200
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité restante (#{@stock_pickings[0].remaining_quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 100
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité du lot (#{@batch1.quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 20
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    visit stock_operator_view_path
    within '#stockpickingOP' do
      click_link 'precision_manufacturing'
    end
    within '#details-section' do
      expect(page).to have_text('Partiel')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{@orders.first.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("#{@stock_pickings[0].quantity - @stock_pickings[0].remaining_quantity} / #{@stock_pickings[0].quantity}")
      expect(page).to have_text('Non spécifié')
    end
    select @batch2.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 80
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    within '#stockpickingOP' do
      click_link 'check'
    end
    within '#details-section' do
      expect(page).to have_text('Terminé')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text("Order #{@orders.first.id}")
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("#{@stock_pickings[0].quantity - @stock_pickings[0].remaining_quantity} / #{@stock_pickings[0].quantity}")
      expect(page).to have_text('Non spécifié')
    end
  end
end
