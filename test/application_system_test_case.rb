require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Phase 7(랜딩·퍼블리싱)부터 시스템 테스트 도입 — 원장 핵심 플로우가 늘어날 때만 추가 권장(스킬 원칙)
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1280, 800 ]
end

# Chrome 158이 CDP Storage.clearDataForOrigin의 와일드카드 origin("*")을 거부해서 Capybara 3.40.0의 세션
# 초기화가 깨지는 문제(capybara#2865). 수정 PR #2868과 같은 대체 경로를 쓰며, 수정 버전이 나오면 이 모듈을 제거한다.
require "capybara/selenium/driver"

module ChromeStorageClearWithoutWildcardOrigin
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    begin
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      # 쿠키는 전체를 지우고, 로컬 저장소는 테스트 서버의 실제 origin 기준으로 지운다
      execute_cdp("Network.clearBrowserCookies")
      origin = Capybara.current_session.server&.base_url
      execute_cdp(cmd, params.merge(origin: origin)) if origin
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageClearWithoutWildcardOrigin)
