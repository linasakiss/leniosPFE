$(document).ready(function(){
  $('.tooltipped').tooltip();
  $('.flash').fadeIn();

  setTimeout(function(){
    $('.flash').fadeOut();
    $('.new-feature').removeClass('pulse');
  }, 5000);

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
 
});
