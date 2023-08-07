class GenerateQr < ApplicationService
  attr_reader :batch

  def initialize(batch)
    super()
    @batch = batch
  end
  require 'rqrcode'

  def call
    qrcode = RQRCode::QRCode.new(@batch.details.to_s)

    png = qrcode.as_png(
      bit_depth: 1,
      border_modules: 4,
      color_mode: ChunkyPNG::COLOR_GRAYSCALE,
      color: 'black',
      file: nil,
      fill: 'white',
      module_px_size: 6,
      resize_exactly_to: false,
      resize_gte_to: false,
      size: 120
    )

    image_name = SecureRandom.hex

    IO.binwrite("tmp/#{image_name}.png", png.to_s)

    blob = ActiveStorage::Blob.create_after_upload!(
      io: File.open("tmp/#{image_name}.png"),
      filename: image_name,
      content_type: 'png'
    )

    @batch.qr_code.attach(blob)
  end
end
