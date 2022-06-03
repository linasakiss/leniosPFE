class CustomerSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :reference, :name, :contact_name, :telephone, :email, :note
end
