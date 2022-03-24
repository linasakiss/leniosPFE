module ApiHelpers
  def api_json_fixture(file_name)
    ERB.new(file_fixture("api/#{file_name}.json.erb").read.squish.delete(' ')).result(binding)
  end
end
