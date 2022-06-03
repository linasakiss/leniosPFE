$(document).ready(function(){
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
});

document.addEventListener("DOMContentLoaded", function() {
  document.getElementById("hero-video").playbackRate = 0.5;
  var elems = document.querySelectorAll('.parallax');
  M.Parallax.init(elems, options);
});
