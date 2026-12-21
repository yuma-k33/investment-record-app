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

  test "should get terms without login" do
    get terms_url

    assert_response :success
    assert_select "h1", "利用規約"
    assert_select "a[href=?]", privacy_policy_path,
                  text: "プライバシーポリシー"
  end

  test "should get privacy policy without login" do
    get privacy_policy_url

    assert_response :success
    assert_select "h1", "プライバシーポリシー"
    assert_select "h2", "第1条（取得する情報）"
    assert_select "h2", "第2条（情報の利用目的）"
    assert_select "h2", "第3条（個人情報の安全管理）"
  end

  test "should display legal page links in footer" do
    get root_url

    assert_response :success
    assert_select "footer nav" do
      assert_select "a[href=?]", terms_path,
                    text: "利用規約", count: 1
      assert_select "a[href=?]", privacy_policy_path,
                    text: "プライバシーポリシー", count: 1
    end
  end

  test "should display investment disclaimer in terms" do
    get terms_url

    assert_response :success
    assert_select "h2", "第10条（免責事項）"
    assert_select "li", /投資助言を提供するものでもありません/
    assert_select "li", /投資に関する最終的な判断は、ユーザー自身の責任/
  end

  test "should display contact email on legal pages" do
    email = "investmentrecordapp.support@gmail.com"

    [ terms_url, privacy_policy_url ].each do |url|
      get url

      assert_response :success
      assert_select "a[href=?]", "mailto:#{email}",
                    text: email, count: 1
    end
  end
end
