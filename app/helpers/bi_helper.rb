module BiHelper
  def sum_all_hash_values(hash)
    hash.values.map { |second_hash| second_hash.values.sum }.sum
  end
end