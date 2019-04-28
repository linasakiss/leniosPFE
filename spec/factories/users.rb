FactoryBot.define do
  factory :user do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { Faker::Internet.password }
    f.companies { [FactoryBot.create(:company)] }
  end

  factory :user_invalid, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email       { nil }
    f.password { Faker::Internet.password }
  end
end
