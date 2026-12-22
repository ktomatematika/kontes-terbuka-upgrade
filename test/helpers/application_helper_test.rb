# KTOM REVIEW 5.2.1 | Exercise helpers and libraries
require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  include ApplicationHelper

  test "row attributes apply to the requested cells without trusting input" do
    html = create_data_row(["<img src=x>", "B"], :th, { scope: "col" }, { class: "head" })
    assert_equal '<tr class="head"><th scope="col">&lt;img src=x&gt;</th><th scope="col">B</th></tr>', html
  end

  test "Markdown outside math is preserved and input HTML remains inert" do
    html = markdown_render('**Hello** $a_b_c$ and \[x_y_z\] <script>alert(1)</script>')
    assert_includes html, "<strong>Hello</strong>"
    assert_includes html, '$a_b_c$'
    assert_includes html, '\[x_y_z\]'
    refute_includes html, "<script"
    refute_includes markdown_render('$<img src=x>$'), "<img"
  end

  test "delimiters at the start, adjacent and unmatched delimiters" do
    assert_equal "", markdown_render("")
    assert_equal '$a_2$$b_3$', markdown_render('$a_2$$b_3$')
    assert_equal '\[a_1\]', markdown_render('\[a_1\]')
    assert_equal '$x_y', markdown_render('$x_y')
    assert_equal '<div class="latex text-justify extra">$x$</div>', latex_and_markdown(:div, '$x$', ["extra"])
    assert_equal '<p class="latex text-justify"></p>', latex_and_markdown(:p, nil)
    refute_respond_to self, :latex_split
  end
end
