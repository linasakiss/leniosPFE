class SupplierSerializer < ActiveModel::Serializer
  attributes :id, :name, :contact_name, :email, :telephone, :portal_url, :uuid
end
