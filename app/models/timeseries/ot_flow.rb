module Timeseries
  class OtFlow < InfluxModel
    tags :id, :processed, :t

    measurements :v
    mondatory_attributes :id, :v, :t

    def name
      'ot_flow'
    end
  end
end
