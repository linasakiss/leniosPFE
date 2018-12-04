class DeliveryNote < ApplicationRecord
  belongs_to :company
	belongs_to :warehouse
	belongs_to :order, optional: true
	has_many :transactions

	accepts_nested_attributes_for :transactions
	after_create :assign_number
	after_create :check_date

	validates :number, uniqueness: { scope: :company }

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
		n = company.delivery_notes.order(number: :desc).map(&:number).compact.first
		return 1 if n.nil?
		n + 1
	end
end
