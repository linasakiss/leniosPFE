require 'rails_helper'

RSpec.describe 'Products management', type: :system, js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component = create(:raw_material)
      @component1 = create(:raw_material)
      @component2 = create(:raw_material)
      seed_bom(product: @product)
      @association = seed_association(bom: @bom, component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')
      @association1 = seed_association(bom: @bom, component_id: @component1.id, final_product_id: @product.id, proportion: 1.5, wastable: true, variable_consumption: true, unit: 'pcs')
      @association2 = seed_association(bom: @bom, component_id: @component2.id, final_product_id: @product.id, proportion: 0.1, unit: 'kg', global_waste_consumable: false, non_conformity_consumable: false, wastable: true, variable_consumption: false)
      @operation = seed_operation(operation_type: 0, step: 0, product: @product, bom: @bom)

      @operationmachine = seed_operation_machines(operation: @operation, batch_size: 1000, batch_duration: 1)
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to clone bom' do
    visit "/articles/#{@product.id}"
    click_on 'Process'

    click_on 'content_copy'
    find('#bom_clone_product_id').select @product.name
    find('#bom_clone_bom_id').select @bom.name

    click_button 'Cloner'
    click_on 'Process'
    find('#bom_id').select "clone - #{@bom.name}"

    expect(page).to have_text(@operation.name)

    find('.collapsible-header.bg-blue-50', text: @operation.name).click
    within('.collapsible') do
      within('li.active') do
        expect(page).to have_text("#{formatted_number(@operationmachine.batch_size)} / h 0h 0m")
        expect(page).to have_text(@operationmachine.machine.name)
      end
    end

    Apartment::Tenant.switch! @current_company.subdomain
    find('.collapsible-header.bg-blue-50', text: @operation.name).click
    @bom.associations.each do |association|
      expect(page).to have_text(association.component.name)
      expect(page).to have_text(association.proportion)
      expect(page).to have_text(association.unit)
    end
  end
end
