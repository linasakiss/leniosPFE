require 'rails_helper'

RSpec.describe Product, type: :model do
  before do
    @user = create(:user)
    @company = create(:company)
    @company.employees << @user
  end
end
