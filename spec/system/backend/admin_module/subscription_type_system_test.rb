require 'rails_helper'

RSpec.describe 'Subscription Types Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_adminuser
    sign_in @adminuser
    seed_subscription_type
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'displays all subscription types' do
    visit admin_subscription_types_path
    expect(page).to have_content(@subscription_type.name)
  end

  it 'creates a new subscription type' do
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

    expect(page).to have_text('name')
  end

  it 'updates an existing subscription type' do
    visit edit_admin_subscription_type_path(@subscription_type.id)
    fill_in 'subscription_type[name]', with: 'update_name'
    fill_in 'subscription_type[user_included]', with: 2
    fill_in 'subscription_type[base_price]', with: 2.0

    find('.header1').click

    find('.header2').click

    fill_in 'subscription_type[max_orders]', with: 10, visible: false
    fill_in 'subscription_type[max_productions]', with: 50
    fill_in 'subscription_type[max_warehouse_transactions]', with: 500
    fill_in 'subscription_type_max_portals', with: 30

    click_button "Modifier ce(tte) Type d'abonnement"
    expect(page).to have_text('update_name')
  end

  it 'enables me to delete subscription type', js: true do
    visit admin_subscription_type_path(@subscription_type)
    click_on 'delete'
    accept_alert
    expect(page).to_not have_text(@current_company.name)
  end
end
