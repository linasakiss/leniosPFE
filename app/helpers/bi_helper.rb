module BiHelper
  def formatted_number(number)
    number_with_delimiter(number, :delimiter => ' ').concat(' ').gsub(',0 ', '')
  end

  def sum_all_hash_values(hash)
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
end
