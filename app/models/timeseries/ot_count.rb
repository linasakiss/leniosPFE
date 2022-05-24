module Timeseries
  class OtCount < InfluxModel
    tags :uuid, :product_id, :machine_id, :counter_type
    measurements :count
    validates_presence_of :machine_id, :counter_type, :count

    def name
      'ot_count'
    end
  end
end
