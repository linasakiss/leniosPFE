FactoryBot.define do
  factory :portal do |f|
    f.supplier { FactoryBot.create(:supplier) }
    f.customer { FactoryBot.create(:customer) }
    f.supplier_customer { FactoryBot.create(:customer) }
    f.supplier_customer_id { FactoryBot.create(:customer).uuid }
  end
end
