class SensorSerializer < ActiveModel::Serializer
  attributes :id, :reference, :name, :machine_id, :sensor_type, :good_parts_count, :bad_parts_count, :all_parts_count
end
