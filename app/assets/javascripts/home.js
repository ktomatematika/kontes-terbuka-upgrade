$(function() {
  var contest = $('#home-contest-data');
  if (!contest.length) { return; }

  var start = new Date(contest.data('start'));
  var end = new Date(contest.data('end'));
  var results = new Date(contest.data('result'));
  var button = $('#home-btn-daftar');
  var subtitle = $('#next-contest-time');

  function fill_home_text() {
    var current = new Date();
    if (current > results) {
      subtitle.text('Dikarenakan berbagai halangan, hasil kontes belum keluar. Mohon maaf atas ketidaknyamannya dan mohon bersabar :(');
      button.hide();
      clearInterval(timer);
    } else if (current >= end) {
      subtitle.text('Hasil diumumkan paling telat ' + contest.data('result-label'));
      button.text(indo_go_to(current, results));
    } else if (current < start) {
      button.text(indo_go_to(current, start));
    } else {
      button.text('Kontes sudah dimulai!');
    }
  }

  var timer = setInterval(fill_home_text, 1000);
  fill_home_text();
  $(window).one('pagehide', function() { clearInterval(timer); });
});

$(function() {
  var clock = $('#contest-countdown');
  if (!clock.length) { return; }
  var end = new Date(clock.data('deadline'));
  function update() {
    var now = new Date();
    if (now >= end) {
      clock.text('Waktu Anda telah habis');
      clearInterval(timer);
    } else {
      clock.text('Batas waktu: ' + indo_go_to(now, end));
    }
  }
  var timer = setInterval(update, 1000);
  update();
  $(window).one('pagehide', function() { clearInterval(timer); });
});
