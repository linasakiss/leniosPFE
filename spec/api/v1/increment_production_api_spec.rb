require 'rails_helper'

describe '/api/v1/machines/machine_ref/increment_production', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_product
    seed_machine
    seed_packaging
    seed_production
    @workorder = seed_workorder(product_id: @product.id, machine: @machine, status: 1)

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }
  let(:headers) { { "Authorization": "Basic #{token}" } }
  let(:machine_ref) { @machine.reference }

  context 'increment packaging' do
    it 'increments packaging with old production' do
      Apartment::Tenant.switch! @current_company.subdomain
      @production = seed_production(machine: @machine, status: 'progress', quantity: 10, product_id: @product.id, user_id: @user.id, duration: 2.0, quantity_type: 'Pakaging', packaging_quantity: 10, date: Time.zone.now - 2.hours)
      put increment_production_api_v1_machine_url(machine_ref), headers: headers

      @production.reload

      expect(response).to have_http_status(:ok)
      expect(@production.status).to eq('progress')
      expect(@production.quantity_type).to eq('Pakaging')
      expect(@production.packaging_quantity).to eq(10)
      expect(@production.quantity).to eq(11)
      expect(@production.duration).to be_between(2.0, Float::INFINITY).exclusive
      expect(@production.product_id).to eq(1)
      expect(@production.user_id).to eq(1)
    end

    it 'increments packaging without old production' do
      Apartment::Tenant.switch! @current_company.subdomain
      put increment_production_api_v1_machine_url(machine_ref), headers: headers

      production = Production.last
      expect(response).to have_http_status(:ok)

      expect(production.quantity).to eq(1.0)
      expect(production.status).to eq('progress')
      expect(production.packaging_quantity).to eq(nil)
      expect(production.product_id).to eq(1)
      expect(production.user_id).to eq(3)
    end

    it 'fails to increment packaging without workorders' do
      Apartment::Tenant.switch! @current_company.subdomain
      @workorder = seed_workorder
      @production = seed_production(machine: @machine, workorder: @workorder, status: 'progress', quantity: 1, product_id: @product.id, user_id: @user.id, duration: 2.0, quantity_type: 'Pakaging', packaging_quantity: 10, date: Time.zone.now)
      @machine.workorders&.destroy_all

      put increment_production_api_v1_machine_url(machine_ref), params: { increment_packaging: true }, headers: headers

      expect(response).to have_http_status(:ok)
      expect(@production.quantity).to eq(1)
      expect(@production.quantity_type).to eq('Pakaging')
      expect(@production.status).to eq('progress')
      expect(@production.duration).to eq(2.0)
      expect(@production.product_id).to eq(1)
      expect(@production.user_id).to eq(1)
      expect(@production.packaging_quantity).to eq(10)
    end
  end

  context 'increment piece' do
    it 'increments piece with old production' do
      Apartment::Tenant.switch! @current_company.subdomain
      @production = seed_production(machine: @machine, status: 'progress', quantity: 10, product_id: @product.id, user_id: @user.id, duration: 2.0, quantity_type: 'Piece', packaging_quantity: 20, date: Time.zone.now - 2.hours)

      put increment_production_api_v1_machine_url(machine_ref), headers: headers

      @production.reload

      expect(response).to have_http_status(:ok)
      expect(@production.quantity).to eq(11)
      expect(@production.quantity_type).to eq('Piece')
      expect(@production.status).to eq('progress')
      expect(@production.duration).to be_between(2.0, Float::INFINITY).exclusive
      expect(@production.product_id).to eq(1)
      expect(@production.user_id).to eq(1)
    end

    it 'increments piece without old production' do
      Apartment::Tenant.switch! @current_company.subdomain
      put increment_production_api_v1_machine_url(machine_ref), headers: headers

      production = Production.last

      expect(response).to have_http_status(:ok)
      expect(production.quantity).to eq(1.0)
      expect(production.quantity_type).to eq('Piece')
      expect(production.status).to eq('progress')
      expect(production.product_id).to eq(1)
      expect(production.user_id).to eq(3)
    end

    it 'fails to increment piece without workorders' do
      Apartment::Tenant.switch! @current_company.subdomain
      @workorder = seed_workorder
      @production = seed_production(machine: @machine, workorder: @workorder, status: 'progress', quantity: 1, product_id: @product.id, user_id: @user.id, duration: 2.0, quantity_type: 'Piece', packaging_quantity: 10, date: Time.zone.now)
      @machine.workorders.destroy_all

      put increment_production_api_v1_machine_url(machine_ref), headers: headers

      expect(response).to have_http_status(:ok)
      expect(@production.quantity).to eq(1)
      expect(@production.quantity_type).to eq('Piece')
      expect(@production.status).to eq('progress')
      expect(@production.duration).to eq(2.0)
      expect(@production.product_id).to eq(1)
      expect(@production.user_id).to eq(1)
      expect(@production.packaging_quantity).to eq(10.0)
    end
  end

  context 'when the machine is not found' do
    it 'returns a 404 status with an error message' do
      put increment_production_api_v1_machine_url('non_existent_machine_ref'), headers: headers

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)['error']).to eq('machine-not-found')
    end
  end
end
