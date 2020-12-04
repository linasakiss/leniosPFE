function setVideoBgColor(vid) {
  if (navigator.userAgent.indexOf('Mac OS') != -1){
    if (navigator.userAgent.indexOf('Chrome') != -1) {
      return false;
    } else if (navigator.userAgent.indexOf('Safari') != -1){
      return false;
    }
  } 
  if (vid) {
      var vidBg = $(vid).siblings('.video-bg');
      if (vidBg.length == 0){
        vidBg = $(vid).closest('.video-bg');  
      }

      if (vidBg.length == 0){
        vidBg = $(vid).parent('.video-bg');  
      }

      if (vidBg) {
          // draw first pixel of video to a canvas
          // then get pixel color from that canvas
          var canvas = document.createElement("canvas");
          canvas.width = 12;
          canvas.height = 12;
          var ctx = canvas.getContext("2d");
          ctx.drawImage(vid, 0, 0, 12, 12);

          var p = ctx.getImageData(0, 0, 12, 12).data;
          var bg_color = "rgb(" + p[0] + "," + p[1] + "," + p[2] + ")";
          var actual_bg = vidBg.css('background');
          if (actual_bg == ""){
            actual_bg = vidBg.css('background-image') ;
          }
          var new_bg = actual_bg.replace('rgb(15, 16, 109)', bg_color);
          vidBg.css('background', new_bg.replace('rgb(16, 15, 110)', bg_color));
      }
  }
}

function setVideoBgColorDelayed(vid) {
  setTimeout(setVideoBgColor, 100, vid);
}


function scrollVideo() {
  var video = $('#scroll-video').get(0),
    videoLength = video.duration,
    scrollPosition = $(document).scrollTop();
  
  video.currentTime = (scrollPosition / $('.main-content').height()) * videoLength;
}

$(window).scroll(function(e) {
  if ($('#scroll-video').height() != null) {
    scrollVideo();
  }
});