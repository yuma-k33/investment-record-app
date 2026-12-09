require "test_helper"

class CalendarsControllerTest < ActionDispatch::IntegrationTest
  test "should redirect to login when not logged in" do
    get calendar_path

    assert_redirected_to login_path
  end

  test "should get calendar when logged in" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    get calendar_path

    assert_response :success
  end
end
