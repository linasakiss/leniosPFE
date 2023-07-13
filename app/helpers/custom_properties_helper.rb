module CustomPropertiesHelper
  def custom_field_input(form, custom_property, value = nil)
    case custom_property.field_type
    when /string/
      form.text_field custom_property.internal_name, id: custom_property.internal_name, required: custom_property.required, class: 'active'
    when /integer/
      form.number_field custom_property.internal_name, id: custom_property.internal_name, required: custom_property.required, class: 'active'
    when /float/
      form.number_field custom_property.internal_name, id: custom_property.internal_name, required: custom_property.required, step: :any, class: 'active'
    when /datetime/
      form.text_field custom_property.internal_name.to_sym, class: 'datepicker', id: custom_property.internal_name, value: value, required: custom_property.required
    else
      # handle other field types or raise an error
      raise "Unsupported field type: #{custom_property.field_type}"
    end
  end
end
