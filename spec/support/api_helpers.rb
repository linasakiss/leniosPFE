module ApiHelpers
  def api_json_fixture(file_name)
    file = file_fixture("api/#{file_name}.json.erb").read
    erb = ERB.new(file).result(binding)
    JSON.parse(erb)
  end
end
