//= require jquery3
//= require flowtype
//= require katex.min
//= require katex_render.min
//= require random_soal
//= require colors
//= require validate
//= require validator
//= require sign
//= require sign_validator
//= require password_validator
//= require clickable_row
//= require users_index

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
