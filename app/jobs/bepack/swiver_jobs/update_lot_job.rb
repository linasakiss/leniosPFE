module Bepack
  include Swiver
  class SwiverJobs::UpdateLotJob < ApplicationJob
    queue_as :bepack

    def perform(id)
      company = Company.find(id)
      StripeWrapper::Customers::CreationService.new(company).call
    end
  end
end
