module SmartPlannerHelper
  def machine_available_in(duration, human_readable_duration)
    content_tag :span, class: "text-xs font-light inline-block py-1 px-2 uppercase rounded-full text-white #{available_in_duration_to_class(duration)}" do
      human_readable_duration
    end
  end

  def available_in_duration_to_class(duration)
    return 'bg-gray-400' if duration.is_a?(String)

    case (duration / 60).to_i
    when 0..1440 # Less than one day
      'bg-green-400'
    when 1440..5760 # aprox 5 days
      'bg-yellow-400'
    when 5760..Float::INFINITY # 6 days and up
      'bg-red-400'
    else
      'bg-gray-400'
    end
  end

  def producable_quantity_to_bg_color(max_quantity_now, max_quantity_planned, unavailable_to_produce = false)
    return 'bg-gray-700' if unavailable_to_produce
    return 'bg-red-400' if max_quantity_planned <= 0

    max_quantity_now.positive? ? 'bg-green-400' : 'bg-yellow-400'
  end
end
