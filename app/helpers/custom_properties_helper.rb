module CustomPropertiesHelper
  def custom_field_input(form, custom_property, value = nil)
    label_content = form.label custom_property.internal_name, custom_property.label, class: 'active'
    value ||= form.object.custom_properties&.[](custom_property.internal_name)
    field_content = case custom_property.field_type
                    when /string/
                      form.text_field custom_property.internal_name, id: custom_property.internal_name, value: value, required: custom_property.required
                    when /text_area/
                      form.text_area custom_property.internal_name, id: custom_property.internal_name, value: value, required: custom_property.required
                    when /integer/
                      form.number_field custom_property.internal_name, id: custom_property.internal_name, value: value, required: custom_property.required
                    when /float/
                      form.number_field custom_property.internal_name, id: custom_property.internal_name, value: value, required: custom_property.required, step: :any
                    when /datetime/
                      form.text_field custom_property.internal_name.to_sym, class: 'datepicker', id: custom_property.internal_name, value: value, required: custom_property.required
                    when /boolean/
                      content_tag(:span, style: 'display: block; text-align: left;') do
                        content_tag(:label) do
                          concat(form.check_box(custom_property.internal_name.to_sym, checked_value: true, unchecked_value: false))
                          concat(content_tag(:span) do
                            content_tag(:b, custom_property.internal_name, style: 'white-space: normal; word-break: break-word; overflow-wrap: anywhere;')
                          end)
                        end
                      end
                    else
                      # handle other field types or raise an error
                      raise "Unsupported field type: #{custom_property.field_type}"
                    end
    custom_property.field_type.match?(/boolean/) ? field_content : label_content + field_content
  end
end
