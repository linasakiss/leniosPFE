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
