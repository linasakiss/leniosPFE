require 'rails_helper'

describe '/api/v1/productions', type: :request do
  include SpecHelpers
  include ApiHelpers

  before do
    setup_account
    seed_app
    seed_downtime
    seed_downtime_issue
    seed_machine
    seed_user

    host! "http://#{@current_company.subdomain}.lvh.me"
  end

  let(:token) { @app.access_token }

  context '#index' do
    it 'renders downtime list json' do
      get api_v1_downtimes_url, headers: { "Authorization": "Basic #{token}" }

      expect(JSON.parse(response.body)).to eq(api_json_fixture('downtimes'))
    end
  end

  describe '#show' do
    before { get api_v1_downtime_url(downtime_id), headers: { "Authorization": "Basic #{token}" } }
    let(:downtime_id) { @downtime.id }

    context '#when downtime_id does not exist' do
      let(:downtime_id) { 0 }

      it 'returns status code 404' do
        expect(response).to have_http_status(:not_found)
        expect(response.body).to eq('{"error":"downtime-not-found"}')
      end
    end

    context '#when downtime_id exist' do
      it 'renders downtime json' do
        expect(JSON.parse(response.body)).to eq(api_json_fixture('downtime'))
      end
    end
  end

  context '#create' do
    let!(:downtime_2) { OpenStruct.new(downtime_issue_id: @downtime_issue.id, duration: 0.2, end_datetime: DateTime.current.beginning_of_day, note: 'test_create', planned: false, machine_id: @machine.id, user_id: @user.id) }
    it 'create downtime json' do
      post api_v1_downtimes_url, params: {
        downtime: {
          "downtime_issue_id": downtime_2.downtime_issue_id,
          "duration": downtime_2.duration.round(2),
          "end_datetime": downtime_2.end_datetime,
          "note": downtime_2.note,
          "planned": downtime_2.planned,
          "machine_id": downtime_2.machine_id,
          "user_id": downtime_2.user_id
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_downtime'))
    end
  end

  context '#update' do
    let!(:downtime_2) { OpenStruct.new(downtime_issue_id: @downtime_issue.id, duration: 0.2, end_datetime: DateTime.current.beginning_of_day, note: 'test_create', planned: false, machine_id: @machine.id, user_id: @user.id) }
    it 'update downtime json' do
      put api_v1_downtime_url(@downtime.id), params: {
        downtime: {
          "downtime_issue_id": downtime_2.downtime_issue_id,
          "duration": downtime_2.duration.round(2),
          "end_datetime": downtime_2.end_datetime,
          "note": downtime_2.note,
          "planned": downtime_2.planned,
          "machine_id": downtime_2.machine_id,
          "user_id": downtime_2.user_id
        }
      }, headers: { "Authorization": "Basic #{token}" }
      expect(JSON.parse(response.body)).to eq(api_json_fixture('create_downtime'))
    end
  end
end
