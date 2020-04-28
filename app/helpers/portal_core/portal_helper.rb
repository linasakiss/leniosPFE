module PortalCore
  module PortalHelper
    def portal_link(portal)
      portal_frontend_url(supplier_subdomain: portal.supplier.subdomain, subdomain: portal.customer.subdomain)
    end

    def portal_external_image(portal, img)
      return rails_blob_url(img).gsub(portal.customer.subdomain, portal.supplier.subdomain) if img.attached?
      image_path('portal_core/not-found.png')
    end

    def portal_order_status_icon(status)
      case status
      when 'draft'
        link_to icon('insert_drive_file'), '#', class: 'btn-floating tooltipped yellow darken-2', "data-position": "bottom", "data-tooltip": status
    	when 'submitted'
    		link_to icon('send'), '#', class: 'btn-floating tooltipped light-blue', "data-position": "bottom", "data-tooltip": status
		  when 'confirmed'
        link_to icon('done_all'), '#', class: 'btn-floating tooltipped light-green', "data-position": "bottom", "data-tooltip": status
      when 'received'
        link_to icon('local_shipping'), '#', class: 'btn-floating tooltipped green', "data-position": "bottom", "data-tooltip": status
    	end
    end
  end
end
