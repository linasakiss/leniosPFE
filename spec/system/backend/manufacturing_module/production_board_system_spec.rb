require 'rails_helper'

RSpec.describe "Production board Feature", :type => :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_customer
    seed_machine
    seed_order(@customer)
    Apartment::Tenant.switch(@current_company.subdomain) do
      @order.workorders.create(product: @product, quantity: 1298)
    end
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to view pending workorders' do
    visit production_board_path

    within '.pending-cards' do
      expect(page).to have_text(1298)
      expect(page).to have_text(@product.name)
    end
  end

  # it 'enables me to launch a production' do
  #   visit production_board_path

  #   find('a.activator').click

  #   select @user.firstname, from: 'workorder_user_id', visible: false
  #   select @machine.name, from: 'workorder_machine_id', visible: false

  #   # click_button 'Lancer'

  #   # select @user.id, from: "workorder[user_id]"

  #   click_on 'commit'

  #   expect(page).to have_text(@user.firstname)
  # end

  # it 'enables me to duplicate workorders' do
  #   visit production_board_path

  #   visit '/production_board'

  #   click_link 'help_outline'

  #   click_link 'Dupliquer le Bon de travail', visible: false

  # end
end
