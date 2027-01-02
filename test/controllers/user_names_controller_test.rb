require "test_helper"

class UserNamesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @other_user = users(:two)
  end

  test "ユーザー名変更画面を表示できる" do
    login_as(@user)

    get edit_user_name_path

    assert_response :success
    assert_select "h1", text: "ユーザー名変更"
    assert_select "input[name='user[name]'][value=?]", @user.name
  end

  test "ユーザー名を変更できる" do
    login_as(@user)

    patch user_name_path, params: {
      user: { name: "変更後のユーザー名" }
    }

    assert_response :see_other
    assert_redirected_to account_settings_path
    assert_equal "変更後のユーザー名", @user.reload.name
    assert_equal "ユーザー名を変更しました", flash[:notice]

    follow_redirect!

    assert_select "p", text: "変更後のユーザー名"
    assert_select "a[href=?]", account_settings_path,
                  text: "変更後のユーザー名"
  end

  test "空のユーザー名では更新できない" do
    login_as(@user)
    original_name = @user.name

    patch user_name_path, params: {
      user: { name: "" }
    }

    assert_response 422
    assert_select "[role='alert'] li"
    assert_equal original_name, @user.reload.name
  end

  test "空白のみのユーザー名では更新できない" do
    login_as(@user)
    original_name = @user.name

    patch user_name_path, params: {
      user: { name: "   " }
    }

    assert_response 422
    assert_equal original_name, @user.reload.name
  end

  test "50文字のユーザー名に変更できる" do
    login_as(@user)
    new_name = "あ" * 50

    patch user_name_path, params: {
      user: { name: new_name }
    }

    assert_redirected_to account_settings_path
    assert_equal new_name, @user.reload.name
  end

  test "51文字のユーザー名では更新できない" do
    login_as(@user)
    original_name = @user.name

    patch user_name_path, params: {
      user: { name: "あ" * 51 }
    }

    assert_response 422
    assert_select "[role='alert'] li"
    assert_equal original_name, @user.reload.name
  end

  test "他のユーザーの情報は変更できない" do
    login_as(@user)
    original_name = @other_user.name

    patch user_name_path, params: {
      id: @other_user.id,
      user: {
        id: @other_user.id,
        name: "変更テスト"
      }
    }

    assert_redirected_to account_settings_path
    assert_equal "変更テスト", @user.reload.name
    assert_equal original_name, @other_user.reload.name
  end

  test "メールアドレスとパスワードは変更できない" do
    login_as(@user)
    original_email = @user.email
    original_digest = @user.password_digest

    patch user_name_path, params: {
      user: {
        name: "変更テスト",
        email: "changed@example.com",
        password: "changedpassword",
        password_confirmation: "changedpassword"
      }
    }

    assert_redirected_to account_settings_path
    assert_equal "変更テスト", @user.reload.name
    assert_equal original_email, @user.email
    assert_equal original_digest, @user.password_digest
  end

  test "未ログインユーザーは変更画面にアクセスできない" do
    get edit_user_name_path

    assert_redirected_to login_path
  end

  test "未ログインユーザーはユーザー名を変更できない" do
    original_name = @user.name

    patch user_name_path, params: {
      user: { name: "不正な変更" }
    }

    assert_redirected_to login_path
    assert_equal original_name, @user.reload.name
  end

  test "アカウント設定へ戻るリンクが表示される" do
    login_as(@user)

    get edit_user_name_path

    assert_select "a[href=?]", account_settings_path,
                  text: "アカウント設定へ戻る"
  end

  test "ユーザー名変更画面はキャッシュされない" do
    login_as(@user)

    get edit_user_name_path

    assert_response :success
    assert_includes response.headers["Cache-Control"], "no-store"
  end

  private

  def login_as(user)
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end
end
