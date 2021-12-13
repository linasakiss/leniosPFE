module WorkordersSchedulingHelper
  def required_quantity_to_color(current_quantity, required_quantity, _planned_quantity = 0)
    diff = current_quantity - required_quantity

    return 'bg-red-500' if diff.negative?

    return 'bg-green-500' if diff.positive? || diff.zero?
  end
end
