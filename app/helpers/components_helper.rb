module ComponentsHelper
  def component(name, *options, &block)
    render("components/#{name}", *options, &block)
  end

  def icon(name, add_class = '')
    content_tag :i, class: "material-icons #{add_class}" do
      name
    end
  end
end
