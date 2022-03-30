require 'rails_helper'

RSpec.describe 'test for ', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_product_category
    seed_goal
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  context 'when creating an goal' do
    it 'enables me to create an goal' do
      visit new_bi_goal_path
      fill_in 'goal_name',	with: 'GoalName'
      fill_in 'goal_target',	with: '1500'
      select @product_category.name, from: 'goal[goalable_id]'
      select '2', from: 'goal[month]'
      select '2022', from: 'goal[year]'
      click_button 'Créer un(e) Objectif'
      expect(page).to have_content('Objectif ajouté avec succés')
    end
  end

  context 'when updating an goal' do
    it 'enables me to update a goal' do
      visit "/bi/goals/#{@goal.id}/edit"
      fill_in 'goal_target',	with: '4500'
      select '2024', from: 'goal_year'
      click_button 'Modifier ce(tte) Objectif'
      expect(page).to have_content('Objectif mis à jour avec succés')
      expect(page).to have_content('2024')
    end
  end

  context 'when adding a production to a monthly goal' do
    it 'enables me to show the current achivement' do
      Apartment::Tenant.switch!(@current_company.subdomain)
      seed_machine
      products_category = create(:products_category)
      @goal = create(:goal, goalable: products_category.product_category, target: 700, year: Time.zone.now.year, month: Time.zone.now.month, goal_timeframe: :monthly)
      Production.create(user_id: @user.id, machine: @machine, product_id: products_category.product.id, quantity: 100, duration: 2.0, date: Time.zone.now)
      visit bi_goals_path
      expect(page).to have_content('100 / 700')
    end
  end

  context 'Calculate the cummulative target of two goals ' do
    it 'enables me to show the cummulative target ' do
      seed_machine
      Apartment::Tenant.switch!(@current_company.subdomain)
      products_category = create(:products_category)
      @goal1 = create(:goal, goalable: products_category.product_category, target: 500, year: 2022, month: 2, goal_timeframe: :monthly)
      @goal2 = create(:goal, goalable: products_category.product_category, target: 200, year: 2022, month: 3, goal_timeframe: :monthly)
      Production.create(user_id: @user.id, machine: @machine, product_id: products_category.product.id, date: DateTime.new(2022, 2), quantity: 300, duration: 2.0)
      Production.create(user_id: @user.id, machine: @machine, product_id: products_category.product.id, date: DateTime.new(2022, 3), quantity: 100, duration: 2.0)
      visit bi_goals_path
      expect(page).to have_content('300 / 500')
      expect(page).to have_content('100 / 200')
      expect(page).to have_content('400 / 700')
    end
  end
end

RSpec.describe 'test for ', js: true do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_goal
    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  context 'when deleting a goal' do
    it 'enables me to delete a goal' do
      visit bi_goals_path
      click_on 'delete'
      accept_alert
      expect(page).to have_content('L\'objectif a été detruit')
    end
  end
end
