require 'rails_helper'

RSpec.describe 'Batch management ', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_packaging(product: @product)
    @workorder = seed_workorder(product: @product)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Add batch' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_board_path(@workorder)
    sign_in @user
    sleep(1)
    click_on 'airplay'
    click_on 'play_arrow'
    click_on 'add'
    find("#packaging-#{@packaging.id}").click

    expect(page).to have_content('Lots a été ajouté avec succés')
  end

  it 'enable to see history batch' do
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_batch

    visit batches_path
    sign_in @user

    click_on 'history'

    expect(page).to have_content(@batch.number)
    expect(page).to have_content(@batch.quantity)
  end
end
