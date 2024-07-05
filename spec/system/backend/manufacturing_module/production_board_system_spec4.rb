require 'rails_helper'

RSpec.describe 'Production board Feature', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)
    @user.add_role(:production_admin)
    seed_product
    seed_bom(product: @product)
    seed_customer
    seed_machine
    seed_area
    seed_function
    seed_operator
    seed_shift
    seed_operator_allocation
    seed_order(@customer)
    @order.workorders.create(product: @product, quantity: 1298, user_id: @user.id)
    @order.workorders.create(product: @product, quantity: 2020, user_id: @user.id, machine_id: @machine.id)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to add an internal workorder' do
    visit production_board_path

    click_link 'add_circle_outline'

    click_on '+ Ajouter Produit'

    fill_in 'product[name]', with: 'Mon article 1'
    click_button id: 'OK'

    sleep(1)
    fill_in 'order[duedate]', with: 'Sep 30, 2020'
    fill_in 'order[note]', with: 'note'

    find('select[name="order[workorders_attributes][0][product_id]"]').select 'Mon article 1'
    fill_in 'order[workorders_attributes][0][quantity]', with: '5'

    click_link 'add'

    all('.select2-selection__arrow').last.click
    find('.select2-results', text: @product.name, visible: true).click

    within all('.input-field').last do
      find('input[name*="[quantity]"]').set('10')
    end

    click_button 'commit'

    sign_in @user

    expect(page).to have_text('Commande interne a été ajouté avec succèss')

    within '.internal-workorders-cards' do
      expect(page).to have_text('Mon article 1')
      expect(page).to have_text(@product.name)
      expect(page).to have_text('note')
      expect(page).to have_text('5')
      expect(page).to have_text('10')
      expect(page).to have_text('30 sept')
    end
  end
end
