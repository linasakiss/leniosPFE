class Bom < ApplicationRecord
  has_many :associations, dependent: :destroy
  has_many :productions, dependent: :nullify
  belongs_to :product
  has_many :operations, -> { order 'step asc' }, dependent: :destroy, inverse_of: :bom

  after_commit :on_create_integrations_callbacks, on: [:create]
  # after_commit :on_update_integrations_callbacks, on: [:update]

  validates :name, presence: true
  scope :undeleted_bom, -> { where(deleted: false) }
  scope :deleted_bom, -> { where(deleted: true) }
  scope :default_bom, -> { where(deleted: false, status: 2) }
  scope :active_bom, -> { where(deleted: false, status: [1, 2]) }

  enum status: { draft: 0, active: 1, active_default: 2 }

  # Unused until now; the `clone_bom` method is defined in the Product model
  def clone_bom(old_bom)
    old_bom.associations.each do |association|
      associations.create(association.except('id', 'created_at', 'updated_at', 'final_product_id', 'bom_id'))
    end

    old_bom.operations.each do |operation|
      operations.create!(operation.attributes.except('id', 'updated_at', 'product_id', 'created_at', 'bom_id')).tap do |op|
        operation.operations_machines.each do |operationmachine|
          op.operations_machines.create!(operationmachine.attributes.except('id', 'created_at', 'updated_at', 'operation_id'))
        end
      end
    end
  end

  def on_update_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists? || !draft?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_create_callbacks(self)
  end

  def soft_delete
    update(deleted: true)
    update(name: "#{name} (#{I18n.t('activerecord.attributes.bom.bom_deleted')})")
  end

  def default_operation
    operations.first
  end
end
