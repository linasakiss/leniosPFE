class Quermes < Integration
  store_attributes :connection_paramaters do
    url String, default: ''
    endpoint String, default: ''
    username String, default: ''
    password String, default: ''
  end

  def execute_view_action(action_name, params)
    case action_name
    when 'print_label'
      Integrations::Quermes::Flows::PrintLabel.new(url, endpoint, username, password, params).call
    else
      false
    end
  end
end
