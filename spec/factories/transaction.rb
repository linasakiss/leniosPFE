FactoryBot.define do
  factory :transaction do |f|
    f.quantity { Faker::Number.digit }
    f.transactorable_type { 'User' }
    f.transactorable_id { FactoryBot.create(:user).id }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
  end

  factory :invalid_transaction, class: 'Transaction' do |f|
    f.quantity { nil }
    f.user { nil }
    f.product { nil }
  end

  factory :inbound_transaction, class: 'Transaction' do |f|
    f.quantity { Faker::Number.digit }
    f.transactorable_type { 'User' }
    f.transactorable_id { FactoryBot.create(:user).id }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
    f.transaction_type { :in }
  end

  factory :outbound_transaction, class: 'Transaction' do |f|
    f.quantity { Faker::Number.digit }
    f.transactorable_type { 'User' }
    f.transactorable_id { FactoryBot.create(:user).id }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
    f.transaction_type { :out }
  end
end
