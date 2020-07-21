class BiController < BackendController
  layout 'backend'

  before_action :set_since_till_params

  private

  def set_since_till_params
    params[:till] = params[:till].present? ? DateTime.parse(params[:till]).end_of_day : Date.today.end_of_day
    params[:since] = params[:since].present? ? DateTime.parse(params[:since]).beginning_of_day : Date.today.beginning_of_day
  end
end
