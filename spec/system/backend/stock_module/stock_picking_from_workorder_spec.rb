require 'rails_helper'

RSpec.describe 'StockPickingsFromWorkorder', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    @current_company.update(manufacturing_operator_view_feature: true)
    Apartment::Tenant.switch(@current_company.subdomain) do
      seed_downtime_issue
      seed_final_product
      seed_bom(product: @product)
      seed_customer
      seed_machine
      seed_area(machine_ids: [@machine.id])
      seed_downtime_category(area_ids: [@area.id])
      seed_order(@customer)

      @user.add_role(:production_admin)
      @user.add_role(:production)
      @user.save

      @workorder = @order.workorders.create!(
        product: @product,
        quantity: 30,
        user_id: @user.id,
        machine_id: @machine.id,
        status: :pending
      )

      @component1 = create(:raw_material)
      @component2 = create(:raw_material)
      @component3 = create(:raw_material)

      @bom = @workorder.product.boms.first || create(:bom, product: @workorder.product)

      @association1 = seed_association(
        component_id: @component1.id,
        final_product_id: @product.id,
        bom_id: @bom.id,
        proportion: 0.3,
        unit: 'kg',
        global_waste_consumable: true,
        non_conformity_consumable: true,
        wastable: false,
        variable_consumption: true
      )
      @association2 = seed_association(
        component_id: @component2.id,
        final_product_id: @product.id,
        bom_id: @bom.id,
        proportion: 0.3,
        unit: 'kg',
        global_waste_consumable: true,
        non_conformity_consumable: true,
        wastable: false,
        variable_consumption: false
      )
      @association3 = seed_association(
        component_id: @component3.id,
        final_product_id: @product.id,
        bom_id: @bom.id,
        proportion: 0.1,
        unit: 'kg',
        global_waste_consumable: false,
        non_conformity_consumable: false,
        wastable: true,
        variable_consumption: false
      )
      @bom.associations << [@association1, @association2, @association3]
      @bom.save!
    end

    @current_company.update(features: @current_company.features.merge('stock_picking_view_feature' => true))
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'creates stock pickings from workorder' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_stock_picking_from_workorder
    visit stock_stock_pickings_path

    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    @stock_pickings.each_with_index do |stock_picking, _index|
      expect(page).to have_text("prélèvement de stock ###{stock_picking.id}")
      expect(page).to have_text("Produit : #{stock_picking.product.name}")
      expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
      expect(page).to have_text('Statut : Ouvert')
      expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    end
    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_pickings[0].quantity}")
      expect(page).to have_text(@stock_pickings[0].destination_location.to_s)
    end
  end

  it 'creates stock pickings from workorder for all components ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_operator_scanner_manufacturing_workorder_path(@workorder)
    click_link 'precision_manufacturing'
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@component1.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text('prélèvement de stock ##2')
    expect(page).to have_text("Produit : #{@component2.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    expect(page).to have_text('prélèvement de stock ##3')
    expect(page).to have_text("Produit : #{@component3.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@component1.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text((@workorder.quantity * @association1.proportion).to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@workorder.quantity * @association1.proportion}")
      expect(page).to have_text(@workorder.machine.name.to_s)
    end

    visit production_operator_scanner_manufacturing_workorder_path(@workorder)
    click_link 'precision_manufacturing'
    expect(page).to have_text('Le prélèvement des stocks existe déjà pour cette commande')
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('3')
  end

  it 'creates stock picking from workorder for one component ' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_operator_scanner_manufacturing_workorder_path(@workorder)
    expect(page).to have_link('Prélèvement de stock', count: 3)
    first(:link, 'Prélèvement de stock').click
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_css('i.material-icons', text: 'check', count: 1)
    expect(page).to have_link('Prélèvement de stock', count: 2)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('1')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@component1.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')

    all('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS').first.click
    within '#info-panel' do
      expect(page).to have_text('Ouvert')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@component1.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text((@workorder.quantity * @association1.proportion).to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@workorder.quantity * @association1.proportion}")
      expect(page).to have_text(@workorder.machine.name.to_s)
    end
    visit production_operator_scanner_manufacturing_workorder_path(@workorder)
    expect(page).to have_link('Prélèvement de stock', count: 2)
    first(:link, 'Prélèvement de stock').click
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_css('i.material-icons', text: 'check', count: 2)
    expect(page).to have_link('Prélèvement de stock', count: 1)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('2')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')

    expect(page).to have_text('prélèvement de stock ##1')
    expect(page).to have_text("Produit : #{@component1.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    expect(page).to have_text('prélèvement de stock ##2')
    expect(page).to have_text("Produit : #{@component2.name}")
    expect(page).to have_text("Document d'origine : Workorder #{@workorder.id}")
    expect(page).to have_text('Statut : Ouvert')
    expect(page).to have_css('a.btn.btn-primary.blue.accent-3.mt-3', text: 'COMPLÉTER LE PROCESSUS')
    visit production_operator_scanner_manufacturing_workorder_path(@workorder)
    expect(page).to have_link('Prélèvement de stock', count: 1)
    first(:link, 'Prélèvement de stock').click
    expect(page).to have_text('Le prélèvement de stock a été créé avec succès')
    expect(page).to have_css('i.material-icons', text: 'check', count: 3)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks partiels')
    expect(page).to have_text('0')
  end
  it 'creates Transaction for a stock picking from Workorder component  ' do
    seed_stock_picking_from_workorder
    Apartment::Tenant.switch(@current_company.subdomain) do
      @batch0 = create(:batch, product: @stock_pickings[0].product, quantity: 30)
      @batch1 = create(:batch, product: @stock_pickings[0].product, quantity: 5)
      @batch2 = create(:batch, product: @stock_pickings[0].product, quantity: 10)
      @batch1.save!
      @batch2.save!
    end

    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit stock_stock_pickings_path
    expect(page).to have_text('Total des prélèvements de stocks')
    expect(page).to have_text('3')
    expect(page).to have_text('prélèvements de stocks ouverts')
    expect(page).to have_text('3')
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
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("0.0 / #{@stock_pickings[0].quantity}")
      expect(page).to have_text(@stock_pickings[0].destination_location.to_s)
    end
    select @batch0.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 20
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité restante (#{@stock_pickings[0].remaining_quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 9
    click_button 'Sauvegarder'
    expect(page).to have_text("La quantité ne peut pas dépasser la quantité du lot (#{@batch1.quantity})")
    select @batch1.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 3
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    visit stock_operator_view_path
    within '#stockpickingOP' do
      all('a', text: 'precision_manufacturing')[2].click
    end
    within '#details-section' do
      expect(page).to have_text('Partiel')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("3.0 / #{@stock_pickings[0].quantity}")
      expect(page).to have_text(@stock_pickings[0].destination_location.to_s)
    end
    select @batch2.name.squish, from: 'batches-select2'
    select @stock_pickings[0].origin_location.name, from: 'warehouse-select8'
    fill_in 'stockquantity', with: 6
    click_button 'Sauvegarder'
    expect(page).to have_text('La transaction a été créée avec succès')
    within '#stockpickingOP' do
      click_link 'check'
    end
    within '#details-section' do
      expect(page).to have_text('Terminé')
      expect(page).to have_text('Détails de la prélèvement de stock')
      expect(page).to have_text("Document d'origine:")
      expect(page).to have_text(@workorder.reference.to_s)
      expect(page).to have_text('Produit :')
      expect(page).to have_text(@stock_pickings[0].product.name.to_s)
      expect(page).to have_text('Quantité restante:')
      expect(page).to have_text(@stock_pickings[0].remaining_quantity.to_s)
      expect(page).to have_text('Quantité:')
      expect(page).to have_text("#{@stock_pickings[0].quantity} / #{@stock_pickings[0].quantity}")
      expect(page).to have_text(@stock_pickings[0].destination_location.to_s)
    end
  end
end
