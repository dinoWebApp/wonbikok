# Solapi 네임스페이스 루트 — credentials(:solapi) 단일 읽기 경로.
# 이 파일이 없으면 Solapi 모듈이 빈 채로 늦게 정의되어 Solapi.config가
# NoMethodError가 될 수 있다(클라이언트 파일 로드 순서 의존 — 2026-12-29 실측).
# config_for(:solapi)는 credentials를 병합하지 않아 사용하지 않는다(받을돈 패턴 준용).
module Solapi
  def self.config
    Rails.application.credentials.dig(:solapi) || {}
  end
end
