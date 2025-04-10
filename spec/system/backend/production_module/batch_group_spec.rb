require 'rails_helper'

RSpec.describe 'BatchGroups management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_batch
    seed_product
    seed_supplier
    seed_packaging(product: @product)
    @workorder = seed_workorder(product: @product)
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'Add Batches Group' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    visit production_board_path(@workorder)
    sleep(0.5)

    click_on 'airplay'
    sleep(0.5)

    click_on 'play_arrow'
    sleep(0.5)

    click_on 'add'
    select_element = find('#batch-select')
    select_element.select(@batch.name.squish)

    # Add batch group button
    find('.submit-transction-form').click
    sleep(0.5)
    expect(page).to have_content(@product.name)
    expect(page).to have_content(@batch.quantity.to_i)

    click_on 'edit'

    select_element = find('#batch-select')
    select_element.select(@batch.name.squish)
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

  it 'enable me to see history Batches Group' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_batch_group

    visit batch_groups_path
    click_on 'edit'
    fill_in 'batch_group[number]', with: 'G0000006'

    click_on 'commit'

    click_on 'history'

    expect(page).to have_text('G0000006')
  end

  it 'enables me to delete a batch groupe' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_batch_group

    visit batch_groups_path

    accept_alert do
      click_link "delete-#{@batch_group.id}"
    end

    expect(page).to_not have_text(@batch_group.number)
  end

  it 'enables me to see deleted  batch groupe' do
    sign_in @user
    Apartment::Tenant.switch!(@current_company.subdomain)
    seed_batch_group

    visit batch_groups_path

    accept_alert do
      click_link "delete-#{@batch_group.id}"
    end

    click_link 'Groupe de lots supprimé'

    click_link 'Voir Historique'

    expect(page).to have_text(@batch_group.number)
  end
end
