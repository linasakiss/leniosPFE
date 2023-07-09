require 'rails_helper'

RSpec.describe 'Bi products', type: :system, js: true do
  include SpecHelpers
  include BiHelper

  before do
    setup_account_and_sign_in
    seed_machine
    @products = Array.new(3) { seed_product }
    @semi_finished_products = Array.new(2) { seed_semi_finished_product }

    @productions = Array.new(22)

    (0...@productions.length).each do |index|
      if index < 12
        product_index = index < 3 ? index : index.modulo(3)
        @productions[index] = seed_production(user_id: @user.id, machine: @machine, product: @products[product_index], quantity: 100, date: (Time.zone.now - index.modulo(7).day), duration: 2.0)

      else
        product_index = index.modulo(2)
        @productions[index] = seed_production(user_id: @user.id, machine: @machine, product: @semi_finished_products[product_index], quantity: 100, date: (Time.zone.now - index.modulo(7).day), duration: 2.0)
      end
    end

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  # TO REPARE, Problem: after filling the since_compare and since_till the Form is not auto submitted in the SPEC
  xit 'enable me to test bi manufacturing final product view' do
    visit bi_manufacturing_products_path

    fill_in 'since', with: Time.zone.now
    sleep(0.5)
    fill_in 'till', with: Time.zone.now

    within all('.panel.mb-1')[0] do
      expect(page).to have_text('200')
    end

    within all('.panel.mb-1')[1] do
      expect(page).to have_text(float_to_human_readable_duration(4.0))
    end

    find('.compare-fields-trigger').click

    page.execute_script("document.querySelector('input[name=\"compared_since\"]').value = '#{(Time.zone.now - 1.day).iso8601}'")
    page.execute_script("document.querySelector('input[name=\"compared_till\"]').value = '#{(Time.zone.now - 1.day).iso8601}'")

    find('.compare-fields-trigger').click

    within all('.panel.mb-1')[0] do
      expect(page).to have_text('999%')
    end

    within all('.panel.mb-1')[1] do
      expect(page).to have_text(float_to_human_readable_duration(24.0))
    end
  end

  # TO REPARE, Problem: after filling the since_compare and since_till the Form is not auto submitted in the SPEC
  xit 'enable me to test bi manufacturing semi_finished product view' do
    visit semi_finished_bi_manufacturing_products_path

    fill_in 'since', with: Time.zone.now - 7.days
    fill_in 'till', with: Time.zone.now

    within all('.panel.mb-1')[0] do
      expect(page).to have_text('1 000')
    end

    within all('.panel.mb-1')[1] do
      expect(page).to have_text(float_to_human_readable_duration(20.0))
    end

    find('.compare-fields-trigger').click

    page.execute_script(`$("input[name='compared_since']").val('#{Time.zone.now - 1.day}')`)
    page.execute_script(`$("input[name='compared_till']").val('#{Time.zone.now - 1.day}')`)

    find('.compare-fields-trigger').click

    within all('.panel.mb-1')[0] do
      expect(page).to have_text('999%')
    end

    within all('.panel.mb-1')[1] do
      expect(page).to have_text(float_to_human_readable_duration(20.0))
    end
  end
end
