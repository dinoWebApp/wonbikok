require "test_helper"

# 약관·정책 버전 관리 렌더 통합 테스트 (A9 일부 — 랜딩 공개 페이지).
# 테스트 DB는 schema.rb 로드 기반이라 마이그레이션 시드가 없으므로 setup에서 직접 생성한다.
class LegalDocumentsRenderTest < ActionDispatch::IntegrationTest
  MARKER = "T3-렌더-마커-9f2ab1"

  test "terms 레코드가 있으면 모델 content(시행일·버전 헤더)를 렌더한다" do
    LegalDocumentVersion.create!(
      kind: "terms",
      version: "9.9-test",
      effective_on: Date.new(2027, 1, 15),
      content: "<p>#{MARKER} 본문</p>"
    )

    get terms_url
    assert_response :success
    assert_match MARKER, @response.body
    assert_match "9.9-test", @response.body
    assert_match "2027-01-15", @response.body
  end

  test "privacy 레코드가 없으면 기존 정적 본문으로 폴백한다" do
    # 테스트 DB에 privacy 시드가 없음을 보장 (latest_for nil → 정적 폴백)
    LegalDocumentVersion.where(kind: "privacy").delete_all

    get privacy_url
    assert_response :success
    assert_select "h1", text: /개인정보처리방침/
    assert_match "시행일 2026-12-28 · 버전 1.0", @response.body
  end

  test "terms·privacy·refund 모두 200으로 렌더된다" do
    # terms만 테스트용 레코드 생성, privacy·refund는 레코드 없음(폴백) — 유/무 혼합
    LegalDocumentVersion.create!(
      kind: "terms",
      version: "8.8-smoke",
      effective_on: Date.new(2026, 12, 28),
      content: "<p>smoke</p>"
    )

    get terms_url
    assert_response :success

    get privacy_url
    assert_response :success

    get refund_url
    assert_response :success
  end
end
