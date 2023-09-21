FactoryBot.define do
  factory :user do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.pending { false }
    f.language { 'fr' }
  end

  factory :admin_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.language { 'fr' }

    after(:create) { |user| user.add_role(:administrator) }
  end

  factory :production_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.language { 'fr' }

    after(:create) { |user| user.add_role(:production) }
  end

  factory :order_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.language { 'fr' }

    after(:create) { |user| user.add_role(:order) }
  end

  factory :user_invalid, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { nil }
    f.password { Faker::Internet.password }
    f.language { 'fr' }
  end

  factory :pending_user, class: 'User' do |f|
    f.firstname  { Faker::Name.first_name }
    f.lastname   { Faker::Name.last_name }
    f.email      { Faker::Internet.email }
    f.password   { @pass = Faker::Internet.password }
    f.password_confirmation { @pass }
    f.pending { true }
    f.language { 'fr' }
  end
end
