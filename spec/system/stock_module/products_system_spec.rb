# require 'rails_helper'

# RSpec.describe "Products management", :type => :system do
#   include DeviseSpecHelpers

#   before do
#     @user = create(:user)
#     @current_company = @user.companies.first
#     @warehouse = create(:warehouse, company: @current_company)
#     host! "http://#{@current_company.subdomain}.example.com"
#     sign_in @user
#   end

#   it 'enables me to create warehouses' do
#     visit '/warehouses'
#     click_on 'add_circle_outline'

#     fill_in 'warehouse[name]', :with => 'My test warehouse 1'
#     fill_in 'warehouse[description]', :with => 'My test warehouse description 1'

#     click_button 'Créer Entrepot'

#     expect(page).to have_text('My test warehouse 1')
#     expect(page).to have_text('My test warehouse description 1')

#     click_on 'Back'

#     click_on 'add_circle_outline'

#     fill_in 'warehouse[name]', :with => 'My test warehouse 2'
#     fill_in 'warehouse[description]', :with => 'My test warehouse description 2'

#     click_button 'Créer Entrepot'

#     expect(page).to have_text('My test warehouse 2')
#     expect(page).to have_text('My test warehouse description 2')
#   end

#   it 'enables me to edit warehouses' do
#     visit "/warehouses/#{@warehouse.id}"
#     click_on 'edit'

#     fill_in 'warehouse[name]', :with => 'modified name'
#     fill_in 'warehouse[description]', :with => 'modified description'

#     click_button 'Créer Entrepot'

#     expect(page).to have_text('modified name')
#     expect(page).to have_text('modified description')
#   end

#   it 'enables me to delete warehouses' do
#     visit "/warehouses/#{@warehouse.id}"
#     click_on 'delete'

#     expect(page).to_not have_text(@warehouse.name)
#     expect(page).to_not have_text(@warehouse.description)
#   end
# end
