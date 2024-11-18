class NotifyCompanyInfo < ApplicationMailer
  def get_company_infos(data)
    @current_company = data[:current_company]
    @support_email = 'contact@leanios.com'
    @data = data
    mail(
      to: ['nourhene.dhiflaoui@leanios.com', 'mohamed.hajyoussef@leanios.com', 'houssem.benbrahim@leanios.com', 'rached.akrouti@leanios.com'],
      subject: t('.weekly_company_mail')
    )
    Rails.logger.debug "Weekly Mail sent to #{@current_company.name}"
  end
end
