require "test_helper"

# 법정 고지 문서(이용약관·개인정보처리방침·환불·해지 정책) 공개 렌더·푸터 링크 테스트 (PRD 13.8·18장).
# 카카오톡 채널 심사(사업자-채널 연관성)도 홈페이지 푸터의 사업자 정보를 본다 — 2026-12-28 반려 대응.
class LegalPagesTest < ActionDispatch::IntegrationTest
  test "법정 고지 3개 페이지가 비인증 공개로 렌더된다" do
    get terms_url
    assert_response :success
    assert_select "h1", text: /이용약관/

    get privacy_url
    assert_response :success
    assert_select "h1", text: /개인정보처리방침/

    get refund_url
    assert_response :success
    assert_select "h1", text: /환불·해지 정책/
  end

  test "랜딩 푸터에 법정 고지 링크와 사업자 정보가 노출된다" do
    get root_url
    assert_response :success
    assert_select "footer a[href=?]", terms_path, text: "이용약관"
    assert_select "footer a[href=?]", privacy_path, text: "개인정보처리방침"
    assert_select "footer a[href=?]", refund_path, text: "환불·해지 정책"
    # 사업자-채널 연관성 확인용 — 상호·대표·등록번호가 푸터에 그대로 보여야 한다
    assert_match "벨로루프", @response.body
    assert_match "김건준", @response.body
    assert_match "539-14-03399", @response.body
  end
end
