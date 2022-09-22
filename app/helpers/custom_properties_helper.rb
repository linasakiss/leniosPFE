module CustomPropertiesHelper
  def custom_field_input(form, custom_property)
    case custom_property.field_type
    when /string/
      form.text_field custom_property.internal_name, id: custom_property.internal_name, required: custom_property.required
    when /integer/
      form.number_field custom_property.internal_name, id: custom_property.internal_name, required: custom_property.required
    end
  end
end
