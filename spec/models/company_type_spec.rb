require 'rails_helper'

RSpec.describe CompanyType, type: :model do
  before do
    @adminuser = create(:adminuser)
  end

  context 'validation tests' do
    it 'ensures name presence' do
      company_type = CompanyType.new(ordering: true, manufacturing: true, expenses: true, stock: true).save
      expect(company_type). to eq(false)
    end

    it 'ensures types to be boolean' do
      company_type = CompanyType.new(name: 'test', ordering: true, manufacturing: true, expenses: true, stock: true).save
      expect(company_type).to be true
    end
  end
end
