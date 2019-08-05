require 'rails_helper'

RSpec.describe Company, type: :model do
  before do
    @adminuser = create(:adminuser)
  end

  context 'find employee' do
    let(:company) { create(:company) }
    let(:user) { create(:user) }
    it 'Ensure blank User in a new company' do
      expect(company.employee?(company.employees)).to eq(false)
    end

    it 'Ensure finding the employee id' do
      company.employees << user
      expect(company.employee?(user)).to eq(true)
    end
  end
end
