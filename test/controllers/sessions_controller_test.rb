require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "should get new" do
    get login_path
    assert_response :success
  end

  test "should login with valid credentials" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_redirected_to calendar_path
    assert_equal user.id, session[:user_id]
  end

  test "should not login with invalid password" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "wrongpassword"
    }

    assert_response 422
    assert_nil session[:user_id]
  end

  test "should not login with unknown email" do
    post login_path, params: {
      email: "notfound@example.com",
      password: "password123"
    }

    assert_response 422
    assert_nil session[:user_id]
  end

  test "should logout" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_equal user.id, session[:user_id]

    delete logout_path

    assert_redirected_to root_path
    assert_nil session[:user_id]
  end
end
