require "test_helper"

# 관리자 로그인 전체 흐름 회귀 테스트: 1단계 비밀번호 → 2단계 OTP → 대시보드 (PRD 12장 A0).
# 실제 운영 계정을 건드리지 않도록 테스트 전용 임시 계정으로 수행하며,
# teardown에서 감사 로그를 먼저 정리한다(audit_logs FK — 계정 삭제 전 자식 정리 필수).
class AdminLoginFlowTempTest < ActionDispatch::IntegrationTest
  TEMP_EMAIL = "temp-admin-flow@wonbikok.local"
  TEMP_PASSWORD = "temp-flow-pass-123"

  setup do
    @admin = AdminUser.create!(email: TEMP_EMAIL, password: TEMP_PASSWORD)
  end

  teardown do
    # 감사 로그(login_failure 등)가 FK로 계정을 참조 — 자식부터 정리해야 삭제된다
    AuditLog.where(admin_user_id: @admin&.id).delete_all
    AdminUser.find_by(email: TEMP_EMAIL)&.destroy!
  end

  test "비밀번호 1단계 → OTP 2단계 → 대시보드 진입 전체 흐름" do
    # 1단계: 이메일+비밀번호 — OTP 단계 폼으로 진행
    post admin_session_url, params: { admin_session: { email: TEMP_EMAIL, password: TEMP_PASSWORD } }
    assert_response :success # OTP 폼 렌더
    assert_select "form[action*=?]", admin_session_otp_path

    # 2단계: 현재 TOTP 코드(±1 스텝 허용은 서비스 내부) — 실제 검증 로직 경유
    code = Admin::OtpService.current_code(@admin.reload)
    post admin_session_otp_url, params: { otp_code: code }
    assert_redirected_to admin_dashboard_path

    follow_redirect!
    assert_response :success # 대시보드 렌더 = 최종 로그인 성공
  end

  test "잘못된 OTP는 거부된다" do
    post admin_session_url, params: { admin_session: { email: TEMP_EMAIL, password: TEMP_PASSWORD } }
    assert_response :success

    post admin_session_otp_url, params: { otp_code: "000000" }
    assert_response :unprocessable_entity # 실패 시 OTP 폼 재렌더(잠금 아님 — 실패 1회)
    assert_select "form[action*=?]", admin_session_otp_path
  end
end
