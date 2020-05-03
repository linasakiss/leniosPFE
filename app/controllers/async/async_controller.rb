module Async
  class AsyncController < BackendController
    def call
      prefix_method = request.env['PATH_INFO'].gsub("/async/", '').split('/')
      prefix = prefix_method[0..-2].map(&:camelcase)
      action_method = prefix_method.last
      "#{prefix.join('::')}::Controller".constantize.public_send(action_method, self)
      render partial: "async/#{prefix.map(&:underscore).join('/')}/#{action_method}", layout: false
    end     
  end
end