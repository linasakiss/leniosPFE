require 'rails_helper'

RSpec.describe 'Bi Goals ', type: :system do
  include SpecHelpers

  before do
    setup_account_and_sign_in
    seed_product
    seed_product_category
    Capybara.app_host = "http://#{@current_company.subdomain}.lvh.me"
  end

  context 'when creating an goal' do
    it 'enables me to create an goal' do
      visit new_bi_goal_path
      fill_in 'goal_name',	with: 'GoalName'
      fill_in 'goal_target',	with: '1500'
      select @product_category.name, from: 'goal[goalable_id]'
      select '2', from: 'goal[month]'
      select Time.zone.now.year, from: 'goal[year]'
      click_button 'Créer un(e) Objectif'
      expect(page).to have_content('Objectif ajouté avec succés')
    end
  end

  context 'when updating an goal' do
    it 'enables me to update a goal' do
      seed_goal
      visit "/bi/goals/#{@goal.id}/edit"
      fill_in 'goal_target',	with: '4501'
      select Time.zone.now.year, from: 'goal_year'
      click_button 'Modifier ce(tte) Objectif'
      expect(page).to have_content('Objectif mis à jour avec succés')
      expect(page).to have_content('4 501')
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
      pending if Time.zone.now.month == 1
      prev_year = Time.zone.now.month == 1 ? Time.zone.now.prev_year.year : Time.zone.now.year
      @goal1 = create(:goal, goalable: products_category.product_category, target: 500, year: prev_year, month: Time.zone.now.prev_month.month, goal_timeframe: :monthly)
      @goal2 = create(:goal, goalable: products_category.product_category, target: 200, year: Time.zone.now.year, month: Time.zone.now.month, goal_timeframe: :monthly)
      Production.create(user_id: @user.id, machine: @machine, product_id: products_category.product.id, date: DateTime.new(prev_year, Time.zone.now.prev_month.month), quantity: 300, duration: 2.0)
      Production.create(user_id: @user.id, machine: @machine, product_id: products_category.product.id, date: DateTime.new(Time.zone.now.year, Time.zone.now.month), quantity: 100, duration: 2.0)
      visit bi_goals_path
      expect(page).to have_content('100 / 200')
      expect(page).to have_content('400 / 700')
    end
  end

  context 'when deleting a goal', js: true do
    it 'enables me to delete a goal' do
      seed_goal
      visit bi_goals_path
      click_on 'delete'
      accept_alert
      expect(page).to have_content('L\'objectif a été detruit')
    end
  end
end
