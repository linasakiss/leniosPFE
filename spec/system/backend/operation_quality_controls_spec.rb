require 'rails_helper'

RSpec.describe 'Operation Control Quality Management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    Apartment::Tenant.switch!(@current_company.subdomain)

    seed_machine
    seed_product
    seed_bom(product: @product)
    seed_operation(bom: @product.default_bom, product: @product)
    seed_operation_type_quality(bom: @product.default_bom, product: @product)
    seed_operation_quality_controls(operation: @operation_quality)
    seed_workorder(machine_id: @machine.id, quantity: 10, product_id: @product.id, status: 'production')
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to create operation quality control' do
    Apartment::Tenant.switch!(@current_company.subdomain)

    visit operator_view_path(@machine)

    fill_in 'quality_check[value]', with: '10'
    click_button 'commit'

    expect(page).to have_text(@operation_quality_control_value.quality_defect.name)
    expect(page).to have_text('5.0 kg / 10.0')
    expect(page).to have_text('6.0 / 2h 0m')
    expect(page).to have_text('Total 1')
    click_on 'visibility', match: :first

    expect(page).to have_text(@operation_quality_control_value.quality_defect.name)
    expect(page).to have_text('total 1')
    expect(page).to have_text('10')
    click_on 'Retour'
    fill_in 'quality_check[note]', with: 'test_note', match: :first

    click_button 'conform_button'
    click_button 'nonconform_button'
    sleep 1
    last_visibility_element = find_all('.btn-floating i.material-icons', text: 'visibility').last
    last_visibility_element.click
    sleep 1
    expect(page).to have_text(@operation_quality_control_conformity.quality_defect.name)
    expect(page).to have_text('total 2')
    expect(page).to have_text('test_note')
    expect(page).to have_text('TRUE')
    expect(page).to have_text('FALSE')
  end
end
