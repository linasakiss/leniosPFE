$(document).ready(function(){
  $('.tooltipped').tooltip();
  $('.flash').fadeIn();

  setTimeout(function(){
    $('.flash').fadeOut();
    $('.new-feature').removeClass('pulse');
  }, 8000);

  jQuery(".best_in_place").best_in_place();

  $('.modal').modal();

  $('.tabs').tabs();

  $(".dropdown-trigger").dropdown();

  $('select').formSelect();

  $(".select2").select2();

  $('.datepicker').datepicker();

  $('.loading-trigger').click(function(){
    $('#loading-bar').removeClass('hide');
  });

  $('.tooltipped').tooltip();

  $(".js-duration").intialize_js_duration();

  $("#filters-form input").change(function(){
    $("#filters-form").submit();
  });

  $('.filter-icon').click(function(){
    $('.filters').toggleClass('hide');
  });

  var elmnt = document.getElementById("active");
  
  if (elmnt) {
    elmnt.scrollIntoView({block: 'end'});
  }

  // Automation Settings

  $('#company_settings_form').each(function() {
    $(this).change(function(){
      $('#company_settings_form').submit();
    });
  });

  $('.compare-fields-trigger').click(function(){
    $('.compare-fields').toggle();
  });

  // BI Compare feature

   var url = new URL(window.location.href);
   var compared_since_field = url.searchParams.get("compared_since");
   var compared_till_field = url.searchParams.get("compared_till");
   
   if(compared_since_field || compared_till_field) {
     return $('.compare-fields').show();
   }
   else {
     return false;
   };

 
});


document.addEventListener('DOMContentLoaded', function() {
  var elems = document.querySelectorAll('.fixed-action-btn');
  var instances = M.FloatingActionButton.init(elems, {
    direction: 'bottom'
  });
});