module ApplicationHelper
    def flash_class(level)
        case level
            when 'notice' then "light-blue lighten-2"
            when 'success' then "light-green accent-2"
            when 'error 'then "red accent-2"
            when 'alert' then "red accent-1"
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

    def icon(name)
        content_tag :i, class: 'material-icons' do
            name
        end
    end
end
