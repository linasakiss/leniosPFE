module ApsHelper
  def aps_marker_position
    ((Time.zone.now - Time.zone.now.beginning_of_day) / 3600) * 1.3888889
  end

  def aps_workorder_position(wor)
    wor.set_planned_times unless wor.planned_start_datetime
    ((wor.planned_start_datetime - Time.zone.now.beginning_of_day) / 3600) * 1.3888889
  end

  def aps_workorder_width(wor)
    wor.set_planned_times unless wor.planned_start_datetime && wor.planned_finish_datetime
    ((wor.planned_finish_datetime - wor.planned_start_datetime) / 3600) * 1.3888889
  end
end
