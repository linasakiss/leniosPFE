module PortalCore
  module PortalHelper
    def portal_link(portal)
      portal_frontend_url(supplier_subdomain: portal.supplier.subdomain, subdomain: portal.customer.subdomain) if portal.supplier&.subdomain && portal.customer&.subdomain
    end

    def portal_external_image(portal, img)
      return rails_blob_url(img).gsub(portal.customer.subdomain, portal.supplier.subdomain) if img.attached?

      image_path('portal_core/not-found.png')
    end

    def portal_order_status_icon(status)
      case status
      when 'draft'
        content_tag :span, icon('insert_drive_file'), class: 'tooltipped yellow darken-2', "data-position": 'bottom', "data-tooltip": status
      when 'submitted'
        content_tag :span, icon('send'), class: 'tooltipped light-blue-text', "data-position": 'bottom', "data-tooltip": status
      when 'confirmed'
        content_tag :span, icon('done_all'), class: 'tooltipped light-green-text', "data-position": 'bottom', "data-tooltip": status
      when 'received'
        content_tag :span, icon('local_shipping'), class: 'tooltipped green-text', "data-position": 'bottom', "data-tooltip": status
      end
    end

    def portal_user_status(status)
      case status
      when 'invited'
        content_tag :span, '', class: 'new badge grey', style: 'display: inherit;', 'data-badge-caption': t("activerecord.attributes.portal_user.status.#{status}")
      when 'accepted'
        content_tag :span, '', class: 'new badge green', style: 'display: inherit;', 'data-badge-caption': t("activerecord.attributes.portal_user.status.#{status}")
      end
    end
  end
end
