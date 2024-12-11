require 'rails_helper'
RSpec.describe 'StockPickings', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @customers = []
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @machine = seed_machine
    @warehouse = seed_warehouse
    @product = seed_product
    @current_company.update(features: @current_company.features.merge('stock_picking_view_feature' => true))
  end

  it 'creates stock picking for user from warehouse seed ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @stock_picking = seed_stock_picking_for_user_from_warehouse
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_picking.id}")
    expect(page).to have_text("Produit : #{@stock_picking.product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
  end

  it 'creates stock picking for user from machine seed ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @stock_picking = seed_stock_picking_for_user_from_machine
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_picking.id}")
    expect(page).to have_text("Produit : #{@stock_picking.product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
  end

  it 'creates stock picking for user from warehouse ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit stock_stock_pickings_path

    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
    click_link 'add_circle'
    expect(page).to have_current_path(new_stock_stock_picking_path)
    select @product.name, from: 'stock_picking_product_id'
    fill_in 'stockquantity', with: 1200
    select 'Warehouse', from: 'origin-choice-select'
    select @warehouse.name, from: 'origin_warehouse_select'
    select 'Machine', from: 'destination-choice-select'
    select @machine.name, from: 'destination_machine_select'
    click_button 'Enregistrer'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text('1200')
      expect(page).to have_text('Quantité:')
      expect(page).to have_text('0.0 / 1200')
      expect(page).to have_text(@machine.name.to_s)
    end
  end

  it 'creates stock picking for user from machine ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit stock_stock_pickings_path

    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
    click_link 'add_circle'
    expect(page).to have_current_path(new_stock_stock_picking_path)
    select @product.name, from: 'stock_picking_product_id'
    fill_in 'stockquantity', with: 2000
    select 'Machine', from: 'origin-choice-select'
    select @machine.name, from: 'origin_machine_select'
    select 'Warehouse', from: 'destination-choice-select'
    select @warehouse.name, from: 'destination_warehouse_select'
    click_button 'Enregistrer'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text('2000')
      expect(page).to have_text('Quantité:')
      expect(page).to have_text('0.0 / 2000')
      expect(page).to have_text(@warehouse.name.to_s)
    end
  end

  it 'creates Transaction for a stock picking for user from warehouse ' do
    @stock_picking = seed_stock_picking_for_user_from_warehouse
    Apartment::Tenant.switch(@current_company.subdomain) do
      @batch0 = create(:batch, product: @stock_picking.product, quantity: 300)
      @batch1 = create(:batch, product: @stock_picking.product, quantity: 50)
      @batch2 = create(:batch, product: @stock_picking.product, quantity: 100)
      @batch1.save!
      @batch2.save!
    end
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
      find_link('precision_manufacturing', match: :first).click
    end
    within '#details-section' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
    select @batch0.name.squish, from: 'batches-select2'
    select @stock_picking.origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 200
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité restante (#{@stock_picking.remaining_quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_picking.origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 100
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité du lot (#{@batch1.quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_picking.origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 30
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    visit stock_operator_view_path
    within '#stockpickingOP' do
      find_link('precision_manufacturing', match: :first).click
    end
    within '#details-section' do
      expect(page).to have_text('Partiel')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
    select @batch2.name.squish, from: 'batches-select2'
    select @stock_picking.origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 70
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    within '#stockpickingOP' do
      click_link 'check'
    end
    within '#details-section' do
      expect(page).to have_text('Terminé')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("#{@stock_picking.quantity} / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name)
    end
  end

  it 'creates Transaction for a stock picking for user from machine ' do
    @stock_picking = seed_stock_picking_for_user_from_machine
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
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
    select @warehouse.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 200
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité de la transaction ne peut pas dépasser la quantité restante du stock picking (#{@stock_picking.remaining_quantity})")
    select @warehouse.name, from: 'warehouse-select8'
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
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("20.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
    select @warehouse.name, from: 'warehouse-select8'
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
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("#{@stock_picking.quantity} / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
  end

  it 'update stock picking for user from warehouse' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @stock_picking = seed_stock_picking_for_user_from_warehouse
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_picking.id}")
    expect(page).to have_text("Produit : #{@stock_picking.product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
    end
    within '#SPform' do
      expect(page).to have_text('Terminer le processus')
      fill_in 'stockquantity', with: 200
      click_button 'Sauvegarder'
    end
    expect(page).to have_text('Prélèvement de stock mis à jour avec succès')
  end

  it 'close stock picking for user from warehouse' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @stock_picking = seed_stock_picking_for_user_from_warehouse
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_picking.id}")
    expect(page).to have_text("Produit : #{@stock_picking.product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
      click_link 'check'
      accept_alert
    end
    expect(page).to have_text('Le prélèvement de stock a été clôturée avec succès')
  end

  it 'delete stock picking for user from warehouse' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    @stock_picking = seed_stock_picking_for_user_from_warehouse
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text("prélèvement de stock ###{@stock_picking.id}")
    expect(page).to have_text("Produit : #{@stock_picking.product.name}")
    expect(page).to have_text("Document d'origine : User #{@user.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    find('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS', match: :first).click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@user.full_name.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_picking.product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_picking.remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_picking.quantity}")
      expect(page).to have_text(@stock_picking.destination_location.name.to_s)
      find('a.btn.btn-danger.text-white.red.accent-2', text: 'SUPPRIMER', match: :first).click
      accept_alert
    end
    expect(page).to have_text('Le prélèvement de stock a été supprimé avec succès')
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('0')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
  end
end
