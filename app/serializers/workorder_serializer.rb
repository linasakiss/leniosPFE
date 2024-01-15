class WorkorderSerializer < ActiveModel::Serializer
  attributes :id, :product_name, :product_ref, :number, :user_id, :machine_ref, :quantity, :status, :planned_finish_datetime, :produced_quantity, :name, :order_ref, :duedate, :reference, :conforming_consumed_article, :operating_time

  has_many :wastes, serializer: WasteSerializer
  has_many :downtimes, serializer: DowntimeSerializer

  def product_name
    object.product.name
  end

  def product_ref
    object.product.reference
  end

  def name
    object.name || object.order&.note
  end

  def order_ref
    object.order&.reference
  end

  def machine_ref
    object.machine&.reference
  end

  def order_number
    object.order&.number
  end

  def conforming_consumed_article
    return unless instance_options[:template]&.to_sym == :show

    object.consumed_articles_without_waste
  end

  def wastes
    return unless instance_options[:template]&.to_sym == :show

    object.productions.map(&:wastes).flatten
  end

  def operating_time
    return unless instance_options[:template]&.to_sym == :show

    object.productions.map do |production|
      [user_name: production.user.full_name, duration: production.duration, machine: production.machine.name, labor_time: production.labor_time]
    end.flatten
  end

  def downtimes
    return unless instance_options[:template]&.to_sym == :show

    object.productions.map(&:downtimes).flatten
  end
end
