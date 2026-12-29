require "test_helper"

# 방문자 IP 보정(resolved_visitor_ip) 테스트 — CF-Connecting-IP 헤더 우선 사용
# 대상: app/controllers/concerns/authentication.rb
class VisitorIpTest < ActionDispatch::IntegrationTest
  test "CF-Connecting-IP 헤더가 있으면 세션 ip_address에 헤더 값이 기록된다" do
    _tenant, user = create_owner_user

    post session_url, params: { session: { phone_number: user.phone_number, password: "password123" } },
      headers: { "CF-Connecting-IP" => "203.0.113.77" }

    assert_response :redirect
    session_record = user.sessions.order(:created_at).last
    assert_not_nil session_record
    assert_equal "203.0.113.77", session_record.ip_address
  end

  test "헤더가 없으면 세션 ip_address에 request.remote_ip(기본 127.0.0.1)가 기록된다" do
    _tenant, user = create_owner_user

    post session_url, params: { session: { phone_number: user.phone_number, password: "password123" } }

    assert_response :redirect
    session_record = user.sessions.order(:created_at).last
    assert_not_nil session_record
    assert_equal "127.0.0.1", session_record.ip_address
  end
end
