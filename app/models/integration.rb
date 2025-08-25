class Integration < ApplicationRecord
  include Storext.model

  store :flow_parameters, coder: JSON
  store :hidden_fields, coder: JSON
  store :connection_paramaters, coder: JSON
  store :connection_warehouse, coder: JSON
  enum status: { desactivated: 0, active: 1 }

  scope :active, -> { where(status: :active) }

  def self.on_update_callbacks(model_instance)
    Integration.active.each do |integration|
      Delayed::Job.enqueue(Integrations::OnUpdateCallbacksJob.new(Apartment::Tenant.current, integration.id, model_instance.class.name, model_instance.id)) unless integration.instance_of?(::Quermes)
    end
  end

  def self.on_create_callbacks(model_instance)
    Integration.active.each do |integration|
      Delayed::Job.enqueue(Integrations::OnCreateCallbacksJob.new(Apartment::Tenant.current, integration.id, model_instance.class.name, model_instance.id)) unless integration.instance_of?(::Quermes)
    end
  end

  def self.on_destroy_callbacks(model_instance)
    Integration.active.each do |integration|
      Delayed::Job.enqueue(Integrations::OnDestroyCallbacksJob.new(Apartment::Tenant.current, integration.id, model_instance)) unless integration.instance_of?(::Quermes)
    end
  end

  def self.on_close_workorder_update_callbacks(model_instance)
    Make.active.each do |integration|
      Delayed::Job.enqueue(Integrations::OnCloseWorkorderCallbacksJob.new(Apartment::Tenant.current, integration.id, model_instance.class.name, model_instance.id)) unless integration.instance_of?(::Quermes)
    end
  end

  def execute_view_action(_action_name)
    false
  end

  def self.listed
    ObjectSpace.each_object(Class).select { |klass| klass < self }
  end
end
