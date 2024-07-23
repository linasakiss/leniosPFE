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
    click_link 'add_circle_outline'

    click_button 'commit'
    expect(page).to have_text('Pas de client selectionné')

    click_link 'add_circle_outline'

    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    expect(page).to have_text(15)

    # #Adding products
    within '.partial_products' do
      click_link 'add_circle_outline'
      select @product.name, from: 'portal_product[product_uuid]'
      click_on "Ajouter l'article au portail"
      expect(page).to have_text(@product.name)
      expect(page).to have_text(100)
      expect(page).to have_text(1000000)
    end

    ## Adding users
    within '.partial_users' do
      click_link 'add_circle_outline'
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

  it 'Delete portal product' do
    visit '/portals'
    click_link 'add_circle_outline'

    click_button 'commit'
    expect(page).to have_text('Pas de client selectionné')

    click_link 'add_circle_outline'

    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    expect(page).to have_text(15)

    # #Delete products
    within '.partial_products' do
      click_link 'add_circle_outline'
      select @product.name, from: 'portal_product[product_uuid]'
      click_on "Ajouter l'article au portail"
      accept_alert do
        find('#product_delete').click
      end
    end
    expect(page).to have_content("L'article a été retiré du portail")
    click_link 'protal_products_delete'

    click_link 'history'

    expect(page).to have_text(@product.name)
    expect(page).to have_text(100)
    expect(page).to have_text(1000000)
  end

  it 'Delete portal user' do
    visit '/portals'
    click_link 'add_circle_outline'

    click_button 'commit'
    expect(page).to have_text('Pas de client selectionné')

    click_link 'add_circle_outline'

    select @customer.name, from: 'portal[supplier_customer_id]'
    click_button 'commit'
    expect(page).to have_text(@customer.name)
    expect(page).to have_text(15)

    within '.partial_users' do
      click_link 'add_circle_outline'
      fill_in 'portal_user[email]', with: 'portaluser@gmail.com'
      click_on 'Ajouter comme utilisateur à ce portail'
      accept_alert do
        find('#delete_user').click
      end
    end

    expect(page).to have_content("L'utilisateur a été retiré du portail")
    click_link 'delete_portal_user'

    click_link 'history'
    expect(page).to have_text('portaluser@gmail.com')
    expect(page).to have_text(@user.email)
    expect(page).to have_text('Créée')
    expect(page).to have_text('Supprimé')
  end
end
