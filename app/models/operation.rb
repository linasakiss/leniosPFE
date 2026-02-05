class Operation < ApplicationRecord
  include Storext.model
  store :settings, coder: JSON

  belongs_to :product
  belongs_to :bom, optional: true
  belongs_to :production_operation, class_name: 'Operation', optional: true
  belongs_to :quality_operation, class_name: 'Operation', optional: true
  has_many :operations_machines, dependent: :destroy
  has_many :machines, through: :operations_machines
  has_many :operation_quality_controls, dependent: :destroy
  has_many :quality_checks, dependent: :destroy
  has_many :productions, dependent: :nullify
  has_many :operation_associations, dependent: :destroy
  has_one_attached :document

  validates :name, presence: true

  accepts_nested_attributes_for :operations_machines, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :operation_quality_controls, reject_if: :all_blank, allow_destroy: true

  scope :quality_control_operations, -> { where(operation_type: 'quality_control') }
  scope :production_operations, -> { where.not(operation_type: 'quality_control') }

  before_destroy :handle_destroy
  after_commit :update_operation_associations, on: [:create]
  after_commit :reorder_operations, on: %i[create update]
  after_commit :reorder_operations_on_destroy, on: :destroy

  after_commit :on_create_integrations_callbacks, on: [:create]
  after_commit :on_update_integrations_callbacks, on: [:update]

  enum operation_type: { associative: 0, dissociative: 1, quality_control: 2 }
  enum control_types: { auto_control: 0, quality_agent: 1 }

  store_attributes :settings do
    custom_properties Array, default: []
  end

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

  def reorder_operations_on_destroy
    bom.operations.where(product_id: product.id).where('step >= ?', step).find_each do |op|
      op.update_column(:step, op.step - 1)
    end
  end

  def first?(scope: nil)
    relation = scope || bom.operations
    relation.maximum(:step) == step
  end

  def last?(scope: nil)
    relation = scope || bom.operations
    relation.minimum(:step) == step
  end

  def neighbor_operations
    if bom.operations&.production_operations&.count&. > 3
      bom.operations&.production_operations&.where(step: (step - 2..step + 1))
    else
      bom.operations&.production_operations
    end
  end

  def next_operation
    bom.operations.production_operations.where(product_id: product_id).where(step: step - 1).first
  end

  def previous_operation
    bom.operations.production_operations.where(product_id: product_id).where(step: step + 1).first
  end

  def on_update_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.any? || Serverless.active.exists?

    Integration.on_create_callbacks(self)
  end

  def previous_operation_total_quantity(workorder)
    first?(scope: Operation.production_operations) ? workorder.quantity : workorder.productions.where(operation: previous_operation).sum(:quantity)
  end

  def operation_total_quantity(workorder)
    workorder.productions.where(operation: self).sum(:quantity)
  end

  def non_conforming_quantity(workorder)
    workorder.productions.where(operation: self).sum(:defective_quantity)
  end

  private

  def control_quality_operation?
    operation_type == 'quality_control'
  end

  def update_operation_associations
    if control_quality_operation?
      set_quality_operation_id
      update_association_operation
    else
      next_quality_control_operation = bom.operations.where(product_id: product_id).where(operation_type: 'quality_control').where(step: step + 1).last
      if next_quality_control_operation
        update(production_quality_id: next_quality_control_operation.id)
        next_quality_control_operation.update(production_operation_id: id)
      end

      previous_non_quality_operation = bom.operations.where(product_id: product_id)
                                          .where.not(operation_type: 'quality_control')
                                          .where(step: step - 1).last
      previous_non_quality_operation&.update_columns(production_quality_id: nil)
    end
  end

  def set_quality_operation_id
    return unless step.positive?

    last_association_operation = bom.operations.where(product_id: product_id)
                                    .where.not(operation_type: 'quality_control')
                                    .where(step: step - 1).last

    return unless last_association_operation

    update(production_operation_id: last_association_operation.id)
  end

  def update_association_operation
    return unless production_operation

    production_operation.update(production_quality_id: id)
  end

  def handle_destroy
    if control_quality_operation?
      handle_quality_control_operation_destroy
    elsif operation_type != 'quality_control' && !production_quality_id.nil?
      handle_non_quality_control_operation_destroy
      handle_current_operation_destroy
    else
      handle_current_operation_destroy
    end
  end

  def handle_quality_control_operation_destroy
    return unless production_operation

    production_operation.update(production_quality_id: nil)
  end

  def handle_non_quality_control_operation_destroy
    quality_control_operation = bom.operations.find_by(id: production_quality_id)
    quality_control_operation.update_columns(production_operation_id: nil)
    update(production_quality_id: nil)
    quality_control_operation&.destroy
  end

  def handle_current_operation_destroy
    Workorder.all.find_each { |wo| wo.update_column(:data, wo.data.merge(current_operation_id: nil)) if wo.current_operation_id == id }
  end
end
