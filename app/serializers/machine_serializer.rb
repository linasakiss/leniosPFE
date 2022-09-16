class MachineSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :reference, :name, :description

  has_many :workorders
end
