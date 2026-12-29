# 약관·정책 버전 관리 (A9 일부 — PRD L746: 이용약관·개인정보처리방침 버전별 보관,
# 변경 시 고지 수단(공지+알림톡)은 후속 연동 범위)
class LegalDocumentVersion < ApplicationRecord
  KINDS = %w[terms privacy refund].freeze

  validates :kind, presence: true, inclusion: { in: KINDS }
  validates :version, presence: true
  validates :effective_on, presence: true
  validates :content, presence: true
  validates :version, uniqueness: { scope: :kind }

  # 해당 종류의 최신 시행 문서 1건 (없으면 nil — 뷰는 nil 시 기존 정적 본문 폴백)
  def self.latest_for(kind)
    where(kind: kind).order(effective_on: :desc, created_at: :desc).first
  end
end
