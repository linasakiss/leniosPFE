require 'test_helper'

class Backend::ProductsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @backend_product = backend_products(:one)
  end

  test "should get index" do
    get backend_products_url
    assert_response :success
  end

  test "should get new" do
    get new_backend_product_url
    assert_response :success
  end

  test "should create backend_product" do
    assert_difference('Backend::Product.count') do
      post backend_products_url, params: { backend_product: { name: @backend_product.name, quantity: @backend_product.quantity } }
    end

    assert_redirected_to backend_product_url(Backend::Product.last)
  end

  test "should show backend_product" do
    get backend_product_url(@backend_product)
    assert_response :success
  end

  test "should get edit" do
    get edit_backend_product_url(@backend_product)
    assert_response :success
  end

  test "should update backend_product" do
    patch backend_product_url(@backend_product), params: { backend_product: { name: @backend_product.name, quantity: @backend_product.quantity } }
    assert_redirected_to backend_product_url(@backend_product)
  end

  test "should destroy backend_product" do
    assert_difference('Backend::Product.count', -1) do
      delete backend_product_url(@backend_product)
    end

    assert_redirected_to backend_products_url
  end
end
