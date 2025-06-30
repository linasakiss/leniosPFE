class NotifyCompanyInfo < ApplicationMailer
  def get_company_infos(data)
    @current_company = Company.find(data[:current_company].id)
    @support_email = 'contact@leanios.com'
    @data = data
    @emails = @current_company.user_email.reject(&:blank?)
    mail(
      to: @emails,
      subject: t('.weekly_company_mail')
    )
    Rails.logger.debug "Weekly Mail sent to #{@current_company.name}"
  end
end
