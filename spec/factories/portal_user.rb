FactoryBot.define do

  factory :portal_user do |f|
    f.portal_id { FactoryBot.create(:portal).id }
    f.user_uuid { FactoryBot.create(:user).uuid }
    f.password { Faker::Internet.password }
  end

end
