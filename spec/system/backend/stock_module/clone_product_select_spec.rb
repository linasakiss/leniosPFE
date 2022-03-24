require 'rails_helper'

RSpec.describe 'Products management', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_products

    Apartment::Tenant.switch(@current_company.subdomain) do
      @component = create(:raw_material)

      @association = seed_association(component_id: @component.id, final_product_id: @product.id, proportion: 10, wastable: true, variable_consumption: false, unit: 'pcs')

      @operation = seed_operation(operation_type: 0, step: 0, product: @product)

      @operationmachine = seed_operation_machines(operation: @operation, batch_size: 1000, batch_duration: 1)
    end
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  it 'enables me to clone products_select' do
    visit "/articles/#{@product_2.id}"
    click_on 'content_copy'
    select @product.name, from: 'product[parent_product_id]'
    click_button 'Cloner cette article'

    expect(page).to have_text(@product.name)

    Apartment::Tenant.switch!(@current_company.subdomain) do
      expect(Product.last.final_product_associations.first.component_id).to eq(@component.id)
      expect(Product.last.final_product_associations.first.final_product_id).to eq(@product.id)
      expect(Product.last.final_product_associations.first.proportion).to eq(@association.proportion)
      expect(Product.last.final_product_associations.first.wastable).to eq(@association.wastable)
      expect(Product.last.final_product_associations.first.variable_consumption).to eq(@association.variable_consumption)
      expect(Product.last.final_product_associations.first.unit).to eq(@association.unit)

      expect(Product.last.operations.first.operation_type).to eq(@operation.operation_type)
      expect(Product.last.operations.first.step).to eq(@operation.step)
      expect(Product.last.operations.first.product).to eq(@product.product)

      expect(Product.last.operation.operations_machines.first.operation).to eq(@operation.operation)
      expect(Product.last.operation.operations_machines.first.batch_size).to eq(@operationmachine.batch_size)
      expect(Product.last.operation.operations_machines.first.batch_duration).to eq(@operationmachine.batch_duration)
    end
  end
end
