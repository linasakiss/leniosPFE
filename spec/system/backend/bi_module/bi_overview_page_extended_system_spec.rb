require 'rails_helper'

RSpec.describe 'BI overview page', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    @user = Array.new(3) { seed_production_user }
    seed_product
    seed_customer
    seed_order(@customer)

    @machine = Array.new(3) { seed_machine }
    Apartment::Tenant.switch(@current_company.subdomain) do
      @production1 =  seed_production(user: @user[0], machine: @machine[0], product_id: @product.id, quantity: 100, date: Time.zone.now - 7.days, duration: 1.0)
      @production1.save
      @production2 = seed_production(user: @user[1], machine: @machine[1], product_id: @product.id, quantity: 50, date: Time.zone.now, duration: 2.0)
      @production2.save
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  # Test Unstable due to async_render, we need to find a solution for asyn ajax to stay logged in when the page uses an async_rnder
  xit 'enables me to test bi overview page' do
    visit bi_path
    wait_for_ajax

    using_wait_time 5 do
      within '#production-per-user' do
        click_on 'settings', wait: 5
        expect(page).to have_text('Production par Équipe / Opérateur')
        expect(page).to have_text('50')
      end
      expect(page).to have_text('Production journalière')
      expect(page).to have_text('Production par Ligne / Machine')
      expect(page).to have_text("Production par famille d'articles")
      expect(page).to have_text("Taux de réalisation d'objectif mensuel")
    end
  end
end
