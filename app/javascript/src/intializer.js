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
  MaterialDateTimePicker.create($('#datetime-production'));
  MaterialDateTimePicker.create($('#datetime'));
 

  $('.tooltipped').tooltip();
  jQuery(".best_in_place").best_in_place();
  $('.dropdown-trigger-stock').dropdown({
    container: $('#test3')
  });
  $('.tabs').tabs();

  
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


  $('#smart-scan-field').on('input', function() {
    var scannedProductName = JSON.parse($(this).val()).product_name;
    var scannedProductId = JSON.parse($(this).val()).product_id;
    $('.inline-flex').each(function() {
      var componentText = $(this).text().trim();

      var element = document.getElementById("checkbox_id");
      element.scrollIntoView();
  
      if (scannedProductName === componentText) {
        $(this).closest('.collapsible-body').find('#checkbox-product-' + scannedProductId).prop('checked', true);
        // checkbox toggle div
        var target_div = $('#checkbox-product-' + scannedProductId).data("target")
        $('#' + target_div).toggleClass('hide');
        $(".select2").select2();
      }
    });
  });

  $('input[name="transaction[batch_sync_link]"]').click(function(){
    $('.batch-fields').toggleClass('hide');
    $('.select2').select2({
    dropdownParent: $('.batch-fields')
    });
    $('.datepicker').datepicker();
  });

})

document.addEventListener("turbo:load", function() {
  $(".select2").select2();
  $('select').formSelect();

  $('.tooltipped').tooltip();
  initialize_drag_and_drop();

  // checkbox toggle div

  jQuery(".best_in_place").best_in_place();
  $('.dropdown-trigger-stock').dropdown({
    container: $('#test3')
  });

  $('.tabs').tabs();

  $('.datepicker').datepicker();
  MaterialDateTimePicker.create($('#datetime-production'));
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
});
