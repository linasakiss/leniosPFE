module BiHelper
  def sum_all_hash_values(hash)
    return nil if hash.blank?

    hash.values.map { |second_hash| second_hash.values.sum }.sum
  end

  def hash_to_percentage(hash)
    hash.map do |k, v|
      k = k,
          v = (v / hash.values.sum) * 100
    end
  end

  def nested_hash_to_percentage(hash)
    hash.map do |k, v|
      k = k,
          v = (v.values.sum / (sum_all_hash_values(hash).nonzero? || 1)) * 100
    end
  end

  def float_to_human_readable_duration(duration_float)
    hours = duration_float.floor
    minutes = ("0.#{duration_float.to_s.split(/[.,]/).last}"&.to_f * 60).round
    "#{hours} h #{minutes} m"
  end

  def bi_compare(value, compared_value = nil, options = {})
    return float_to_human_readable_duration(value) if (compared_value.nil? || compared_value.zero?) && options[:duration]
    return formatted_number(value) if compared_value.nil? || compared_value.zero?

    content_tag :div, class: 'compared-numbers' do
      concat options[:duration] ? float_to_human_readable_duration(value) : formatted_number(value)
      concat bi_percentage_change(value.percent_change(compared_value), invert_colors: options[:invert_colors])
      concat tag(:br)
      concat bi_raw_change(value, compared_value, invert_colors: options[:invert_colors], duration: options[:duration])
    end
  end

  def bi_percentage_change(value, invert_colors: false)
    color = value.positive? ? 'green' : 'red' unless invert_colors
    color = value.positive? ? 'red' : 'green' if invert_colors

    content_tag :span, class: ['percentage', color] do
      concat " #{value}% "
    end
  end

  def raw_percentage_change(value, compared_value, invert_colors: false)
    change = value.percent_change(compared_value)
    color = change.positive? ? 'text-green-500' : 'text-red-500' unless invert_colors
    color = change.positive? ? 'text-red-500' : 'text-green-500' if invert_colors

    content_tag :span, class: [color] do
      concat "#{change} %"
    end
  end

  def bi_raw_change(value, compared_value, options = {})
    raw_change = value - compared_value
    formatted_raw_change = options[:duration] ? float_to_human_readable_duration(raw_change) : formatted_number(raw_change)

    content_tag :small do
      concat options[:duration] ? float_to_human_readable_duration(compared_value) : formatted_number(compared_value)
      concat content_tag :span, " (#{'+ ' if raw_change.positive?}#{formatted_raw_change})", class: 'grey-text'
    end
  end

  def goals_monthly_marker
    Time.zone.now.day / ((Time.zone.now.end_of_month - Time.zone.now.beginning_of_month) / 1.day) * 100
  end

  def cummulative_monthly_goals_marker
    Time.zone.now.yday / ((Time.zone.now.end_of_month - Time.zone.now.beginning_of_year) / 1.day) * 100
  end

  def chart_file_name
    "#{action_name} - #{l(params[:since], format: :default)} - #{l(params[:till], format: :default)}.png"
  end

  def treshold_gradiant(value, tresholds = {})
    return 'bg-gradient-to-r from-red-500 to-amber-500' if value.to_f < (tresholds.to_h&.fetch(:bad, 80.0))
    return 'bg-gradient-to-r from-lime-300 to-green-500' if value.to_f >= (tresholds.to_h&.fetch(:good, 98.0))
    return 'bg-gradient-to-r from-yellow-400 to-lime-300' if value.to_f >= (tresholds.to_h&.fetch(:medium, 80.0))

    'bg-gradient-to-r from-cyan-400 to-blue-500'
  end
end
