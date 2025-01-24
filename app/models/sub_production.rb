class SubProduction < ApplicationRecord
  belongs_to :production
  belongs_to :product
  belongs_to :workorder, optional: true

  after_save  :calculate_workorder_produced_quantity,
              :caluclate_defective_quantity

  def duration
    production.duration / production.sub_productions.count
  end

  def calculate_workorder_produced_quantity
    return unless workorder

    return unless product_id

    total_produced_quantity = workorder.sub_productions.where(product_id: product_id).sum(:quantity)
    if total_produced_quantity >= workorder.quantity
      workorder.update_columns(machine_id: nil, status: 4, produced_quantity: total_produced_quantity)
    else
      workorder.update_column(:produced_quantity, total_produced_quantity)
      workorder.update_columns(machine_id: machine_id, status: 0) if workorder.status == 'completed'
    end
  end

  def caluclate_defective_quantity
    total_defective_quantity = production.sub_productions.sum(:defective_quantity)
    production.update_column(:defective_quantity, total_defective_quantity)
  end

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    if params[:since] || params[:till]
      company = Company.find_by(subdomain: Apartment::Tenant.current)

      result = result.joins(:production).where('productions.date > ?', params[:since] + company.working_day_hours_shifting.hours) if params[:since]

      result = result.joins(:production).where('productions.date <= ?', params[:till] + 0.000000001.seconds + company.working_day_hours_shifting.hours) if params[:till]
    end

    result = result.where(id: params[:id]) if params[:id]

    result = result.joins(:production).where(productions: { user_id: params[:user_id] }) if params[:user_id]

    result = result.joins(:production).where(productions: { machine_id: params[:machine_id] }) if params[:machine_id]

    result = result.joins(:production).where(productions: { name: params[:product_name] }) if params[:product_name]

    result = result.joins(:production).where(productions: { machine_name: params[:machine_name] }) if params[:machine_name]

    result = result.joins(:production).where(productions: { product_id: params[:product_id] }) if params[:product_id]

    result = result.joins(:production).where(productions: { workorder_id: params[:workorder_id] }) if params[:workorder_id]

    result = result.joins(:production).where(productions: { status: params[:status] }) if params[:status]

    result = result.joins(:production).where(productions: { shift_id: params[:shift_id] }) if params[:shift_id]

    result
  end
end
