require 'rails_helper'

RSpec.describe 'Portal System', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_customer
    seed_company_type_public
    seed_products
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create a portal' do
    visit '/portals'
    find('#new-portal').click

    click_button 'commit'
    expect(page).to have_text('Pas de client selectionné')

    find('#new-portal').click

    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    expect(page).to have_text(15)

    # #Adding products
    within '.partial_products' do
      find('#new-product').click
      select @product.name, from: 'portal_product[product_uuid]'
      click_on "Ajouter l'article au portail"
      expect(page).to have_text(@product.name)
      expect(page).to have_text(100)
      expect(page).to have_text(1000000)
    end

    ## Adding users
    within '.partial_users' do
      find('#new-user').click
      fill_in 'portal_user[email]', with: 'portaluser@gmail.com'
      click_on 'Ajouter comme utilisateur à ce portail'
      expect(page).to have_text('portaluser@gmail.com')
    end

    # #Connecting portal user
    click_link id: 'copy-clipboard'
    fill_in 'user[email]', with: 'portaluser@gmail.com'
    fill_in 'user[password]', with: PortalUser.first.password
    click_button 'commit'
    expect(page).to have_text(@product.name)

    ## Changing password
    find('#change-password').click
    fill_in 'user[password]', with: 'test1234'
    fill_in 'user[password_confirmation]', with: 'test1234'
    find('#submit-change-password').click

    # #Ordering a product
    within "#product_#{@product.id}" do
      find('.activator').click
      fill_in 'portal_order_item[quantity]', with: 100
      find('.add-to-cart').click
    end

    ## Confirming the product
    within '.cart-placeholder' do
      expect(page).to have_text(@product.name)
      expect(page).to have_text('100')
      click_button 'commit'
    end
    expect(page).to have_text('La commande a été envoyée avec succès')

    # #Confirming the order
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
    visit board_orders_path
    click_link 'Portail'
    expect(page).to have_text(@customer.name)
    click_on 'Confirmer'

    Capybara.app_host = "http://#{Company.last.subdomain}.lvh.me"
    visit board_purchase_orders_path

    within '.confirmed_purchase_orders' do
      expect(page).to have_text(@current_company.name)
    end
  end

  it 'enables me to see history portals' do
    visit '/portals'
    find('#new-portal').click
    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    click_on 'edit'
    fill_in 'portal[minimum_delivery_days]', with: 10
    click_button 'Modifier ce(tte) Portail'
    click_link 'history'
    expect(page).to have_text(10)
    @formatted_time = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    expect(page).to have_text(@formatted_time)
  end

  it 'enables me to view deleted portals' do
    customer = create(:customer)
    supplier = create(:supplier)

    @portal = Portal.create(customer_id: customer.id, supplier_id: supplier.id)
    visit '/portals'

    find('#new-portal').click
    select @customer.name, from: 'portal[supplier_customer_id]'
    fill_in 'portal[minimum_delivery_days]', with: 10
    check('portal_interactive', allow_label_click: true)
    check('portal_show_global_status', allow_label_click: true)
    check('portal_show_stock', allow_label_click: true)
    click_button 'commit'
    sleep 0.5
    visit '/portals'

    accept_alert do
      first('.record-delete', visible: true).click
    end

    find('#deleted-portals').click
    expect(page).to have_text(@customer.name)
    expect(page).to have_text('destroy')

    click_on 'history'

    expect(page).to have_text('Supprimé')
    expect(page).to have_text(@customer.name) # displayed only in breadcrumbs
    expect(page).to have_text(10)
    expect(@portal.show_global_status).to eq(true)
  end

  it 'Delete portal user' do
    visit '/portals'
    find('#new-portal').click

    click_button 'commit'
    expect(page).to have_text('Pas de client selectionné')

    find('#new-portal').click

    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    expect(page).to have_text(15)

    within '.partial_users' do
      find('#new-user').click
      fill_in 'portal_user[email]', with: 'portaluser@gmail.com'
      click_on 'Ajouter comme utilisateur à ce portail'
      accept_alert do
        find('#delete_user').click
      end
    end

    expect(page).to have_content("L'utilisateur a été retiré du portail")
    click_link 'delete_portal_user'

    click_link 'history'
    Capybara.page.current_window.resize_to(1400, 1990)
    expect(page).to have_text('portaluser@gmail.com')
    expect(page).to have_text(@user.email)
    expect(page).to have_text('Créée')
    expect(page).to have_text('Supprimé')
    Capybara.page.current_window.resize_to(600, 1120)
  end
end
