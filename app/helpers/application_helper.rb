module ApplicationHelper
  def flash_class(level)
    case level
    when 'info' then 'blue-alert'
    when 'notice' then 'green-alert'
    when 'error 'then 'red-alert'
    when 'alert' then 'red-alert'
    end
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

  def bool_to_icon(bool)
    bool ? icon('check') : icon('close')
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
    number_with_delimiter(number, delimiter: ' ').concat(' ').gsub(',0 ', '') if number.present?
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
end
