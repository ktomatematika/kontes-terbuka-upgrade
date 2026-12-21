// Rails emits ISO 8601 timestamps with offsets. Keep the display labels in the account zone.
function indo_go_to(current, other) {
  var difference = current - other;
  var text = '';
  if (difference <= 0) {
    text = 'lagi';
  } else {
    text = 'yang lalu';
  }

  difference = Math.abs(difference);

  // Seconds
  difference = Math.ceil(difference / 1000);
  var seconds = difference % 60;

  // Minutes
  difference = Math.floor(difference / 60);
  var minutes = difference % 60;

  // Hours
  difference = Math.floor(difference / 60);
  var hours = difference % 24;

  // Days
  difference = Math.floor(difference / 24);
  var days = difference;

  var res = '';
  if (days !== 0) {
    res += days + ' hari ';
    res += hours + ' jam ';
    res += minutes + ' menit ';
    res += seconds + ' detik ';
  } else if (hours !== 0) {
    res += hours + ' jam ';
    res += minutes + ' menit ';
    res += seconds + ' detik ';
  } else if (minutes !== 0) {
    res += minutes + ' menit ';
    res += seconds + ' detik ';
  } else if (seconds !== 0) {
    res += seconds + ' detik ';
  }
  if (!res) { res = '0 detik '; }
  res += text;
  return res;
}
