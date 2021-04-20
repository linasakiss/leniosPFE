module PatternChecker
  class BenfordsLaw
    def initialize(numbers_list = [])
      @result = {}
      @numbers_list = numbers_list
    end

    def benfords_hash_raw
      @numbers_list.each do |number|
        @result[number.to_s.first] = 0 if @result[number.to_s.first].blank?
        @result[number.to_s.first] += 1
      end
      @result.sort.to_h
    end

    def benfords_hash_percentage
      total = benfords_hash_raw.values.sum
      return {} if total.zero?

      @result.each do |k, v|
        @result[k] = (v / total.to_f).round(2) * 100
      end
      @result.sort.to_h
    end
  end
end
