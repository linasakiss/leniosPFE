class ApplicationService < ActionService::Base
  def self.call(*args, &block)
    new(*args, &block).call
  end
end
