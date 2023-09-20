class CustomPropertyDecorator < SimpleDelegator
  def initialize(object)
    super
    init_custom_accessors
  end

  def serialized
    "#{__getobj__.class}Serializer".constantize.new(self).as_json
  end

  protected

  def init_custom_accessors
    fields = CustomProperty.where(related_model: __getobj__.class.to_s).pluck(:internal_name)
    return if fields.empty?

    __getobj__.singleton_class.class_eval do
      store_accessor :custom_properties, *fields
    end
  end
end
