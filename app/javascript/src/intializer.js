document.addEventListener("turbo:frame-render", function (e) {
  $(".select2").select2();
  $('select').formSelect();
  $('.modal').modal();
  $(".select2").on('select2:select', function () {
    let event = new Event('change', { bubbles: true }) // fire a native event
    this.dispatchEvent(event);
  });
  $('.collapsible').collapsible({accordion: false});
  $('.tooltipped').tooltip();
  $('.datepicker').datepicker();
  MaterialDateTimePicker.create($('#datetime'));
 

  $('.tooltipped').tooltip();
  jQuery(".best_in_place").best_in_place();
  $('.dropdown-trigger-stock').dropdown({
    container: $('#test3')
  });
  $('.tabs').tabs();

  $('.collapsible').collapsible();

  initialize_drag_and_drop();

$('.collapsible').collapsible();

  Numerous.init({
    'operations-machines' : {
      'add' : function(form){
        $('.select2').select2({
          dropdownParent: $('#modal-operation-body')
        });
      },
      'remove' : function(form){
        $('.numerous-remove-field').remove();
      }
    }
  });


  $( ".num-remove" ).on( "click", function(e) {
    $(this).closest(".operation-machine-input").find('.destroy_operation_machine').prop('checked', true);
    $(this).closest(".operation-machine-input").hide();
    e.preventDefault();
  });

  $('.dropdown-trigger').dropdown();

  $('.checkbox-toggle-div').change(function(){
    var target_div = $(this).data("target")
    $('#' + target_div).toggleClass('hide');
    $(".select2").select2();
  })

  initializeEventLitenersForOperatorView()


  $('#allocate-').click();

  $('.datepicker').datepicker();
  MaterialDateTimePicker.create($('#datetime'));
  $('input[name="transaction[batch_sync_link]"]').click(function(){
    $('.batch-fields').toggleClass('hide');
    $('.select2').select2({
    dropdownParent: $('.batch-fields')
    });
    $('.datepicker').datepicker();
  });

  var SmartScanBatchInputField = document.getElementById('smart-scan-field-operator_view');
  if (SmartScanBatchInputField) {
    SmartScanBatchInputField.readOnly = true;
    SmartScanBatchInputField.focus();
    setTimeout(function(){document.getElementById('smart-scan-field-operator_view').readOnly = false;}, 1000);
  }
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
          .then(responseData => {
            if (responseData === false) {
              BatchsmartScanField.value = '';
              alert("Order Not Respected!");
            } else {
              var scannedProductId = JSON.parse(BatchsmartScanField.value).product_id;
  
              document.getElementById('batch-product-' + scannedProductId).classList.remove('hidden');
              document.getElementById('verify_weight_submit-' + scannedProductId).click();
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
  
  

})

document.addEventListener("turbo:load", function() {
  $(".select2").select2();
  $('select').formSelect();
  $('.collapsible').collapsible({accordion: false});
  $('.collapsible').collapsible();
  $('.collapsible.expandable').collapsible({accordion: false});

  $('.tooltipped').tooltip();
  initialize_drag_and_drop();
  initializeEventLitenersForOperatorView()
  // checkbox toggle div

  jQuery(".best_in_place").best_in_place();
  $('.dropdown-trigger-stock').dropdown({
    container: $('#test3')
  });

  $('.tabs').tabs();

  $('.datepicker').datepicker();
  MaterialDateTimePicker.create($('#datetime'));

  $('#property').change(function(){
    var key = $(this).val();
    $(this).closest('.characteristic-field').find('.value').attr('name', 'product[custom_fields][' + key + ']');
  });


$("i.edit-chracteristic").click(function(){
  $( this ).closest(".chracteristic").find(".value-field").attr('type', '');
  $( this ).closest(".chracteristic").find(".key-field").hide();
  $( this ).hide();
  $( this ).closest(".chracteristic").find(".submit-edit").removeClass('hide');

  $("#add-characteristic-btn").click(function(){
    $(".new-characteristic").removeClass('hide');
    $("#add-characteristic-btn").hide();
  });

  $( ".chracteristic" ).hover(
    function() {
        $( this ).addClass( "z-depth-3" );
    }, function() {
        $( this ).removeClass( "z-depth-3" );
    }
  );

  // auto click on scanner text input field
  var SmartScanBatchInputField = document.getElementById('smart-scan-field-operator_view');
  if (SmartScanBatchInputField) {
    SmartScanBatchInputField.readOnly = true;
    SmartScanBatchInputField.focus();
    setTimeout(function(){document.getElementById('smart-scan-field-operator_view').readOnly = false;}, 1000);
  }

  // scroll and select batch (operator view)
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
          .then(responseData => {
            if (responseData === false) {
              BatchsmartScanField.value = '';
              alert("Order Not Respected!");
            } else {
              var scannedProductId = JSON.parse(BatchsmartScanField.value).product_id;
  
              document.getElementById('batch-product-' + scannedProductId).classList.remove('hidden');
              document.getElementById('verify_weight_submit-' + scannedProductId).click();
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

  $('.dropdown-trigger').dropdown();

  $("i.edit-chracteristic").click(function(){
      $( this ).closest(".chracteristic").find(".value-field").attr('type', '');
    $( this ).closest(".chracteristic").find(".key-field").hide();
    $( this ).hide();
    $( this ).closest(".chracteristic").find(".submit-edit").removeClass('hide');
  });

    initialize_drag_and_drop();

    $('.tooltipped').tooltip();
    $('.dropdown-trigger').dropdown();
  });

  $('.collapsible').collapsible();

$('.datepicker').datepicker();
MaterialDateTimePicker.create($('#datetime'));
});


document.addEventListener("turbo:frame-load", function (e) {
MaterialDateTimePicker.create($('#datetime'));


});

function select_field_value(field_id, value) {
  var field = $("#" + field_id);
  var optionToSelect = field.find('option:contains("' + value + '")');
  
  if (optionToSelect.val()){
    field.val(optionToSelect.val());
    field.trigger('change');
    field.parent().addClass('valid');
  }
}

// sets up event listeners for edit and close buttons to reset the quantity input in quality control (type: conformity) on the operator view.

function initializeEventListenersForOperatorView() {
  const quantityInputBlocks = document.querySelectorAll('.quantity-input-block');

  quantityInputBlocks.forEach(block => {
    const editButton = block.querySelector('.edit-icon');
    const deleteButton = block.querySelector('.delete-icon');
    const inputFields = block.querySelector('.input-fields');
    const quantityInput = block.querySelector('.input-value');

    if (editButton && deleteButton && inputFields) {
      editButton.addEventListener('click', (event) => {
        event.preventDefault();
        inputFields.style.display = 'flex';
        editButton.style.display = 'none';
        deleteButton.style.display = 'inline-block';
      });

      deleteButton.addEventListener('click', (event) => {
        event.preventDefault();
        inputFields.style.display = 'none';
        deleteButton.style.display = 'none';
        editButton.style.display = 'block';
        quantityInput.value = '';
      });
    }
  });
}

document.addEventListener('DOMContentLoaded', initializeEventListenersForOperatorView);