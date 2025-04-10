module WorkordersHelper
  def status_badge(status)
    color_class = case status
                  when 'pending' then 'bg-orange-500'
                  when 'production' then 'bg-blue-500'
                  when 'completed' then 'bg-green-500'
                  else 'bg-gray-500'
                  end

    content_tag :span,
                status.capitalize,
                class: "inline-block text-xs rounded-xl px-3 py-1 text-white #{color_class}"
  end
end
