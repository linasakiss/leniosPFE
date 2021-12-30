module TransactionsHelper
  def transaction_type_icon(transaction_type)
    content = transaction_type == 'out' ? 'indeterminate_check_box' : 'add_box'
    color = transaction_type == 'out' ? 'red-text' : 'green-text'
    content_tag :i, content, class: "material-icons #{color} vertical-mid-align"
  end
end
