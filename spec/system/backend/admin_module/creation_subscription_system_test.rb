require 'rails_helper'

RSpec.describe 'subscriptions', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_adminuser
    sign_in @adminuser
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create new subcription' do
    visit admin_subscription_types_path

    click_on 'add_circle_outline'
    fill_in 'subscription_type[name]', with: 'name'
    fill_in 'subscription_type[user_included]', with: 2
    fill_in 'subscription_type[base_price]', with: 2.0

    find('.header1').click

    find('.header2').click

    fill_in 'subscription_type[max_orders]', with: 10, visible: false
    fill_in 'subscription_type[max_productions]', with: 50
    fill_in 'subscription_type[max_warehouse_transactions]', with: 500
    fill_in 'subscription_type_max_portals', with: 30

    click_button 'commit'

    Apartment::Tenant.switch(@current_company.subdomain) do
      @subscription_type_created = SubscriptionType.all.first
      @subscription_type_created.portal = true
      @subscription_type_created.stock = true
      @subscription_type_created.ordering = true
      @subscription_type_created.manufacturing = true
      @subscription_type_created.supply = true
      @subscription_type_created.bi = true

      @subscription_type_created.save
    end

    # sleep(5)
    visit admin_subscription_types_path
    expect(page).to have_text('Nom')
    expect(page).to have_text('Commandes')
    expect(page).to have_text('Productions')
    expect(page).to have_text('Stock')
    expect(page).to have_text('Fournisseur')
    expect(page).to have_text('Portail')
    expect(page).to have_text('B.I')

    sleep(2)

    visit admin_subscription_types_path

    click_on @subscription_type_created.name
    sleep(5)

    within '.panel4' do
      expect(page).to have_text('10')
      expect(page).to have_text('50')
      expect(page).to have_text('500')
      expect(page).to have_text('30')
    end
  end
end
