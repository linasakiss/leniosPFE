module RakeTasksHelpers
  module DBArchitectureMigrationHelper
    def transform_id_to_uuid(instance, model, model_alias = nil)
      field_name = model_alias.nil? ? model.downcase : model_alias
      if instance.respond_to?("#{field_name}_id")
        id = instance.send("#{field_name}_id")
        return instance if id.blank?

        object = model.safe_constantize.find(id)
        instance.attributes.merge({ "#{field_name}_uuid" => object.uuid }).except("#{field_name}_id")
      else
        id = instance["#{field_name}_id"]
        return instance.attributes if id.blank? && !instance.is_a?(Hash)
        return instance if id.blank?

        object = model.safe_constantize.find(id)
        instance.merge({ "#{field_name}_uuid" => object.uuid }).except("#{field_name}_id")
      end
    end

    def transform_uuid_to_id(instance, model, model_alias = nil)
      field_name = model_alias.nil? ?  model.downcase : model_alias
      id = model.safe_constantize.find_by(uuid: instance["#{field_name}_uuid"])&.id
      return instance.attributes.except("#{field_name}_uuid") if id.blank? && !instance.is_a?(Hash)
      return instance.except("#{field_name}_uuid") if id.blank?

      instance.merge({ "#{field_name}_id" => id }).except("#{field_name}_uuid")
    end
  end
end
