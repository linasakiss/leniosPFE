class Operation < ApplicationRecord
  belongs_to :product
  has_many :operations_machines, dependent: :destroy

  validates :name, presence: true

  accepts_nested_attributes_for :operations_machines, reject_if: :all_blank, allow_destroy: true

  enum operation_type: { associative: 0, dissociative: 1 }

  def find_operation_machine(machine = nil)
    machine ? operations_machines.find_by(machine: machine) : operations_machines.first
  end
end
