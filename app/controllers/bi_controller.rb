class BiController < BackendController
  layout 'backend'

  before_action :intitalize_compare_since_till_params
  before_action :set_since_till_params

  private

  def set_since_till_params
    params[:till] = params[:till].present? ? DateTime.parse(params[:till]).end_of_day : Time.zone.today.end_of_day
    params[:since] = params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : Time.zone.today.beginning_of_day
  end

  def intitalize_compare_since_till_params
    params[:compared_since].blank? ? params.delete(:compared_since) : parse_date_param(:compared_since)
    params[:compared_till].blank? ? params.delete(:compared_till) : parse_date_param(:compared_till)
  end

  def parse_date_param(key)
    params[key] = DateTime.parse(params[key]).beginning_of_day
  end
end
