module ProductionsHelper
  def float_to_duration(duration)
    return "N/A" if duration.blank?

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
end

class Numeric
  def percent_of(total)
    to_f / total.to_f * 100.0
  end

  def display_normal
    splitted_number = to_s.split("e-")
    added_value = splitted_number.first.split(/[,.]/).last.to_i.zero? ? 0 : splitted_number.first.split(/[,.]/).last.length
    self <= 0.00008 ? format("%.#{splitted_number.last.to_i + added_value}f", self) : self
  end
end
