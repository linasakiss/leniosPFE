require 'rails_helper'

RSpec.describe Goal, type: :model do
  before do
    @product_category = create(:product_category)
  end

  context 'validation tests' do
    it 'ensures target presence' do
      goal = Goal.new(name: 'goal_spec', target: nil, goalable_id: @product_category.id, goalable_type: 'ProductCategory', goal_timeframe: :monthly, goal_type: 0, month: 2, year: 2022).save
      expect(goal). to eq(false)
    end
    it 'ensures normal case' do
      goal = Goal.new(name: 'goal_spec', target: 100, goalable_id: @product_category.id, goalable_type: 'ProductCategory', goal_timeframe: :monthly, goal_type: 0, month: 2, year: 2022).save
      expect(goal). to eq(true)
    end
  end
end
