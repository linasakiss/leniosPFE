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

function load_qrcode_scanner(){
  var html5QrcodeScanner = new Html5QrcodeScanner(
    "reader", { fps: 10, qrbox: {width: 310, height: 220} });
    html5QrcodeScanner.render(eval("<%= local_assigns[:callback] %>"));
}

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
