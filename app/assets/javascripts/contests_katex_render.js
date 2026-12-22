// KTOM REVIEW 4.3.1 | Update the contest clock
$(function() {
  var problems = $('.latex');

  $.each(problems, function(j, label) {
    renderMathInElement(label, {
      delimiters: [
        { left: '$', right: '$', display: false },
        { left: '\\[', right: '\\]', display: true },
      ],
    });
  });
});
