$(document).ready(function(){
  $('.parallax').parallax();
  $('.flash').fadeIn();

  setTimeout(function(){
    $('.flash').fadeOut();
  }, 5000);
});
