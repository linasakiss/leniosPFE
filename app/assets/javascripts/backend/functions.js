function find_card_id(element, class_name) {
  var pattern = class_name + "_"
  var card_classes = element.className.split(/\s+/);
  card_id = card_classes.find(value => RegExp(pattern).test(value)).replace(pattern,'');
  return card_id;
}

function find_sortable_status(element) {
  var element_classes = element.className.split(/\s+/);
  var pattern = "sortable-";
  status = element_classes.find(value => RegExp(pattern).test(value)).replace(pattern,'');
  return status;
}

function submit_form(form_id) {
  
  $("#" + form_id).trigger('submit.rails');
}

function copyClipboard(elem, toast) {
  var copyText = document.getElementById("copy-clipboard");

  $(elem).addClass('pulse');
    M.toast({html: toast});

  text =  copyText.textContent;
  const el = document.createElement('textarea');
  el.value = text;
  el.setAttribute('readonly', '');
  el.style.position = 'absolute';
  el.style.left = '-9999px';

  document.body.appendChild(el);
  const selected =    
    document.getSelection().rangeCount > 0
      ? document.getSelection().getRangeAt(0)  
      : false;                                
  el.select();                                
  document.execCommand('copy');              
  document.body.removeChild(el);              
  if (selected) {                               
    document.getSelection().removeAllRanges(); 
    document.getSelection().addRange(selected);
  }

  setTimeout(function() {
    $(elem).removeClass('pulse')
  }, 500);
}

function send_toast(content){
  M.toast({html: content});
}

function ux_search(input, collection_id, element_class) {
  filter = input.value.toUpperCase();
  collection = document.getElementById(collection_id);
  elem = collection.getElementsByClassName(element_class);

  for (i = 0; i < elem.length; i++) {

    txtValue = elem[i].textContent || elem[i].innerText;
    if (txtValue.toUpperCase().indexOf(filter) > -1) {
      elem[i].style.display = "";
    } else {
      elem[i].style.display = "none";
    }
  }
}

function initialize_drag_and_drop(){
  $(function() {
    $('.sortable').railsSortable({
        connectWith: '.sortable',
        receive: function  ($item, container, _super) {
          var card_id = find_card_id(container.item[0], 'order');
          var target_status = find_sortable_status($item.target);
          var url = '/orders/' + card_id + '/set_to_' + target_status + '?drag_and_drop=true'
          $.ajax({
            url: url,
            type: "put",
            data: "",
            success: function(data) {
              $("#loading-bar").addClass('hide');
            
              // Refresh the pending orders total frame
              $.ajax({
                url: "/orders/refresh_pending_orders_total",
                type: "get",
                dataType: "json",
                success: function (response) {
                  $("#pending_orders_totals").text(response.pending_orders_total);
                }
              }); 
                 
              $.ajax({
                url: "/orders/refresh_production_orders_total",
                type: "get",
                dataType: "json",
                success: function (response) {
                  $("#production_orders_totals").text(response.production_orders_total);
                }
              });             
            },
            error: function(data) {
              alert('Error! please refresh the page and try again');
            }
          });
        },
        update: function(event, ui){
          $("#loading-bar").addClass('hide');
        }
      }
    );
  });
}

function toggle(element_class) {
  $("." + element_class).toggleClass("hide");
}

function sorting(element_class) {
  $("." + element_class).railsSortable();
} 

function initialize_batches_dropdown(){
  $('select2').select2();
}

function opengeolocationPickerModal(){
  modal = document.getElementById('geolocation-picker-modal')
  var instance = M.Modal.getInstance(modal);
  instance.open();
}

function reload_document(){
  window.location.reload();  
}

// Barcode QR code Scanner
// change function name, it is now selecting batches also
function onScanSuccessSelectProduct(decodedText, decodedResult) {
  // Handle on success condition with the decoded text or result.
  beep();
  console.log(decodedText)
  const transactionType = $('#transaction_type').val(); 
  if (decodedResult.result.format.formatName == 'EAN_13') {
    $.get( "/stock/find_by_code.json?code=" + decodedText, function( product ) {
      if (product) {
        $('#scanner-product-select').val(product.id); // Select the option with a value of '1'
        $('#scanner-product-select').trigger('change');
        $('#scanner-product-select').parent().addClass('valid');
        $('#toggle-flash-light').hide();
        html5QrCode.stop();
      } else { 
        html5QrCode.pause();
        if(confirm(decodedText)){
          window.location.reload();  
        } else {
          window.location.reload();  
        }
      } 
    });
  } else {
    const jsonObject = JSON.parse(decodedText);
    $.get("/stock/find_batch_by_number.json?number=" + jsonObject.lot, function(batch) {
      if (batch) {   
        // set Batch         
        $('#scanned_batch_id').val(batch.id);
        $('#transaction_batch_attributes_number').val(batch.number); // Set the batch number for transaction IN
        $('#transaction_batch_attributes_number').addClass('valid');

        $('#scanned_product_id').val(JSON.parse(decodedText).product_id);
        $('#scanner-product-select').val(JSON.parse(decodedText).product_id); // Select the product from options
        $('#production-date').val(batch.production_date ); // Select the product from options
        $('#expiration-date').val(batch.expiration_date); // Select the product from options
        $('#scanner-product-select').trigger('change');
        $('#scanner-product-select').parent().addClass('valid');
        
        $('#toggle-flash-light').hide();
        $('#batches-select2').val(batch.id); // Select the batch from options
        $('#batches-select2').trigger('change');
        $('#batches-select2').parent().addClass('valid');
        
        // Set supplier based on batch data
        if (batch.supplier_id) {
          $('#transaction_batch_attributes_supplier_id').val(batch.supplier_id);
          $('#transaction_batch_attributes_supplier_id').trigger('change');
          $('#transaction_batch_attributes_supplier_id').parent().addClass('valid');
        }

        $('#toggle-flash-light').hide();
        $.get( "/stock/available_batch_quantity_and_warehouse_id.json?id=" + batch.id, function( batch_data ) {
          $('#transaction-qty').val(batch_data.available_quantity); // Set the batch available quantity
          $('#transaction-qty').addClass('valid');

          // Set warehouse based on the last transaction
          if (batch_data.warehouse_id) {
            $('#warehouse-select8').val(batch_data.warehouse_id); // Select the warehouse
            $('#warehouse-select8').trigger('change');
            $('#warehouse-select8').parent().addClass('valid');
          }
        });
        html5QrCode.stop();
          if (transactionType === 'in') {
            html5QrCode.start({ facingMode: "environment" }, config, onScanSuccessSelectWarehouse).catch(err => {
              console.error(`Error starting QR Code scanner: ${err}`);
            });
          }
        } else { 
        html5QrCode.pause();
        if(confirm(decodedText)){
          window.location.reload();  
        } else {
          window.location.reload();  
        }
      } 
    });
  }
}

function onScanSuccessSelectStockPicking(decodedText, decodedResult) {
  beep();
  console.log(decodedText)

    if (decodedResult.result.format.formatName === 'EAN_13') {
      $.get("/backend/find_by_code.json?code=" + decodedText, function (product) {
        if (product) {
          $('#scanner-product-select').val(product.id);
          $('#scanner-product-select').trigger('change');
          $('#scanner-product-select').parent().addClass('valid');
          $('#toggle-flash-light').hide();
          html5QrCode.stop();
        } else { 
          html5QrCode.pause();
          if(confirm(decodedText)){
            window.location.reload();  
          } else {
            window.location.reload();  
          }
        } 
      });
    } else {
      try {
        const jsonObject = JSON.parse(decodedText);

        $.get("/backend/find_batch_by_number.json?number=" + jsonObject.lot, function (batch) {
          if (batch) {
            const productId = JSON.parse(decodedText).product_id; 
            
            $('#scanned_batch_id').val(batch.id);
            $('#scanned_product_id').val(productId);
            $('#scanner-product-select').val(productId); 
            $('#production-date').val(batch.production_date); 
            $('#expiration-date').val(batch.expiration_date); 
            $('#scanner-product-select').trigger('change');
            $('#scanner-product-select').parent().addClass('valid');
            
            $('#toggle-flash-light').hide();
            
            $('#batches-select2').val(batch.id);
            $('#batches-select2').trigger('change');
            $('#batches-select2').parent().addClass('valid');
            
            html5QrCode.stop();
            $('#toggle-flash-light').hide();
        
            $.get("/backend/available_batch_quantity_and_warehouse_id.json?id=" + batch.id, function(batch_data) {
              $('#transaction-qty').val(batch_data.available_quantity);
              $('#transaction-qty').addClass('valid');
              const originLocationType = $('#origin-choice-select').val();
        
              if (originLocationType !== 'Machine' && batch_data.origin_location_id) {
                $('#origin-choice-select').val("Warehouse").trigger('change');
                $('#origin-choice-select').parent().addClass('valid');
                $('#origin_warehouse_select').val(batch_data.origin_location_id).trigger('change');
                $('#origin_warehouse_select').parent().addClass('valid');
                $('#origin_warehouse_select').select2();
              }
            });   
          } else {
            html5QrCode.pause();
            if (confirm("Batch not found: " + decodedText)) {
              window.location.reload();
            } else {
              window.location.reload();
            }
          }
        });
      } catch (error) {
        console.error("Error parsing QR code: ", error);
        alert("Invalid QR code format. Please scan a valid QR code.");
      }
    }
  } 
function onScanSuccessSelectWarehouse(decodedText, decodedResult) {
  beep();
  console.log(decodedText);

  let jsonObject;

  try {
    jsonObject = JSON.parse(decodedText);
  } catch (e) {
    jsonObject = null; 
  }

  if (jsonObject && (jsonObject.id || jsonObject.uuid)) {
    const warehouseIdentifier = jsonObject.id || jsonObject.uuid; 
    const endpoint = jsonObject.id ? '/stock/find_warehouse_by_id.json?id=' : '/stock/find_warehouse_by_uuid.json?uuid=';

    $.get(endpoint + warehouseIdentifier, function(warehouse) {
      if (warehouse) {
        $('#warehouse-select8').val(warehouse.id);
        $('#warehouse-select8').trigger('change');
        $('#warehouse-select8').parent().addClass('valid');

        $('#warehouse-name').val(warehouse.name);
        $('#warehouse-name').addClass('valid');

        $('#toggle-flash-light').hide();
        html5QrCode.stop();
      } else {
        handleWarehouseNotFound(decodedText);
      }
    });
  } else if (decodedResult.result.format.formatName === 'EAN_13') {
    $.get("/stock/find_warehouse_by_id.json?id=" + decodedText, function(warehouse) {
      if (warehouse) {
        $('#warehouse-select8').val(warehouse.id);
        $('#warehouse-select8').trigger('change');
        $('#warehouse-select8').parent().addClass('valid');
        $('#toggle-flash-light').hide();
        html5QrCode.stop();
      } else {
        html5QrCode.pause();
        if(confirm(decodedText)){
          window.location.reload();  
        } else {
          window.location.reload();  
        }
      } 
    });
  }
  
}

function onSearchBatchByScan(decodedText, decodedResult) {
  try {
    // Log the decoded text to verify the data
    console.log("Scanned data:", decodedText);

    // Parse the QR scan data (assuming the data is in JSON format)
    const scanData = JSON.parse(decodedText);

    // Ensure that we have a lot number (or use product_id if available)
    const lotNumber = scanData.lot || scanData.qty || '';
    const productId = scanData.product_id || '';

    // Ensure there is a valid lot number to search for
    if (lotNumber) {
      // Find the form element and prepare the hidden inputs
      const form = document.getElementById('smart-scan-form');
      const productIdInput = document.createElement('input');
      const searchInput = document.createElement('input');

      // Set the type and names for the hidden inputs
      productIdInput.type = 'hidden';
      productIdInput.name = 'product_id';
      productIdInput.value = productId;

      searchInput.type = 'hidden';
      searchInput.name = 'search';
      searchInput.value = lotNumber;

      // Append the hidden inputs to the form
      form.appendChild(productIdInput);
      form.appendChild(searchInput);

      // Submit the form
      form.submit();
    } else {
      // Handle the case where no valid lot number is found
      alert("Lot number not found in the scanned QR code.");
    }

  } catch (e) {
    // Log any errors and alert the user
    console.error("Invalid QR code input. Please scan a valid code.");
    alert("Invalid QR code format. Please scan a valid code.");
  }
}

function onScanSuccessDisplayInResult(decodedText, decodedResult) {
  // Handle on success condition with the decoded text or result.
  result =   document.querySelector(".result")
  result.innerHTML = decodedText ;
}


function onScanSuccessConsoleLog(decodedText, decodedResult) {
  // Handle on success condition with the decoded text or result.
  console.log(`Scan result: ${decodedText}`, decodedResult);
}

function onScanSuccessFillinCodeField(decodedText, decodedResult) {
  // Handle on success condition with the decoded text or result.
  var field = document.getElementById('product_code');
  field.value = decodedText;
  M.updateTextFields();
  modal = document.getElementById('qrcode-scanner-modal')
  var instance = M.Modal.getInstance(modal);
  instance.close();
}

function beep() {
  var snd = new  Audio("data:audio/wav;base64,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qJrx4KOQjahZxWbcZgztj2c49nKmkId44S71j0c8eV9yDK6uPRzx5X18eDvjvQ6yKo9ZSS6l//8elePK/Lf//IInrOF/FvDoADYAGBMGb7FtErm5MXMlmPAJQVgWta7Zx2go+8xJ0UiCb8LHHdftWyLJE0QIAIsI+UbXu67dZMjmgDGCGl1H+vpF4NSDckSIkk7Vd+sxEhBQMRU8j/12UIRhzSaUdQ+rQU5kGeFxm+hb1oh6pWWmv3uvmReDl0UnvtapVaIzo1jZbf/pD6ElLqSX+rUmOQNpJFa/r+sa4e/pBlAABoAAAAA3CUgShLdGIxsY7AUABPRrgCABdDuQ5GC7DqPQCgbbJUAoRSUj+NIEig0YfyWUho1VBBBA//uQZB4ABZx5zfMakeAAAAmwAAAAF5F3P0w9GtAAACfAAAAAwLhMDmAYWMgVEG1U0FIGCBgXBXAtfMH10000EEEEEECUBYln03TTTdNBDZopopYvrTTdNa325mImNg3TTPV9q3pmY0xoO6bv3r00y+IDGid/9aaaZTGMuj9mpu9Mpio1dXrr5HERTZSmqU36A3CumzN/9Robv/Xx4v9ijkSRSNLQhAWumap82WRSBUqXStV/YcS+XVLnSS+WLDroqArFkMEsAS+eWmrUzrO0oEmE40RlMZ5+ODIkAyKAGUwZ3mVKmcamcJnMW26MRPgUw6j+LkhyHGVGYjSUUKNpuJUQoOIAyDvEyG8S5yfK6dhZc0Tx1KI/gviKL6qvvFs1+bWtaz58uUNnryq6kt5RzOCkPWlVqVX2a/EEBUdU1KrXLf40GoiiFXK///qpoiDXrOgqDR38JB0bw7SoL+ZB9o1RCkQjQ2CBYZKd/+VJxZRRZlqSkKiws0WFxUyCwsKiMy7hUVFhIaCrNQsKkTIsLivwKKigsj8XYlwt/WKi2N4d//uQRCSAAjURNIHpMZBGYiaQPSYyAAABLAAAAAAAACWAAAAApUF/Mg+0aohSIRobBAsMlO//Kk4soosy1JSFRYWaLC4qZBYWFRGZdwqKiwkNBVmoWFSJkWFxX4FFRQWR+LsS4W/rFRb/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////VEFHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAU291bmRib3kuZGUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMjAwNGh0dHA6Ly93d3cuc291bmRib3kuZGUAAAAAAAAAACU=");  
  snd.play();
}


// Full Screen Features

function initialize_full_screen(){
  var elem = document.getElementById("fullScreenBoard");
  if((window.fullScreen) ||
   (window.innerWidth == screen.width && window.innerHeight == screen.height)) {
      elems = document.getElementsByClassName('machine-div')
      const testDivs = Array.prototype.filter.call(
        elems,
        (elem) => {
          elem.classList.remove('l6'),
          elem.classList.add('l3');
        }
      );
    }else {
      elems = document.getElementsByClassName('machine-div')
      const testDivs = Array.prototype.filter.call(
        elems,
        (elem) => {
          elem.classList.remove('l3'),
          elem.classList.add('l6');
        }
      );
    }
}