FactoryBot.define do
	 factory :production do |f|
     f.quantity { Faker::Number.digit }
     f.duration { Faker::Number.digit }
     f.product_id { FactoryBot.create(:product).id }
     f.user_id { FactoryBot.create(:user) }
     f.company_id { FactoryBot.create(:company) }
     f.order_id { FactoryBot.create(:order) }
     f.machine_id { FactoryBot.create(:machine) }
     f.date { Faker::Date.forward(10)}
  end
end