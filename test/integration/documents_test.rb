# KTOM REVIEW 5.4.3 | Test completion and documents
require 'test_helper'
require_relative '../support/account_examples'

class DocumentsTest < ActionDispatch::IntegrationTest
  include AccountExamples

  setup do
    @previous_root = Rails.configuration.x.ktom_storage
    @storage = Pathname.new(Dir.mktmpdir('ktom-documents'))
    Rails.configuration.x.ktom_storage = @storage
    @admin = member('Admin01')
    @admin.add_role(:panitia)
    @admin.add_role(:admin)
    @contest = Contest.create!(name: 'KTOM PDF', start_time: 3.hours.ago, end_time: 2.hours.ago,
                               result_time: 1.hour.ago, feedback_time: 1.hour.from_now)
    @participant = member
    @entry = @participant.user_contests.create!(contest: @contest)
    @pdf = Rails.root.join('test/support/a.pdf')
    login(@admin)
  end

  teardown do
    Rails.configuration.x.ktom_storage = @previous_root
    FileUtils.remove_entry_secure(@storage.to_s) if @storage
  end

  def login(user)
    post login_users_path, params: { username: user.username, password: 'test-password' }
  end

  def upload(file = @pdf)
    Rack::Test::UploadedFile.new(file, 'application/pdf')
  end

  test 'original PDF, scheme, report archive and permissions' do
    patch contest_path(@contest), params: { contest: { problem_pdf: upload, marking_scheme: upload } }
    assert_redirected_to contest_path(@contest)
    get ms_pdf_contest_path(@contest)
    assert_equal @pdf.binread, response.body.b
    patch contest_path(@contest), params: { contest: { problem_pdf: upload(Rails.root.join('Gemfile')) } }
    assert_response 422
    assert_equal @pdf.binread, @contest.reload.file_path(:problem_pdf).binread
    patch contest_path(@contest), params: { contest: { problem_pdf: upload, marking_scheme: upload(Rails.root.join('Gemfile')) } }
    assert_response 422
    assert_equal @pdf.binread, @contest.reload.file_path(:problem_pdf).binread
    assert_empty @storage.glob('**/*.bak')
    lp = @contest.long_problems.create!(problem_no: 1, statement: 'Q')
    post upload_report_long_problem_path(lp), params: { long_problem: { report: upload } }
    assert_redirected_to long_problem_long_submissions_path(lp)
    get reports_contest_path(@contest)
    assert_response :success
    assert response.body.b.include?(@pdf.binread)
    login(@participant)
    get problem_pdf_contest_path(@contest)
    assert_equal @pdf.binread, response.body.b
    get ms_pdf_contest_path(@contest)
    assert_response :forbidden
    get reports_contest_path(@contest)
    assert_response :forbidden
  end

  test 'TeX fixture imports once and compile only retains problem counts' do
    2.times do |i|
      post read_problems_contest_path(@contest), params: {
        problem_tex: upload(Rails.root.join('test/support/a.tex')), answers: '5,3', compile_only: i.to_s }
      assert_redirected_to admin_contest_path(@contest)
      assert_equal 14, @contest.short_problems.count
      assert_equal 4, @contest.long_problems.count
      assert_equal '5', @contest.short_problems.find_by!(problem_no: 1).answer
      assert @contest.reload.file_path(:problem_pdf).binread.start_with?('%PDF-')
    end
    post read_problems_contest_path(@contest), params: { problem_tex: upload }
    assert_response 422
  end

  test 'published results PDF is private until release and contains a PDF page' do
    login(@participant)
    get results_contest_path(@contest)
    assert_response :forbidden
    @contest.feedback_questions.create!(question: 'Feedback')
    @contest.update!(result_released: true)
    get results_contest_path(@contest)
    assert_response :success
    assert_equal 'application/pdf', response.media_type
    assert response.body.start_with?('%PDF-')
    assert_includes response.body.b, '/Type /Page'
    @contest.update!(result_released: false)
    get results_contest_path(@contest)
    assert_response :forbidden
  ensure
    FileUtils.rm_f(@contest.results_location)
  end

  test 'organizer image is restricted to own profile' do
    get user_path(@admin)
    assert_select 'img[src*="about-user"]', count: 0
    get edit_user_about_user_path(@admin)
    assert_response :success
    image = Rails.root.join('app/assets/images/logo.png')
    post user_about_user_path(@admin), params: { about_user: { name: 'Admin', description: 'Panitia KTOM', image: upload(image) } }
    assert_redirected_to user_path(@admin)
    follow_redirect!
    assert_select 'p', text: 'Panitia KTOM'
    assert_select 'img[src*="about-user"]', count: 1
    get image_user_about_user_path(@admin)
    assert_equal image.binread, response.body.b
    get portrait_path(@admin.reload.about_user)
    assert_response :success
    assert_equal 'image/png', response.media_type
    width, height = response.body.b[16, 8].unpack('NN')
    assert_operator [width, height].max, :<=, 150
    login(@participant)
    get image_user_about_user_path(@admin)
    assert_response :forbidden
  end

  test 'legacy review reports files, versions and queue classes without replay or writes' do
    @contest.update_columns(problem_pdf_file_name: 'a.PDF', problem_pdf_content_type: 'application/pdf',
                            problem_pdf_file_size: @pdf.size)
    file = @storage.join('contest_files', 'problems', @contest.id.to_s, 'soal.PDF')
    FileUtils.mkdir_p(file.dirname)
    FileUtils.cp(@pdf, file)
    version = LegacyReview::Version.create!(item_type: 'Contest', event: 'update', item_id: @contest.id,
                                             object: 'opaque history')
    old = ContestJob.create!(queue: "contest_#{@contest.id}", handler: 'opaque legacy task')
    report = LegacyReview.new(@storage).report
    item = report[:files].find { |row| row[:id] == @contest.id && row[:field] == :problem_pdf }
    assert_equal 'rename', item[:status]
    assert_equal Digest::SHA256.file(@pdf).hexdigest, item[:sha256]
    assert_equal 1, report[:legacy_jobs]['contest']
    assert_equal 1, report[:versions][['Contest', 'update']]
    assert_equal 'opaque history', version.reload.object
    assert_equal 'opaque legacy task', old.reload.handler
    assert file.file?
    refute file.sub_ext('.pdf').exist?
  end
end
