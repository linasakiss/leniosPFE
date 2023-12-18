document.addEventListener("turbo:frame-render", function (e) {
  $(".select2").select2();
  $('select').formSelect();
  $(".select2").on('select2:select', function () {
    let event = new Event('change', { bubbles: true }) // fire a native event
    this.dispatchEvent(event);
  });
  $('.collapsible').collapsible({accordion: false});
  $('.datepicker').datepicker();
})

document.addEventListener("turbo:load", function() {
  $(".select2").select2();
  $('select').formSelect();
});