document.addEventListener("turbo:frame-render", function (e) {
  $(".select2").select2();
  $('select').formSelect();
  $(".select2").on('select2:select', function () {
    let event = new Event('change', { bubbles: true }) // fire a native event
    this.dispatchEvent(event);
  });
  $('.collapsible').collapsible({accordion: false});
  $('.tooltipped').tooltip();
  $('.datepicker').datepicker();
  initialize_drag_and_drop();
})

document.addEventListener("turbo:load", function() {
  $(".select2").select2();
  $('select').formSelect();
  $('.tooltipped').tooltip();
  initialize_drag_and_drop();
});
