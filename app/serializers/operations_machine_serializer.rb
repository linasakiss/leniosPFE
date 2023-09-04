class OperationsMachineSerializer < ActiveModel::Serializer
  attributes :id, :default, :batch_size, :batch_duration, :operation_id, :machine_id, :created_at, :updated_at,
             :setup_time, :recurring_setup_time, :custom_properties, :reference
end
