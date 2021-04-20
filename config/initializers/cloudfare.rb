if %w[1 true yes].include? ENV.fetch('CLOUDFLARE_MANAGE_DNS', 'false').to_s.downcase
  Cloudflair.configure do |config|
    config.cloudflare.auth.user_service_key = ENV.fetch('CLOUDFLARE_DNS_TOKEN', '')
  end
end
