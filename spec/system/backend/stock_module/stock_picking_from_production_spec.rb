require 'rails_helper'

RSpec.describe 'StockPickingsFromProduction', type: :system, js: true do
  include SpecHelpers
  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      seed_downtime_issue
      seed_final_product
      seed_bom(product: @product)
      seed_customer
      seed_machine
      seed_order(@customer)
      seed_warehouse
      seed_warehouse_products
      @workorder = @order.workorders.create!(
        product: @product,
        quantity: 30,
        user_id: @user.id,
        machine_id: @machine.id,
        status: :pending
      )
      @user.add_role(:production_admin)
      @user.add_role(:production)
      @user.save
      @production = seed_production(user_id: @user.id, machine: @machine, product: @product, date: Time.zone.now - 7.days, quantity: 100, total_weight: 50, duration: 2.0, workorder_id: @workorder.id)
    end
    @current_company.update(features: @current_company.features.merge('stock_picking_view_feature' => true))
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'creates stock pickings from Production ' do
    visit productions_path
    Apartment::Tenant.switch!(@current_company.subdomain)
    click_on Production.last.batch_number
    click_link 'Créer un prélèvement de stock'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')

    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@production.product.name}")
    expect(page).to have_text("Document d'origine : Production #{@production.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@production.workorder.beautiful_name.squish)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@production.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@production.quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@production.quantity}")
      expect(page).to have_text('Non spécifié')
    end
    visit productions_path
    Apartment::Tenant.switch!(@current_company.subdomain)
    click_on Production.last.batch_number
    expect(page).to have_css('i.material-icons', text: 'check', count: 1)
  end

  it 'creates stock picking from production using seed ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_stock_picking_from_production
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@stock_picking_from_production.product.name}")
    expect(page).to have_text("Document d'origine : Production #{@stock_picking_from_production.origin_document_id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@stock_picking_from_production.origin_document.workorder.beautiful_name.squish)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking_from_production.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking_from_production.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking_from_production.quantity}")
      expect(page).to have_text('Non spécifié')
    end
  end

  it 'creates Transaction for a stock picking from production ' do
    seed_stock_picking_from_production
    sign_in @user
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
      expect(page).to have_text(@stock_picking_from_production.origin_document.workorder.beautiful_name.squish)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking_from_production.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking_from_production.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking_from_production.quantity}")
      expect(page).to have_text('Non spécifié')
    end
    select @warehouse.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 200
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité de la transaction ne peut pas dépasser la quantité restante du stock picking (#{@stock_picking_from_production.remaining_quantity})")
    select @warehouse.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 2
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
      expect(page).to have_text(@stock_picking_from_production.origin_document.workorder.beautiful_name.squish)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking_from_production.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking_from_production.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("2.0 / #{@stock_picking_from_production.quantity}")
      expect(page).to have_text('Non spécifié')
    end
    select @warehouse.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 8
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    within '#stockpickingOP' do
      click_link 'check'
    end
    within '#details-section' do
      expect(page).to have_text('Terminé')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@stock_picking_from_production.origin_document.workorder.beautiful_name.squish)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking_from_production.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking_from_production.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking_from_production.quantity}")
      expect(page).to have_text('Non spécifié')
    end
  end
end
