FactoryBot.define do
  factory :transaction do |f|
    f.quantity { Faker::Number.positive.round(0) }
    f.transactorable_type { 'User' }
    f.transactorable_id { FactoryBot.create(:user).id }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
    f.transaction_type { :in }
    f.reference { Faker::Invoice.creditor_reference }
    f.note { Faker::Company.catch_phrase }
    f.date { Time.zone.now }
    f.uuid { SecureRandom.uuid }
    f.batch_id { FactoryBot.create(:batch).id }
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
    f.reference { Faker::Invoice.creditor_reference }
    f.warehouse { FactoryBot.create(:warehouse) }
    f.transaction_type { :in }
  end

  factory :outbound_transaction, class: 'Transaction' do |f|
    f.quantity { Faker::Number.digit }
    f.transactorable_type { 'User' }
    f.transactorable_id { FactoryBot.create(:user).id }
    f.reference { Faker::Invoice.creditor_reference }
    f.product { FactoryBot.create(:product) }
    f.warehouse { FactoryBot.create(:warehouse) }
    f.transaction_type { :out }
  end
end
