class DeliveryNote < ApplicationRecord
	belongs_to :company
	belongs_to :warehouse
	belongs_to :order
	has_many :transactions

	accepts_nested_attributes_for :transactions
	before_save :assign_number
	after_create :check_date

	def assign_number
	  self.number = find_number
	end

	def beautiful_number
	  number.to_s.rjust(4, '0')
	end

	def check_date
		update(duedate: Time.now) if duedate.nil?
	end

	private

	def find_number
		n = company.delivery_notes.order(number: :desc).first.try(:number)
		return 1 if n.nil?
		n.to_i + 1
	end
end
