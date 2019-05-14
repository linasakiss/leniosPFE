FactoryBot.define do
  factory :transaction do |f|
    f.quantity { Faker::Number.digit }
    f.user { FactoryBot.create(:user) }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
  end

  factory :invalid_transaction, class: 'Transaction' do |f|
    f.quantity { nil }
    f.user { nil }
    f.product { nil }
  end
end
