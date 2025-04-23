module OrdersHelper
  def component_style(component)
    styles = []
    styles << 'background-color: lightblue' if component[:semi_finished]
    styles << 'font-weight: bold' if component[:semi_finished]
    styles.join('; ')
  end
end
