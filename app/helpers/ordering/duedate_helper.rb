module Ordering::DuedateHelper
  def duedate_to_color(duedate)
    case (duedate.to_date - Date.today).to_i
    when -30000000..3
      'red accent-2'
    when 4, 5, 6
      'amber accent-2'
    else
      'light-green'
    end
  end
end
