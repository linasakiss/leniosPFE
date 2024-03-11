class OperationsMachineSerializer < ActiveModel::Serializer
  attributes :id, :default, :batch_size, :batch_duration, :operation_id, :machine_id, :setup_time, :recurring_setup_time, :custom_properties, :reference, :capacity, :machine_name

  def machine_name
    object.machine.name
  end
end
