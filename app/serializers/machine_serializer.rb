class MachineSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :reference, :name, :description, :product_name, :user_name, :expiration_date

  has_many :workorders
  has_many :sensors

  def product_name
    object.productions.first&.product&.name
  end

  def user_name
    object.workorders.where(status: 'production').last&.user&.full_name
  end

  def expiration_date
    (Time.zone.now.beginning_of_day + object.productions.last&.product&.expiration_date.to_i.month).strftime('%Y-%m-%d')
  end
end
