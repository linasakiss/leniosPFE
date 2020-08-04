module BiHelper
  def sum_all_hash_values(hash)
    hash.values.map { |second_hash| second_hash.values.sum }.sum
  end
  def hash_to_percentage(hash)
    hash.map {|k,v|
      k = k,
      v = (v /hash.values.sum)*100
    }
  end
end