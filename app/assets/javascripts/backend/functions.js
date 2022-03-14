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

function toggle(element_class) {
  $("." + element_class).toggleClass("hide");
}

function sorting(element_class) {
  $("." + element_class).railsSortable();
} 
