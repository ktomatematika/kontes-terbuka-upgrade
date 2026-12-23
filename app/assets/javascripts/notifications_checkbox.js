// KTOM REVIEW 4.4.4 | Save notification preferences
$(function() {
  var preferences = $('#preferences');
  if (!preferences.length || !window.fetch) return;

  preferences.on('change', '.notifications-checkbox', async function() {
    var box = this;
    if (box.disabled) return;

    var enabled = box.checked;
    var status = $(box).siblings('.preference-status');
    box.disabled = true;
    status.text('Menyimpan…');
    try {
      var response = await fetch(enabled ? box.dataset.create : box.dataset.delete, {
        method: enabled ? 'POST' : 'DELETE',
        headers: {
          'X-CSRF-Token': $('meta[name="csrf-token"]').attr('content'),
          'Accept': 'application/json'
        },
        body: new URLSearchParams({ notification_id: box.value }),
        redirect: 'error'
      });
      // KTOM REVIEW 4.4.4
      if (response.status !== 204) throw new Error('Preference was not confirmed');
      box.defaultChecked = enabled;
      status.text(enabled ? 'Notifikasi berhasil dibuat!' : 'Notifikasi berhasil dibuang!');
    } catch (error) {
      box.checked = box.defaultChecked;
      status.text('Perubahan belum dikonfirmasi. Muat ulang untuk memeriksa pengaturan.');
    } finally {
      box.disabled = false;
    }
  });
  // KTOM REVIEW 4.4.4
  preferences.find('.preference-fallback').prop('hidden', true);
  preferences.find('.preference-control').prop('hidden', false);
});
