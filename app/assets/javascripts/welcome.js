// KTOM REVIEW 4.2.1 | Render the welcome page
$(function() {
  var next = $('#welcome-next-contest');
  if (!next.length) { return; }

  var start = Date.parse(next.data('start'));
  var end = Date.parse(next.data('end'));
  function announce() {
    var now = Date.now();
    if (now >= end) {
      next.hide();
      clearInterval(timer);
    } else if (now >= start) {
      // KTOM REVIEW 4.2.1
      next.find('span').text('(KONTES SUDAH DIMULAI!)');
    }
  }
  var timer = setInterval(announce, 1000);
  announce();
  $(window).one('pagehide', function() { clearInterval(timer); });
});
