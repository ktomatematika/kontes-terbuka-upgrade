var REFRESH_TIME = 1000;

function update_regularly() {
  // home#index contest details, @ home.js
  fill_home_text();

  // contests#show time remaining, enable contest @ contests_show.js
  // KTOM REVIEW 4.3.1 | Update the contest clock
  fill_contest_text();
}

$(update_regularly);
setInterval(update_regularly, REFRESH_TIME);
