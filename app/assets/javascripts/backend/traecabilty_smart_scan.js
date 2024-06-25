
// Smart scan QR and BArcode

document.addEventListener("DOMContentLoaded", function() {
  // Get a reference to the input field by its ID
  var smartScanField = document.getElementById("smart-scan-field");

  // Add an onchange event listener
  smartScanField.addEventListener("change", function() {
    // Your onchange event handler code goes here
    var newValue = smartScanField.value;

    fetch("/stock/smart_scan.json?value=" + newValue)
    .then(response => {
      if (!response.ok) {
        throw new Error(`HTTP error! Status: ${response.status}`);
      }
      // Parse the response based on its content type
      const contentType = response.headers.get("content-type");
      if (contentType && contentType.includes("application/json")) {
        return response.json(); // Parse JSON response
      } else {
        return response.text(); // Parse other response types as text
      }
    })
    .then(data => {

      // insert data into fields
      if (data.product_code){
        select_field_value('scanner-product-select', data.product_code);
      }
      if (data.expiration_date){
        set_field_value('expiration-date', data.expiration_date);
      }
      if (data.production_date){
        set_field_value('production-date', data.production_date);
      }
      if (data.foreign_number){
        set_field_value('foreign-number', data.foreign_number);
      }
      if (data.lot){
        select_field_value('batches-select2', data.lot);
      }
      if (data.quantity){
        set_field_value('transaction-qty', data.quantity);
      }
      document.getElementById('scanner-warehouse-select').scrollIntoView({ behavior: 'smooth' });

    })
    .catch(error => {
      // Handle any errors that occurred during processing data
      alert("decoding error in JS:", error);
    });
  });
});

document.addEventListener("DOMContentLoaded", function() {
  var BatchsmartScanField = document.getElementById("smart-scan-field-operator_view");

  if (BatchsmartScanField) {
    BatchsmartScanField.addEventListener("input", function() {
      try {
        var data = JSON.parse(BatchsmartScanField.value);
        var batch_number = data.lot;
        var product_id = data.product_id;
  
        document.getElementById('batch_product-' + product_id).scrollIntoView({ behavior: 'smooth' });
        console.log(batch_number);
        select_field_value(('batch_allocated_product-' + product_id), batch_number);
  
        fetch('/iterations/' + BatchsmartScanField.getAttribute('data-iteration-id') + '/check_previous_allocations?component_id=' + product_id)
          .then(response => {
            if (!response.ok) {
              throw new Error('Network response was not ok');
            }
            return response.json();
          })
          .then(data => {
            if (data === false) {
              BatchsmartScanField.value = '';
              alert("Order Not Respected!");
            } else {
              // Assuming 'smart-scan-field-operator_view' is the same as BatchsmartScanField,
              // so the event listener should be applied only once to avoid redundancy.
              $('#batch_product-' + product_id).removeClass('hidden');
              $('#verify_weight_submit-' + product_id).click();
            }
            console.log('Response:', data);
          })
          .catch(error => {
            console.error('There was a problem with the fetch operation:', error.message);
          });
  
      } catch (e) {
        console.error('Error parsing JSON:', e.message);
      }
    });
  }
});


// use this for select inputs
function select_field_value(field_id, value) {
  var field = $("#" + field_id);
  var optionToSelect = field.find('option:contains("' + value + '")');
  
  if (optionToSelect.val()){
    field.val(optionToSelect.val());
    field.trigger('change');
    field.parent().addClass('valid');
  }
}

// use this for text inputs
function set_field_value(field_id, value){
  var field = document.getElementById(field_id);
  field.value = value;
  field.parentElement.querySelector("label").classList.add('active');
  field.classList.add('valid');
}