FactoryBot.define do
  factory :delivery_note do |f|
    f.number { Faker::Number.digit }
    f.company_id { FactoryBot.create(:company).id }
    f.warehouse_id { FactoryBot.create(:warehouse).id }
    f.order_id { FactoryBot.create(:order).id }
    f.note { Faker::Company.catch_phrase }
    f.duedate { Faker::Time.between(from: Time.current - 7.days, to: Time.current + 7.days) }
  end

  factory :delivery_notes_transactions, parent: :delivery_note do
    transient do
      transactions_count { 0 }
    end

    after(:create) do |delivery_note, evaluator|
      create_list(:transaction, evaluator.transactions_count,
                  transactionable: delivery_note,
                  warehouse: delivery_note.warehouse,
                  transaction_type: 'out',
                  user: create(:user))
    end
  end
end
