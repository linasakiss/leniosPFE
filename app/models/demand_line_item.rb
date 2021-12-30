class DemandLineItem < ApplicationRecord
  belongs_to :product
  belongs_to :order, optional: true

  scope :internal, -> { where(order: nil) }
  scope :internal_open, -> { internal.where('duedate > ? OR status = ?', Time.zone.today, 0) }

  enum status: { open: 0, closed: 1 }

  def self.records_grouped_by_calander_week(field = 'created_at')
    all.each_with_object({}) do |line_item, hash|
      week_nbr = line_item.send(field).strftime('%U').to_i.zero? ? 52 : line_item.send(field).strftime('%U').to_i
      hash[week_nbr] = [] unless hash[line_item.send(field).strftime('%U').to_i]
      hash[week_nbr] << line_item
    end
  end

  def duedate_week_number
    duedate.strftime('%U').to_i.zero? ? 52 : duedate.strftime('%U').to_i
  end
end
