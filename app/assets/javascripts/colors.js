function load_colors() {
  var shade = $('#essential-data').data('color');
  $('.btn, .point-image, .has-shade').attr('data-shade', shade);
}

// KTOM REVIEW 4.1.2 | Render the shared layout
$(load_colors);
