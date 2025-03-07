$(document).ready(function(){
  $('.tooltipped').tooltip();
  $('.flash').fadeIn();

  setTimeout(function(){
    $('.flash').fadeOut();
    $('.new-feature').removeClass('pulse');
  }, 8000);

  $(".best_in_place").best_in_place();

  $('.modal').modal();

  $('.tabs').tabs();

  $(".dropdown-trigger").dropdown();

  $(".dropdown-trigger-stock").dropdown();

  $('select').formSelect();

  $(".select2").select2();

  $(".select2").on('select2:select', function () {
    let event = new Event('change', { bubbles: true }) // fire a native event
    this.dispatchEvent(event);
  });


  $('.datepicker').datepicker();
  MaterialDateTimePicker.create($('#datetime'));

  $('.loading-trigger').click(function(){
    $('#loading-bar').removeClass('hide');
  });

  $('.tooltipped').tooltip();

  $(".js-duration").intialize_js_duration();

  $("#filters-form input, #filters-form select").change(function(){
    $("#filters-form").submit();
  });

  $('.filter-icon').click(function(){
    $('.filters').toggleClass('hide');
  });

  var elmnt = document.getElementById("active");
  
  if (elmnt) {
    elmnt.scrollIntoView({block: 'end'});
  }

   // auto click on scanner text input field
   var SmartScanBatchInputField = document.getElementById('smart-scan-field-operator_view');
   if (SmartScanBatchInputField) {
     SmartScanBatchInputField.readOnly = true;
     SmartScanBatchInputField.focus();
     setTimeout(function(){document.getElementById('smart-scan-field-operator_view').readOnly = false;}, 1000);
   }

  // checkbox toggle div
  $('.checkbox-toggle-div').change(function(){
    var target_div = $(this).data("target")
    $('#' + target_div).toggleClass('hide');
    $(".select2").select2();
  })

  const BatchsmartScanFieldWithoutScale = document.getElementById("smart-scan-field-operator_view_without_scale");

  if (BatchsmartScanFieldWithoutScale) {
    BatchsmartScanFieldWithoutScale.addEventListener("input", function() {
      // Ensure input contains a valid JSON structure and prevent multiple scans
      const inputValue = BatchsmartScanFieldWithoutScale.value;
      if (inputValue.includes('{') && inputValue.includes('}')) {
        BatchsmartScanFieldWithoutScale.disabled = true;  // Disable field to prevent further input
      }
      
      try {
        // Attempt to parse the JSON input
        const data = JSON.parse(inputValue);
        const { lot: batch_number, product_id } = data;

        // Locate and check the product checkbox
        const checkbox = document.getElementById(`checkbox-product-${product_id}`);
        if (checkbox) {
          checkbox.checked = true;  // Check the checkbox
          var target_div = $('#checkbox-product-' + product_id).data("target")
          $('#' + target_div).toggleClass('hide');
          $(".select2").select2();
          
        }
        select_field_value(('batch_allocated_product-' + product_id), batch_number);

        
      } catch (e) {
        console.error('Error parsing JSON input:', e.message);
        // Optionally, re-enable the field if you want the user to attempt scanning again
        BatchsmartScanFieldWithoutScale.disabled = false;
      }
    });
  }

  var BatchsmartScanField = document.getElementById("smart-scan-field-operator_view");

  if (BatchsmartScanField) {
    BatchsmartScanField.addEventListener("input", function() {
      // prevent twice scan
      if (BatchsmartScanField.value.includes('{') && BatchsmartScanField.value.includes('}')) {
        BatchsmartScanField.disabled = true;
      }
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
          .then(responseData => {
            if (responseData === false) {
              BatchsmartScanField.disabled = false;
              batch_scan_input_field_focus();
              BatchsmartScanField.value = '';
              alert("Order Not Respected!");
            } else {
              var scannedProductId = JSON.parse(BatchsmartScanField.value).product_id;

              document.getElementById('batch-product-' + scannedProductId).classList.remove('hidden');
            }
            console.log('Response:', responseData);
          })
          .catch(error => {
            console.error('There was a problem with the fetch operation:', error.message);
          });

      } catch (e) {
        console.error('Error parsing JSON:', e.message);
      }
    });
  }

  function batch_scan_input_field_focus(){
    var SmartScanBatchInputField = document.getElementById('smart-scan-field-operator_view');
    if (SmartScanBatchInputField) {
      SmartScanBatchInputField.readOnly = true;
      SmartScanBatchInputField.focus();
      setTimeout(function(){document.getElementById('smart-scan-field-operator_view').readOnly = false;}, 1000);
    }
  }
  $('#allocate-').click();


  // link toggle div
  
  document.querySelectorAll('.toggle-div').forEach(function(element) {
    element.addEventListener('click', function() {
      var targetDivId = this.getAttribute('data-target');
      var targetDiv = document.getElementById(targetDivId);
      targetDiv.classList.toggle('hide');
    });
  });

  // Automation Settings

  $('#company_settings_form').each(function() {
    $(this).change(function(){
      $('#company_settings_form').submit();
    });
  });

  // Integrations

  $('.integration-activation-form').each(function() {
    $(this).change(function(){
      $(this).submit();
    });
  });
  

  $('.compare-fields-trigger').click(function(){
    $('.compare-fields').toggle();
  });

  // Machine settings

  $('#machine_settings_form').each(function() {
    $(this).change(function(){
      $('#machine_settings_form').submit();
    });
  });
  

  // Batch Feature / transactions

  $('input[name="transaction[batch_sync_link]"]').change(function(){
    $('.batch-fields').toggleClass('hide');
    $('.select2').select2({
      dropdownParent: $('.batch-fields')
    });
    $('.datepicker').datepicker();
  });


  // BI Compare feature

  var url = new URL(window.location.href);
  var compared_since_field = url.searchParams.get("compared_since");
  var compared_till_field = url.searchParams.get("compared_till");

  if(compared_since_field || compared_till_field) {
    $('.compare-fields').show();
  }

  // trigger open Tab
  if (window.location.href.indexOf("#product-structure") > -1) {
    $('.tabs').tabs('select', 'product-structure');
    return;
  }

   if ($(window).width() < 600){
      $(".searchable-nav").hide();
    }

  // Zomm In , Zoom Out

  var zoom = 1;

  $('.zoom').on('click', function(){
      zoom += 0.1;
      $('.zoom-target').css('transform', 'scale(' + zoom + ') translateY(' + zoom * 150 + 'px)');
      ;
  });

  $('.zoom-out').on('click', function(){
      zoom -= 0.1;
      $('.zoom-target').css('transform', 'scale(' + zoom + ') translateY(-' + zoom * 150 + 'px)');
  });
});


// Extendible floating action buttons

document.addEventListener('DOMContentLoaded', function() {
  var elems = document.querySelectorAll('.fixed-action-btn');
  var instances = M.FloatingActionButton.init(elems, {
    direction: 'bottom'
  });
});

 // Render async BI

 document.addEventListener("bi-report-loaded", function(event) {
    
  // Toggle Div
  var toggles = document.getElementsByClassName("toggle-div");
  Array.prototype.forEach.call(toggles, function(element) {
    element.onclick = function(){
      var target_div = element.dataset.target;
      document.getElementById(target_div).classList.toggle('hide');
    };
  });

  // Materialize select
  var elems = document.querySelectorAll('select');
  var instances = M.FormSelect.init(elems, {});

});

// Render Async Production board

document.addEventListener("machine-loaded", function(event) {
  var elems = document.querySelectorAll('.tooltipped');
  M.Tooltip.init(elems, {});
});

document.addEventListener("timeline-machine-loaded", function(event) {
  var elems = document.querySelectorAll('.tooltipped');
  M.Tooltip.init(elems, {});

  var elems = document.querySelectorAll('.modal');
  M.Modal.init(elems, {});
  
  const element = document.getElementById(window.location.hash.substring(1));
  element.scrollIntoView()
});


// Location Picker
document.addEventListener('DOMContentLoaded', function() {
  var map = document.getElementById('map');
  if (map) {
    var instance = new locationPicker(map, {
        // picker options
      }, {
        // Google Maps Options
    });

    var confirmBtn = document.getElementById('confirm-location');
    var onClickPositionView = document.getElementById('geolocation-field');
    confirmBtn.onclick = function () {
      var location = instance.getMarkerPosition();
      onClickPositionView.value = location.lat + ',' + location.lng;
      modal = document.getElementById('geolocation-picker-modal');
      var modal_instance = M.Modal.getInstance(modal);
      modal_instance.close();
      M.updateTextFields();
    };
  }
});

// Barcode scanner

document.addEventListener('DOMContentLoaded', function() {
  var elems = document.querySelectorAll('#qrcode-scanner-modal');
  var instances = M.Modal.init(elems, {
    onOpenEnd: function(){
      var html5QrcodeScanner = new Html5QrcodeScanner(
        "reader", { fps: 10, qrbox: {width: 320, height: 240} });
        html5QrcodeScanner.render(onScanSuccessFillinCodeField);
    },
  });
});
