$(document).ready(function(){
  jQuery.fn.extend({
    intialize_js_duration: function () {
      $(this).change(function(){
        var d = $(".js-duration").val();
        var f = /[!@#$%^&*()_+\-=\[\]{};'"\\|<>\/?]/;
        var ch = /[abcdefgijklnopqrstuvwxyzABCDEFGIJKLNOPQRSTUVWXYZ]/;
        if(f.test(d) == true || ch.test(d) == true){
          $(".js-duration").removeClass("valid");
          $(".js-duration").addClass("invalid");
          M.toast({html: "Invalid Duration!"});
          $(".js-duration").closest("form").find('input[type=submit]').addClass('disabled');
          return false;
        }else{
          var f1 = /[,.]/;
          var f2 = /[:]/;
          var test1 = f1.test(d);
          var test2 = f2.test(d);
          if(test1 == true){
            var res = d.replace(",", ".");
            var decimalTimeString = res;
            var decimalTime = parseFloat(decimalTimeString);
            decimalTime = decimalTime * 60 * 60;
            var hours = Math.floor((decimalTime / (60 * 60)));
            decimalTime = decimalTime - (hours * 60 * 60);
            var minutes = Math.floor((decimalTime / 60));  
          }else if(test2 == true){
            var a = d.split(":");
            var hours = a[0];
            var minutes = a[1];
          }else{
            var i = 0, strLength = d.length;
            for(i; i < strLength; i++) {
             d = d.replace(" ", "");
            }
            var a2 = d.split('');
            if((/[0-9]/).test(a2[1]) == true){
              hours = a2[0]+a2[1];
            }else{
              hours = a2[0];
            }
            if((/[hmHM]/).test(a2[a2.length-1])== true && (/[hmHM]/).test(a2[a2.length-3])== true){
              minutes = a2[a2.length-2];
            }else{
              minutes = a2[a2.length-3]+a2[a2.length-2];
            }
            if((/[mM]/).test(d)!= true){
              if((/[0-9]/).test(a2[a2.length-1])== true && (/[0-9]/).test(a2[a2.length-2])== true){
                minutes = a2[a2.length-2]+a2[a2.length-1];
              }else{
                minutes = 0;
              }
            }
          }
          if(minutes >= 60){
            minutes = minutes%60;
            hours = parseInt(hours) + 1;
          }
          var duration = hours+" h"+" "+minutes+" m";
          var time = hours+":"+minutes;
          var hoursMinutes = time.split(/[:]/);
          var hours = parseInt(hoursMinutes[0], 10);
          var minutes = hoursMinutes[1] ? parseInt(hoursMinutes[1], 10) : 0;
          var d_float = (hours + minutes / 60).toFixed(2);
          $(".js-duration").removeClass("invalid");
          $(".js-duration").addClass("valid");
          $(".js-duration").val(duration);
          $(".js-duration").closest("form").find('input[type=submit]').removeClass('disabled');
          $(".js-duration").closest("form").on('submit', function(){
            $(".js-duration").val(d_float);
          })
          return true;
        }
      });
      
      if($(".js-duration").val()!= "") {
        var d = $(".js-duration").val();
        var decimalTime = parseFloat(d);
        decimalTime = decimalTime * 60 * 60;
        var hours = Math.floor((decimalTime / (60 * 60)));
        decimalTime = decimalTime - (hours * 60 * 60);
        var minutes = Math.floor((decimalTime / 60));
        var duration = hours + " h" + " " + minutes + " m";
        $(".js-duration").val(duration);
      }
    }
  });
});