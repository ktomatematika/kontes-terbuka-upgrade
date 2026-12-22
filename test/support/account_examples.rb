# KTOM REVIEW 5.1.2 | Build account examples
module AccountExamples
  def registration(name = 'Peserta01')
    { username: name, email: "#{name.downcase}@example.invalid", fullname: 'Peserta KTOM',
      school: 'Sekolah Contoh', province_id: Province.find_by!(name: 'Bali').id,
      status_id: Status.find_by!(name: 'Kelas 9').id, referrer_id: Referrer.find_by!(name: 'Teman').id,
      password: 'test-password', password_confirmation: 'test-password', terms_of_service: '1' }
  end

  def member(name = 'Peserta01')
    User.create!(registration(name)).tap(&:enable)
  end

  def latest_path
    URI(Mailgun.deliveries.last.fetch(:link)).request_uri
  end
end
