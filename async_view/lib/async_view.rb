require "async_view/version"
require "async_view/routes_mapper"
require_relative "../app/helpers/async_helper"

module AsyncView
  class Error < StandardError; end
  
  class Engine < ::Rails::Engine
  end

  ActionView::Base.include ::AsyncHelper
  
  autoload :Action,  'async_view/action'
end

