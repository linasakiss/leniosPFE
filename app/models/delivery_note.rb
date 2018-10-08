class DeliveryNote < ApplicationRecord
	belongs_to :order
	belongs_to :company
	belongs_to :warehouse
	has_many :transactions

	accepts_nested_attributes_for :transactions
	before_create :assign_number

	def assign_number
    self.number = if company.delivery_notes.order(id: :asc).last.number.nil?
               1
             else
               company.delivery_notes.order(id: :asc).last.number + 1
             end
  end

  def beautiful_number
    number.to_s.rjust(4, '0')
  end
end
