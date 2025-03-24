if Rails.env.development?
  Rack::MiniProfiler.config.enabled = true
  Rack::MiniProfiler.config.start_hidden = false
end
