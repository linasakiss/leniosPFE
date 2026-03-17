module ApplicationHelper
  def flash_class(level)
    levels = {
      'info' => 'blue-alert',
      'notice' => 'green-alert',
      'error' => 'red-alert',
      'alert' => 'red-alert'
    }
    levels[level]
  end

  def bc_link(name, link = nil)
    if link
      link_to link, class: 'breadcrumb' do
        name
      end
    else
      content_tag :span, class: 'breadcrumb', itemprop: 'title' do
        name
      end
    end
  end

  def switch_checked?(status)
    case status
    when true, 'true', 'TRUE', 'True', 1, '1', 'active'
      true
    else
      false
    end
  end

  def integration_status_badge(status)
    case status
    when 'active'
      content_tag :span, status, class: 'bg-green-100 text-green-800 text-sm font-medium mr-2 my-4 px-2.5 py-1 rounded dark:bg-green-200 dark:text-green-900'
    else
      content_tag :span, 'inactive', class: 'bg-gray-100 text-gray-800 text-sm font-medium mr-2 my-4 px-2.5 py-1 rounded dark:bg-gray-700 dark:text-gray-300'
    end
  end

  def bool_to_icon(bool)
    if bool.is_a?(TrueClass) || bool.is_a?(FalseClass)
      bool ? icon('check') : icon('close')
    else
      bool == '1' ? icon('check') : icon('close')
    end
  end

  def user_avatar(user)
    if user.avatar.attached?
      url_for user.avatar
    else
      image_url('profile.png')
    end
  end

  def adminuser_avatar(adminuser)
    if adminuser.avatar.attached?
      url_for adminuser.avatar
    else
      image_url('profile.png')
    end
  end

  def product_picture(product)
    if product.picture.attached?
      url_for product.picture
    else
      image_path('portal_core/not-found.png')
    end
  end

  def company_logo(company)
    if company.logo.attached?
      url_for company.logo
    else
      image_url('default-logo.png')
    end
  end

  def formatted_number(number)
    return if number.blank?

    formatted = number_with_delimiter(number.round(5), delimiter: ' ')
    cleaned = formatted.gsub(/([,.])0+$/, '')
    parts = cleaned.split(' ')
    safe_join(parts, "\u00A0")
  end

  def greatest_of_array?(array, element)
    return true if element == array.max

    false
  end

  def greatest_to_color(array, element)
    'red-text' if greatest_of_array?(array, element)
  end

  def smallest_of_array?(array, element)
    return true if element == array.min

    false
  end

  def smallest_to_color(array, element)
    'green-text accent-3' if smallest_of_array?(array, element)
  end

  def format_hours_and_minutes(hours)
    return '–' if hours.nil?

    total_minutes = (hours.to_f * 60).round
    h = total_minutes / 60
    m = total_minutes % 60

    "#{h} h #{m}"
  end

  def format_alert_duration(days)
    return 'N/A' if days.blank? || days.zero?

    "#{days} days"
  end

  def alert_duration_days(transaction)
    return 'N/A' if transaction.next_quality_check_date.blank?

    days_diff = (Time.current.to_date - transaction.next_quality_check_date.to_date).to_i
    color_class = days_diff.negative? ? 'text-green-500' : 'text-red-500'
    sign = days_diff.negative? ? '' : '+'

    content_tag(:span, "#{sign}#{days_diff} days", class: color_class)
  end

  def parse_jsonb(val)
    res = val
    3.times { res = JSON.parse(res) rescue res if res.is_a?(String) }
    res.is_a?(Hash) ? res : {}
  end

  def extract_changes(version, jsonb_attributes)
    return [] if version.object_changes.blank?

    changes = JSON.parse(version.object_changes)
    changes.except('updated_at').flat_map do |attribute, values|
      if jsonb_attributes.include?(attribute)
        old_v = parse_jsonb(values[0])
        new_v = parse_jsonb(values[1])

        (old_v.keys | new_v.keys).map do |key|
          next if old_v[key] == new_v[key]

          {
            label: key.humanize,
            from: old_v[key],
            to: new_v[key]
          }
        end.compact
      else
        next if values[0] == values[1]

        [{
          label: attribute.humanize,
          from: values[0],
          to: values[1]
        }]
      end
    end
  end
end
