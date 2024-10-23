require 'barby'
require 'barby/barcode/code_128'
require 'barby/outputter/ascii_outputter'
require 'barby/outputter/png_outputter'
require 'mini_magick'

class GenerateBarcodeWarehouse < ApplicationService
  attr_reader :warehouse

  def initialize(warehouse, subdomain)
    super()
    @warehouse = warehouse
    @subdomain = subdomain
  end

  def call
    barcode = Barby::Code128B.new(@warehouse.code.delete('(').delete(')').delete(' '))

    xdim = 1
    height = 30

    png = Barby::PngOutputter.new(barcode)
    png.xdim = xdim
    png.height = height
    barcode_image = png.to_png
    png = Barby::PngOutputter.new(barcode).to_png

    image_name = SecureRandom.hex
    file_path = "tmp/#{image_name}.png"
    IO.binwrite(file_path, barcode_image)
    IO.binwrite(file_path, png.to_s)

    image = MiniMagick::Image.open(file_path)

    final_width = 200
    final_height = 100
    image.resize "#{final_width}x#{final_height}"

    final_image_path = "tmp/#{image_name}_with_text.png"

    image.write(final_image_path)

    @warehouse.barcode.attach(io: File.open(final_image_path), filename: "#{image_name}_with_text.png")

    File.delete(final_image_path) if File.exist?(final_image_path)
    File.delete(file_path) if File.exist?(file_path)
  end
end
