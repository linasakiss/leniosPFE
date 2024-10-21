class QualityCheck < ApplicationRecord
  belongs_to :checkable, polymorphic: true, inverse_of: :quality_checks
  belongs_to :quality_defect
  belongs_to :operation, optional: true
  belongs_to :product
  belongs_to :machine, optional: true
  belongs_to :user
  belongs_to :production, optional: true

  enum control_types: { auto_control: 0, quality_agent: 1 }

  def self.filtred_params(params)
    result = self

    result = result.where('quality_checks.created_at >= ?', params[:since]) if params[:since]
    result = result.where('quality_checks.created_at <= ?', params[:till]) if params[:till]

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result = result.where(machine_id: params[:machine_id]) if params[:machine_id]

    result = result.where(product_id: params[:product_id]) if params[:product_id]

    result = result.where(control_type: params[:control_type]) if params[:control_type]

    result
  end
end
