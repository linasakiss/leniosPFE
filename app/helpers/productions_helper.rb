module ProductionsHelper
	def float_to_string(id)
		production = Production.find(id)
		sec = (production.duration.to_f * 3600).to_i
		min, sec = sec.divmod(60)
		hour, min = min.divmod(60)
		"#{hour}h #{min}m"
	end
end

class Numeric
  def percent_of(total)
    to_f / total.to_f * 100.0
  end
end
