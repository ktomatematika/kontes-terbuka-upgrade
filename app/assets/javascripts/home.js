/* exported fill_home_text */
function fill_home_text() {
  var current = new Date();

  var next_important_contest = $('#home-contest-data');
  if (next_important_contest.length !== 0) {
    var title_text, subtitle_text, button_text;

    if (next_important_contest.data('name') === null) {
      title_text = 'Tunggu kontes kami selanjutnya!';
      subtitle_text = 'Kami sedang mempersiapkan banyak hal di ' +
        'balik tirai!';
      $('#home-btn-daftar').hide();
    } else {
      var end = erb_to_date(next_important_contest.data('end-time'));
      var results = erb_to_date(next_important_contest
        .data('result-time'));
      var results_released = next_important_contest
        .data('results-released');
      // KTOM REVIEW 4.3.2 | Populate the dashboard
      title_text = String(next_important_contest.attr('data-name'));

      if (results_released) { // Sudah diumumkan
        button_text = 'Hasil sudah diumumkan!';
      } else if (current > results) { // Kontes selesai, belum diumumkan, lewat deadline
        subtitle_text = ' Dikarenakan berbagai halangan, hasil kontes' +
          ' belum keluar. Mohon maaf atas ketidaknyamannya dan' +
          ' mohon bersabar :(';
        // KTOM REVIEW 4.3.2
        $('#home-btn-daftar').hide();
      } else if (current >= end) { // Kontes selesai, belum diumumkan, belum lewat deadline
        // Show time to results
        subtitle_text = 'Hasil diumumkan paling telat ' +
            results.format_indo();
        button_text = current.indo_go_to(results);
      } else { // Kontes belum selesai
        // Show time to next contest start
        var start = erb_to_date(next_important_contest.data(
              'start-time'));
        subtitle_text = start.format_indo();
        subtitle_text += ' \u2013 ';
        subtitle_text += end.format_indo();

        if (start > current) { // Kontes belum dimulai
          button_text = current.indo_go_to(start);
        } else { // Kontes sudah dimulai
          button_text = 'Kontes sudah dimulai!';
        }
      }
    }
    $('#next-contest-name').text(title_text);
    $('#next-contest-time').text(subtitle_text);
    $('#home-btn-daftar').text(button_text);
  }
}
