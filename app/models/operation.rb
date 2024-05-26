class Operation < ApplicationRecord
  belongs_to :product
  belongs_to :bom, optional: true
  has_many :operations_machines, dependent: :destroy
  has_many :machines, through: :operations_machines
  has_many :operation_quality_controls, dependent: :destroy
  has_many :quality_checks, dependent: :destroy
  has_one_attached :document

  validates :name, presence: true

  accepts_nested_attributes_for :operations_machines, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :operation_quality_controls, reject_if: :all_blank, allow_destroy: true

  after_commit :reorder_operations, on: %i[create update]

  after_commit :on_create_integrations_callbacks, on: [:create]
  after_commit :on_update_integrations_callbacks, on: [:update]

  enum operation_type: { associative: 0, dissociative: 1, quality_control: 2 }
  enum control_types: { auto_control: 0, quality_agent: 1 }

  def find_operation_machine(machine = nil)
    machine ? operations_machines.where(machine: machine)&.first : operations_machines.first
  end

  def all_paths_durations(quantity)
    operations_machines.map do |operation_machine|
      { machine: operation_machine.machine, duration: operation_machine.estimated_duration(quantity) }
    end
  end

  def operations_machines_durations(quantity)
    operations_machines.map do |op_mc|
      op_mc.estimated_duration(quantity)
    end
  end

  def best_path(quantity)
    all_paths_durations(quantity).min_by(:duration)
  end

  def reorder_operations
    return unless saved_changes.include?(:step)

    bom.operations.where(product_id: product.id).where('step >= ?', step).where.not(id: id).find_each do |op|
      op.update_column(:step, op.step + 1)
    end
  end

  def first?
    bom.operations.maximum(:step) == step
  end

  def last?
    step.zero?
  end

  def on_update_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists?

    Integration.on_create_callbacks(self)
  end
end
