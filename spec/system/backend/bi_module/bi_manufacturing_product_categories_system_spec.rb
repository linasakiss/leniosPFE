require 'rails_helper'

RSpec.describe 'BI Products Category', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    seed_machine

    @products = Array.new(3) { seed_final_product }

    @categories = Array.new(3) { seed_product_category }

    Apartment::Tenant.switch(@current_company.subdomain) do
      @categories.each_with_index do |category, index|
        @products[index].product_category_id = category.id
        Product.all.find_by(id: index + 1).product_categories << category
      end
    end

    @productions = Array.new(22)

    (0...@productions.length).each do |index|
      if index < 12
        product_index = index < 3 ? index : index.modulo(3)
        @productions[index] = seed_production(user_id: @user.id, machine: @machine, product: @products[product_index], quantity: 100, date: Time.zone.now, duration: 2.0)

      else
        product_index = index.modulo(2)
        @productions[index] = seed_production(user_id: @user.id, machine: @machine, product: @products[product_index], quantity: 150, date: (Time.zone.now + 7.days), duration: 2.0)
      end
    end

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enable me to expect the right quantity and the right duration and the right labor time' do
    visit bi_manufacturing_product_categories_path

    fill_in 'since', with: Time.zone.now.beginning_of_day
    fill_in 'till', with: Time.zone.now + 7.days

    expect(page).to have_text('400')

    expect(page).to have_text('8 h 0 m')
  end

  it 'enable me to test comparing feature', js: true do
    visit bi_manufacturing_product_categories_path

    find('.compare-fields-trigger').click

    fill_in 'compared_since', with: Time.zone.now
    fill_in 'compared_till', with: Time.zone.now + 7.days

    find('.compare-fields-trigger').click

    expect(page).to have_text('400')

    expect(page).to have_text('8 h 0 m')

    expect(page).to have_text('0 h 0 m')
  end
end
