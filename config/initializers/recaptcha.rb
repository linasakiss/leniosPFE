Recaptcha.configure do |config|
  config.site_key = ENV.fetch('GOOGLE_RECAPTCHA_SITE_KEY', nil)
  config.secret_key = ENV.fetch('GOOGLE_RECAPTCHA_SECRET_KEY', nil)
end
