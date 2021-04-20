module Swiver
  class WebBot
    def initialize(product_name = nil, quantity = 0, warehouse_name = '', total_cost = 0.1)
      @product_name = product_name
      @quantity = quantity
      @total_cost = total_cost
      @note = "transaction vers #{warehouse_name} - Bivision WebBot"
      @browser = Watir::Browser.new :chrome, { timeout: 120, url: 'http://selenium:4444/wd/hub' }
    end

    def call
      @browser.goto 'https://secure.swiver.io/3.8.0/#/products'
      login_with_bepack_credentials
      navigate_to_new_transaction_page
      add_transaction
    ensure
      @browser.close
    end

    def login_with_bepack_credentials
      email =  @browser.text_field type: 'email'
      password = @browser.text_field type: 'password'

      email.set 'bepack.solutions@gmail.com'
      password.set 'mehdibehira'

      submit = @browser.button type: 'submit'
      submit.click
      sleep(1)
    end

    def navigate_to_new_transaction_page
      @browser.goto 'https://secure.swiver.io/3.8.0/#/products'
      sleep(1)

      search_field = @browser.text_field type: 'search'
      search_field.set @product_name
      sleep(2)

      @browser.div(class: 'dropdown-backdrop').click
      p_link = @browser.link(title: 'Nouveau Lot').wait_until(interval: 0.5, &:present?)
      p_link.click
      sleep(1.5)
    end

    def add_transaction
      description = @browser.text_field id: 'batchDescription'
      description.set @note

      quantity = @browser.text_field id: 'batchQuantity'
      quantity.set @quantity

      quantity = @browser.text_field id: 'buying_price'
      quantity.set @total_cost

      submit = @browser.button type: 'submit'
      submit.click
      sleep(1)
    end
  end
end
