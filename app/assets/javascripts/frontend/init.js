$(document).ready(function(){
  $('.parallax').parallax();
  $('.flash').fadeIn();

  setTimeout(function(){
    $('.flash').fadeOut();
  }, 5000);

  $(".show-hidden-features-modules").click(function(){
    $("#hidden-features-modules").toggleClass('hide');
  })

  $("#toggle-mobile-menu").click(function(){
    $(".mobile-menu").toggleClass('opacity-100');
  });

  document.getElementById("hero-video").playbackRate = 0.5;
});
