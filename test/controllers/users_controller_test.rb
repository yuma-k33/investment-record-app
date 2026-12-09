require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "should get new" do
    get new_user_path
    assert_response :success
  end

  test "should create user" do
    assert_difference("User.count", 1) do
      post users_path, params: {
        user: {
          name: "登録テスト",
          email: "newuser@example.com",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_response :redirect
  end

  test "should not create user with invalid params" do
    assert_no_difference("User.count") do
      post users_path, params: {
        user: {
          name: "",
          email: "",
          password: "",
          password_confirmation: ""
        }
      }
    end

    assert_response 422
  end
end
