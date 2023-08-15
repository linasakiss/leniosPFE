require 'barby'
require 'barby/barcode/code_128'
require 'barby/outputter/ascii_outputter'
require 'barby/outputter/png_outputter'

class GenerateBarcodeBatchGroup < ApplicationService
  attr_reader :batch_group

  def initialize(batch_group)
    super()
    @batch_group = batch_group
  end

  def call
    barcode = Barby::Code128B.new(batch_group.number)

    png = Barby::PngOutputter.new(barcode).to_png

    image_name = SecureRandom.hex

    IO.binwrite("tmp/#{image_name}.png", png.to_s)

    bolb = ActiveStorage::Blob.create_after_upload!(
      io: File.open("tmp/#{image_name}.png"),
      filename: image_name,
      content_type: 'png'
    )

    @batch_group.barcode.attach(bolb)
  end
end
