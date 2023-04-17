module Timeseries
  class OtCount < InfluxModel
    tags :uuid, :product_id, :machine_id, :counter_type, :processed, :speed, :sensor_id

    measurements :count
    mondatory_attributes :counter_type, :count

    def name
      'ot_count'
    end
  end
end
