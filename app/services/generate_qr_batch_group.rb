require 'rqrcode'

class GenerateQrBatchGroup < ApplicationService
  attr_reader :batch_group

  def initialize(batch_group, subdomain)
    super()
    @batch_group = batch_group
    @subdomain = subdomain
  end

  def call
    qrcode = RQRCode::QRCode.new(@batch_group.details.to_s)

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

    file_path = "tmp/#{image_name}.png"
    IO.binwrite(file_path, png.to_s)
    @batch_group.qr_code.attach(io: File.open(file_path), filename: image_name.to_s)
    File.delete(file_path) if File.exist?(file_path)
  end
end
