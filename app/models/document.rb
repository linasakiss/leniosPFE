class Document < ApplicationRecord
  belongs_to :document_category
  has_one_attached :file

  validates :title, presence: true
  validates :file, presence: true
  validate :file_type_and_size

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('title ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  private

  def file_type_and_size
    return unless file.attached?

    unless file.content_type.in?(%w[application/pdf application/msword application/vnd.openxmlformats-officedocument.wordprocessingml.document application/vnd.ms-excel application/vnd.openxmlformats-officedocument.spreadsheetml.sheet image/jpeg image/png image/gif])
      errors.add(:file, I18n.t('activerecord.errors.models.document.attributes.file.file_type'))
    end

    return unless file.blob.byte_size > 25.megabytes

    errors.add(:file, I18n.t('activerecord.errors.models.document.attributes.file.too_large'))
  end
end
