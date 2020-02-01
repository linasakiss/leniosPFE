FactoryBot.define do
  factory :user do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
  end

  factory :user_invalid, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { nil }
    f.password { Faker::Internet.password }
  end
end
