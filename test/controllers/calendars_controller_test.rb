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
    assert_select "h1", text: "カレンダー"
    assert_select 'div[data-controller="calendar"]', count: 1
    assert_select "a[href=?]", positions_path, text: "取引履歴"
    assert_select "a[href=?]", new_position_path, text: "＋ ポジション登録"
  end
end
