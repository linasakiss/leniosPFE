class ProductSerializer < ActiveModel::Serializer
  attributes :id, :name, :quantity, :is_component, :is_final_product, :uuid, :tag_name, :reference, :code, :weight, :is_semi_finished, :product_category_id, :custom_properties
end
