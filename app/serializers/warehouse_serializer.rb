class WarehouseSerializer < ActiveModel::Serializer
  attributes :id, :name, :description, :note, :code
end
