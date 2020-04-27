FactoryBot.define do

  factory :portal do |f|
    f.supplier_id { FactoryBot.create(:supplier).id }
    f.customer_id { FactoryBot.create(:customer).id }
    f.supplier_customer_id { FactoryBot.create(:customer).uuid}
  end

end