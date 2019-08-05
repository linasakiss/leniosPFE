FactoryBot.define do
  factory :adminuser do |f|
    f.email { Faker::Internet.email }
    f.password { Faker:: Internet.password }
  end
end
