class OperationsMachineSerializer < ActiveModel::Serializer
  attributes :id, :default, :batch_size, :batch_duration, :operation_id, :machine_id, :setup_time, :recurring_setup_time, :custom_properties, :reference, :capacity, :machine_name, :machine_reference

  def machine_name
    object.machine.name
  end

  def machine_reference
    object.machine.reference
  end
end
