require "test_helper"

class StaticPagesControllerTest < ActionDispatch::IntegrationTest
  test "should get top" do
    get root_url
    assert_response :success
    assert_select "h1", "Investment Record App"
  end

  test "should display header and footer" do
    get root_url
    assert_response :success
    assert_select "header", 1
    assert_select "header a", "Investment Record App"
    assert_select "footer", 1
    assert_select "footer nav", 1
  end
end
