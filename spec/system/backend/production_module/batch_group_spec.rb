require 'rails_helper'

RSpec.describe 'BatchGroups management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch! @current_company.subdomain
    seed_batch
    seed_product
    seed_supplier
    seed_packaging(product: @product)
    @workorder = seed_workorder(product: @product)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Add Batches Group' do
    batch_2 = Batch.create(number: '0000002', quantity: 24, product_id: @product.id, supplier: @supplier)

    visit production_board_path(@workorder)
    click_on 'airplay'

    click_on 'play_arrow'

    click_on 'add'

    select_element = find('#batch-select')
    select_element.select(@batch.name)

    click_on 'commit'
    expect(page).to have_content(@product.name)
    expect(page).to have_content(batch_2.quantity)

    click_on 'edit'

    select_element = find('#batch-select')
    select_element.select(batch_2.name)
    click_on 'commit'

    # Batch 1
    # visit batch_path(id: @batch.id)
    # expect(page).to have_text(formatted_number(@batch.quantity))
    # expect(page).to have_text(formatted_number(@batch.number))

    # Batch 2
    # visit batch_path(id: batch_2.id)
    # expect(page).to have_text(formatted_number(batch_2.quantity))
    # expect(page).to have_text(formatted_number(@batch_2.number))
  end
end
