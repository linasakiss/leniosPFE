module Timeseries
  class OtCount < InfluxModel
    tags :uuid, :product_id, :machine_id, :counter_type, :processed, :speed

    measurements :count
    mondatory_attributes :machine_id, :counter_type, :count

    def name
      'ot_count'
    end
  end
end
