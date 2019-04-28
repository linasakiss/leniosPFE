FactoryBot.define do
    factory :order do |f|
        f.number { Faker::Number.digit}
        f.company_id { FactoryBot.create(:company) }
        f.customer_id { FactoryBot.create(:customer) }
        f.step { 0 }
        f.duedate { Faker::Date.forward(10)}
        f.priority { Faker::Number.digit}
        f.note { Faker::Company.catch_phrase }
        f.color { Faker::Color.color_name }

    end
end
