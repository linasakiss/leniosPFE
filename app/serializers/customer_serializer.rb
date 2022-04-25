class CustomerSerializer < ActiveModel::Serializer
  attributes :name, :contact_name, :telephone, :email, :note
end
