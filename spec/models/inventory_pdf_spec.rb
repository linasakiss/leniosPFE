require 'rails_helper'
require 'active_support/time'
RSpec.describe InventoryPdf, type: :model do
  before do
    @user = create(:user)
    @company = create(:company)
    @company.employees << @user
    @current_company = @user.companies.first
    @warehouse = @current_company.warehouses.create(name: 'depot1', description: 'depot1')
    @product = @current_company.products.create(name: 'cube', quantity: 50)
    @range_1 = 0
    @range_2 = 500
  end

  context 'validation tests for pdf' do
    let!(:inventory) { create(:inventory, date: '2020-03-09', warehouse_id: @warehouse.id, user_id: @user.id) }
    it 'ensure that the pdf is rendered correctly' do
      inventory_item = inventory.inventory_items.new(product_id: @product.id, quantity: 100)
      file_name = "Inventaire : #{inventory.number}"
      pdf = InventoryPdf.new(inventory, @current_company, 1, 1, @range_1, @range_2)
      rendered_pdf = pdf.render
      @text_analysis = PDF::Inspector::Text.analyze(rendered_pdf)
      expect(@text_analysis.strings).to include('Nom Entrepôt : depot1')
      expect(@text_analysis.strings).to include(@product.name)
      expect(@text_analysis.strings).to include('100.0')
      expect(@text_analysis.strings).to include(file_name)
    end

    it 'ensures date presence' do
      inventory = Inventory.new(warehouse_id: @warehouse.id, user_id: @user.id, number: 123).save
      expect(inventory).to eq(false)
    end
  end
end
