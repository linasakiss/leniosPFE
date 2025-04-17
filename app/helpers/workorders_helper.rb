module WorkordersHelper
  def status_badge(status)
    color_class = case status
                  when 'pending'     then 'bg-orange-500'
                  when 'production'  then 'bg-blue-500'
                  when 'stopping'    then 'bg-yellow-500'
                  when 'paused'      then 'bg-purple-500'
                  when 'completed'   then 'bg-green-500'
                  else 'bg-gray-500'
                  end

    translated_status = I18n.t("activerecord.attributes.workorder.type_status.#{status}", default: status.humanize)

    content_tag :span,
                translated_status,
                class: "inline-block text-xs rounded-xl px-3 py-1 text-white #{color_class}"
  end
end
