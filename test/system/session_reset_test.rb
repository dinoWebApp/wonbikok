require "application_system_test_case"

# Chrome 158 대응(application_system_test_case.rb) 이후에도 세션 초기화가 쿠키·로컬 저장소를 지우는지 확인한다 (capybara#2865)
class SessionResetTest < ApplicationSystemTestCase
  test "세션 초기화 후 쿠키와 로컬 저장소가 다음 방문으로 남지 않는다" do
    visit root_path
    evaluate_script <<~JS
      document.cookie = "leak=1; path=/";
      localStorage.setItem("leak", "1");
    JS

    Capybara.reset_sessions!

    visit root_path
    assert_not_includes evaluate_script("document.cookie"), "leak=1"
    assert_nil evaluate_script("localStorage.getItem('leak')")
  end
end
