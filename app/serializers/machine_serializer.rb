class MachineSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :reference, :name, :description

  has_many :workorders, serializer: Workorder2Serializer
end
