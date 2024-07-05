require 'rails_helper'

RSpec.describe 'Add possibility to choose scale in workorder', js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in

    seed_machine
    seed_scale(machine: @machine)
    seed_product
    seed_packaging(product: @product)
    @workorder = seed_workorder(product_id: @product.id, machine: @machine)

    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Add possibility to choose scale in workorder', js: true do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_board_path(@workorder)

    click_on 'airplay'
    click_on 'play_arrow'
    click_on 'assignment'
    click_on 'next'

    find('#settings-btn').click
    find('#settings-modal').hover
    find('#scales_select').select @scale.name
    click_on 'commit'

    # Check for the success message
    expect(page).to have_content('Mise à jour réussie de la balance par défaut')
  end
end
