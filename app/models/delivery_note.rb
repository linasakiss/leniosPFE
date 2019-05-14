class DeliveryNote < ApplicationRecord
	include WithUUID

	belongs_to :company, optional: true
	belongs_to :warehouse
	belongs_to :order, optional: true
	has_many :transactions

	accepts_nested_attributes_for :transactions

	validates :number, uniqueness: true

	after_commit :check_date, on: :create
	after_commit :assign_number, on: :create

	def assign_number
		self.number = self.class.find_number if number.blank?
	end

	def beautiful_number
		number.to_s.rjust(4, '0')
	end

	def check_date
		update(duedate: Time.zone.now) if duedate.nil?
	end

	def duedate
		super&.strftime('%d %b, %Y')
	end

	def self.find_number
		n = DeliveryNote.order(number: :desc).map(&:number).compact.first
		return 1 if n.blank?
		n + 1
	end
end
