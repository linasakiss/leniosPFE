require 'rails_helper'

RSpec.describe 'Products management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component = create(:raw_material)

      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')

      @operation = seed_operation(operation_type: 0, step: 0, product: @product)

      @operationmachine = seed_operation_machines(operation: @operation, batch_size: 1000, batch_duration: 1)
    end
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to clone products' do
    visit "/articles/#{@product.id}"
    click_on 'content_copy'
    fill_in 'product[name]', with: 'Clone Article'
    click_button 'Créer un(e) Article'

    expect(page).to have_text('Clone Article')

    Apartment::Tenant.switch! @current_company.subdomain
    new_product = Product.find(Product.pluck(:id).max)
    expect(new_product.final_product_associations.first.component_id).to eq(@component.id)
    expect(new_product.final_product_associations.first.proportion).to eq(@association.proportion)
    expect(new_product.final_product_associations.first.wastable).to eq(@association.wastable)
    expect(new_product.final_product_associations.first.variable_consumption).to eq(@association.variable_consumption)
    expect(new_product.final_product_associations.first.unit).to eq(@association.unit)

    expect(new_product.operations.first.operation_type).to eq(@operation.operation_type)
    expect(new_product.operations.first.step).to eq(@operation.step)

    expect(new_product.default_operation.operations_machines.first.batch_size).to eq(@operationmachine.batch_size)
    expect(new_product.default_operation.operations_machines.first.batch_duration).to eq(@operationmachine.batch_duration)
  end
end
