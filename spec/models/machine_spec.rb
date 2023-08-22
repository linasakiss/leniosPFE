require 'rails_helper'

RSpec.describe Machine, type: :model do
  shared_context 'shared code' do
    let!(:machine1) { FactoryBot.create(:machine, deleted: true) }
    let!(:machine2) { FactoryBot.create(:machine) }
  end
  describe 'soft_delete' do
    let(:machine) { FactoryBot.create(:machine) }
    subject(:soft_delete) { machine.soft_delete }

    it 'sets the deleted attribute to true' do
      expect { soft_delete }.to change { machine.deleted }.from(false)
    end
  end
  describe '.all' do
    include_context 'shared code'
    subject { Machine.undeleted_machine.all }

    # comparing scope with array
    it { is_expected.to eq([machine2]) }
  end
  describe 'deleted machines' do
    include_context 'shared code'
    subject { Machine.deleted_machine }

    it { is_expected.to eq([machine1]) }
  end

  describe 'with both deleted and undeleted machines' do
    include_context 'shared code'
    subject { Machine.with_both }

    it { is_expected.to match_array([machine1, machine2]) }
  end
end
