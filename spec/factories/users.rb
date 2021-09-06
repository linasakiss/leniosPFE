FactoryBot.define do
  factory :user do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.pending { false }
  end

  factory :admin_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }

    factory :administrator do
      after(:create) { |user| user.add_role(:administrator) }
    end
  end

  factory :production_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }

    after(:create) { |user| user.add_role(:production) }
  end

  factory :user_invalid, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { nil }
    f.password { Faker::Internet.password }
  end

  factory :pending_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.pending { true }
  end
end
