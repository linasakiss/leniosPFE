require 'rails_helper'

RSpec.describe 'Subscription Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_adminuser
    sign_in @adminuser
    seed_subscription_type
    seed_subscription
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'creates and update subscription' do
    visit admin_subscriptions_path
    click_on 'add_circle_outline'
    find('#company-select').select @current_company.name
    find('#subscription_types-select').select @subscription_type.name
    fill_in 'subscription_start_date', with: Time.zone.now
    fill_in 'subscription_end_date', with: Time.zone.today
    fill_in 'subscription_total_price', with: '200'
    find('#states-select').select 'paid'
    click_button 'commit'
    expect(page).to have_text(@current_company.name)
    visit edit_admin_subscription_path(Subscription.last)
    find('#company-select').select @current_company.name
    find('#subscription_types-select').select @subscription_type.name
    fill_in 'subscription_start_date', with: Time.zone.now
    fill_in 'subscription_end_date', with: Time.zone.today
    fill_in 'subscription_total_price', with: '300'
    find('#states-select').select 'paid'
    click_button 'Modifier ce(tte) Abonnement'
    expect(page).to have_text('300')
  end

  it 'enables me to delete subscription', js: true do
    visit admin_subscription_path(@subscription)
    click_on 'delete'
    accept_alert
    expect(page).to_not have_text(@current_company.name)
  end

  it 'displays all subscription ' do
    visit admin_subscriptions_path
    expect(page).to have_content(@subscriptions)
  end
end
