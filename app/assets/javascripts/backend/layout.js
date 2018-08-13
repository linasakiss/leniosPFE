$(document).ready(function(){
  $('.flash').fadeIn();
  setTimeout(function(){
    $('.flash').fadeOut();
  }, 5000);

  $('.modal').modal();

  $('select').formSelect();
  $('.datepicker').datepicker();
});
