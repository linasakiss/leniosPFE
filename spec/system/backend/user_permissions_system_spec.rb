require 'rails_helper'

RSpec.describe 'Users permisions', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.remove_role(:administrator)
      @user.save
    end

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Only display Stock mode' do
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:stock_admin)
      @user.save
    end
    visit root_path

    expect(page).to have_text('STOCK')

    expect(page).to have_no_text('Tableau de Production')
    expect(page).to have_no_text('PORTAILS')
    expect(page).to have_no_text('COMMANDES')
  end

  it 'Only display Production module' do
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:production)
      @user.save
    end
    visit root_path

    expect(page).to have_text('Tableau de Production')
    expect(page).to have_no_text('STOCK')
    expect(page).to have_no_text('PORTAILS')
    expect(page).to have_no_text('COMMANDES')
  end

  it 'Only display Supply module' do
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:supply)
      @user.save
    end
    visit root_path

    expect(page).to have_text('Approvisionnement')
    expect(page).to have_no_text('STOCK')
    expect(page).to have_no_text('Tableau de Production')
    expect(page).to have_no_text('PORTALS')
  end

  it 'Only display Order module' do
    Apartment::Tenant.switch(@current_company.subdomain) do
      @user.add_role(:orders)
      @user.save
    end
    visit root_path

    expect(page).to have_text('COMMANDES')
    expect(page).to have_no_text('STOCK')
    expect(page).to have_no_text('Tableau de Production')
    expect(page).to have_no_text('PORTALS')
  end
end
