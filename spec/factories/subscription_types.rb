FactoryBot.define do
  factory :subscription_type do |f|
    f.name { Faker::Name.unique.name }
    f.user_included { 0 }
    f.base_price { Faker::Number.digit }
    f.ordering { true }
    f.manufacturing { true }
    f.stock { true }
    f.portal { true }
    f.supply { true }
    f.bi { true }
    f.max_orders { 100 }
    f.max_productions { 100 }
    f.max_warehouse_transactions { 100 }
    f.max_portals { 100 }
  end
end
