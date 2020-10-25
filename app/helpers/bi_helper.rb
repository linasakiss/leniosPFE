module BiHelper

  def formatted_number(number)
    number_with_delimiter(number, :delimiter => ' ')
  end

  def sum_all_hash_values(hash)
    hash.values.map { |second_hash| second_hash.values.sum }.sum
  end

  def hash_to_percentage(hash)
    hash.map do |k,v|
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
end