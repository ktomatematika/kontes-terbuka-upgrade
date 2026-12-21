//= require jquery3
//= require flowtype
//= require katex.min
//= require katex_render.min
//= require random_soal

$(function() {
  $('body').flowtype({
    minFont: 14,
    maxFont: 20,
  });

  $('#flash').hide().fadeIn('fast');
  $('#close-flash').click(function() {
    $('#flash').fadeOut('fast');
  });
});
