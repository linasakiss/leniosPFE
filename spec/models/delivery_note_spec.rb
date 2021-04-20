require 'rails_helper'
require 'active_support/time'
RSpec.describe DeliveryNote, type: :model do
  before do
    @user = create(:user)
    @company = create(:company)
    @company.employees << @user
    @current_company = @user.companies.first
    @warehouse = @current_company.warehouses.create(name: 'depot1', description: 'depot1')
    @product = @current_company.products.create(name: 'cube')
  end

  context 'validation tests for date' do
    let!(:delivery_note) { create(:delivery_note, number: 1, company_id: @current_company.id, warehouse_id: @warehouse.id, order_id: 1, note: 'test', duedate: nil) }
    it 'ensure that the date is update if nil' do
      expect(delivery_note.duedate.to_i).to eq(Time.zone.now.day)
    end
  end

  context 'validation tests for finding number' do
    let!(:delivery_note) { create(:delivery_note, number: nil, company_id: @current_company.id, warehouse_id: @warehouse.id, order_id: 1, note: 'test', duedate: nil) }
    it 'ensure that find number return 1' do
      expect(delivery_note.number).to eq(1)
    end
  end

  context 'validation tests for beautiful number' do
    let!(:delivery_note) { create(:delivery_note, number: nil, company_id: @current_company.id, warehouse_id: @warehouse.id, order_id: 1, note: 'test', duedate: nil) }
    it 'ensure that beautiful number is correct' do
      expect(delivery_note.beautiful_number).to eq('0001')
    end
  end

  context 'validation tests for pdf' do
    let!(:delivery_note) { create(:delivery_note, number: nil, company_id: @current_company.id, warehouse_id: @warehouse.id, order_id: 1, note: 'test', duedate: nil) }
    it 'ensure that the pdf is rendered correctly' do
      pdf = DeliveryNotePdf.new(delivery_note, @current_company)
      rendered_pdf = pdf.render
      @text_analysis = PDF::Inspector::Text.analyze(rendered_pdf)
      expect(@text_analysis.strings).to include("\t #{@warehouse.name}")
      expect(@text_analysis.strings).to include('Notice: test')
      expect(@text_analysis.strings).to include("\t#0001 ")
      expect(@text_analysis.strings).to include("\t #{delivery_note.duedate}")
    end
  end
end
