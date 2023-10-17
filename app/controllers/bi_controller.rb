class BiController < BackendController
  layout 'backend'

  before_action :check_if_module_blocked
  before_action :intitalize_compare_since_till_params
  before_action :set_since_till_params

  private

  def check_if_module_blocked
    return unless @current_company&.current_active_subscription&.unpaid? && @current_company&.current_active_subscription&.remaining_days_until_bi_blockage&.negative?

    redirect_back(fallback_location: root_path, alert: 'Permission denied! Payment Problem')
  end

  def set_since_till_params
    params[:till] = if params[:current]
                      Time.zone.today.end_of_day
                    else
                      params[:till].present? ? parse_till_params(:till) : Time.zone.today.end_of_day
                    end
    params[:since] = params[:since].present? ? parse_since_params(:since) : Time.zone.today.beginning_of_month
  end

  def intitalize_compare_since_till_params
    params[:compared_since].blank? ? params.delete(:compared_since) : parse_since_params(:compared_since)
    params[:compared_till].blank? ? params.delete(:compared_till) : parse_till_params(:compared_till)
  end

  def parse_since_params(key)
    params[key] = Time.zone.parse(params[key]).beginning_of_day
  end

  def parse_till_params(key)
    params[key] = Time.zone.parse(params[key]).end_of_day
  end
end
