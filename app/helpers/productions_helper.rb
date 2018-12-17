module ProductionsHelper
end

class Numeric
  def percent_of(total)
    to_f / total.to_f * 100.0
  end
end
