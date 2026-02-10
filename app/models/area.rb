class Area < ApplicationRecord
  include RailsSortable::Model
  include Storext.model
  set_sortable :sort, without_updating_timestamps: true
  store :settings, coder: JSON
  has_many :machines, dependent: :nullify
  has_many :area_downtime_categories, dependent: :nullify
  has_many :downtime_categories, through: :area_downtime_categories
  has_many :teams, dependent: :nullify

  validates :name, presence: true
  after_initialize :add_accessors_for_content_attributes

  def custom_properties_for_production
    CustomProperty.where(related_model: 'Production').pluck(:internal_name)
  end

  def self.attributes
    custom_properties_for_production
  end

  def add_accessors_for_content_attributes
    custom_properties_for_production.each do |attr_name|
      singleton_class.class_eval do
        store_accessor :settings, attr_name
      end
    end
  end

  store_attributes :settings do
    reports_production_unit_weight Boolean, default: true
    reports_production_total_weight Boolean, default: true
    reports_production_labor_time Boolean, default: true
    reports_production_consumed_articles Boolean, default: true
    reports_production_global_waste Boolean, default: true
    reports_production_non_conformity_quantity Boolean, default: true
    reports_production_non_conformity_weight Boolean, default: true
    reports_production_quantity Boolean, default: true
  end

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.where('areas.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?
    result
  end
end
