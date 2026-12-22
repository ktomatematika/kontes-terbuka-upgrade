//= require jquery3
//= require bootstrap/transition
//= require bootstrap/collapse
//= require flowtype
//= require katex.min
//= require katex_render.min
//= require contests_katex_render
//= require contest_result_tabs
//= require random_soal
//= require window_type
//= require about_us
//= require colors
//= require date_methods
//= require welcome
//= require home
//= require contests_show
//= require update_regularly
//= require faq_entries
//= require faq
//= require validate
//= require validator
//= require sign
//= require sign_validator
//= require password_validator
//= require clickable_row
//= require users_index
//= require notifications_checkbox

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

$(document).on('click', '.add-page', function() {
  var pages = $(this).siblings('.pages');
  var index = (pages.data('next') || 1);
  pages.data('next', index + 1);
  var row = pages.children().first().clone();
  row.find('input').each(function() {
    this.name = this.name.replace('[0]', '[' + index + ']');
    this.id = this.id.replace('_0_', '_' + index + '_');
    this.value = this.type === 'file' ? '' : index + 1;
  });
  $('<button type="button" class="btn">Buang</button>').on('click', function() { row.remove(); }).appendTo(row);
  pages.append(row);
});

$(document).on('click', 'button[data-confirm], input[type=submit][data-confirm]', function(event) {
  if (!window.confirm(this.dataset.confirm)) event.preventDefault();
});
