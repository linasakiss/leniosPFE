json.extract! customer, :name, :contact_name, :telephone, :email, :company_id, :note, :created_at, :updated_at
json.url customer_url(customer, format: :json)