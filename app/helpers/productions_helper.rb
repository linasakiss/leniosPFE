module ProductionsHelper
  def float_to_duration(duration)
    return 'N/A' if duration.blank?

    sec = (duration.to_f * 3600).to_i
    min, sec = sec.divmod(60)
    hour, min = min.divmod(60)
    "#{hour}h #{min}m"
  end

  def workorder_status_to_icon(status)
    case status
    when 'pending'
      icon('access_time', 'small')
    when 'production'
      icon('play_arrow', 'small light-green-text')
    when 'stopping'
      icon('stop', 'small red-text')
    end
  end

  def workorder_status_to_color(status)
    case status
    when 'pending'
      'gray'
    when 'production'
      'green'
    when 'stopping', 'paused'
      'red'
    else
      'gray'
    end
  end
end

def workorder_status(workorder)
  'text-gray-600 bg-gray-200 bg-gray-500 text-green-600 bg-green-200 text-red-600 bg-red-200 col-span-1 col-span-2 col-span-3 col-span-4 col-span-5 col-span-6 col-span-7 col-span-8 col-span-9 col-span-10 col-span-11 col-span-12' # rubocop:disable Lint/Void: Literal
  content_tag :span, class: "text-xs font-semibold inline-block py-1 px-2 uppercase rounded-full text-#{workorder_status_to_color(workorder.status)}-600 bg-#{workorder_status_to_color(workorder.status)}-200" do
    workorder.status
  end
end

class Numeric
  def percent_of(total)
    to_f / total.to_f * 100.0
  end

  def percent_change(compared_value)
    return 0 if compared_value.zero? && to_f.zero?
    return 999 if compared_value.zero?

    (((to_f - compared_value.to_f) / compared_value.to_f) * 100).round(1)
  end

  def display_normal
    splitted_number = to_s.split('e-')
    added_value = splitted_number.first.split(/[,.]/).last.to_i.zero? ? 0 : splitted_number.first.split(/[,.]/).last.length
    self <= 0.00008 && positive? ? format("%.#{splitted_number.last.to_i + added_value}f", self) : self
  end
end
