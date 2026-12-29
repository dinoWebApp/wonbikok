# 법정 고지 문서(모델 관리) 렌더 헬퍼 — A9 일부(PRD L746).
# content는 운영자 전용 입력이지만 html_safe 대신 화이트리스트 sanitize로 완화해
# brakeman XSS 경고(모델 attribute unescaped)를 근본 제거한다. 허용 태그·속성은
# v1.0 시드 본문에 사용된 것으로 한정한다(ALIMTALK·약관 문서 갱신 시 함께 검토).
module LegalDocumentsHelper
  LEGAL_CONTENT_TAGS = %w[
    h1 h2 h3 p br ul ol li strong em span div
    table thead tbody tr td th
  ].freeze

  LEGAL_CONTENT_ATTRIBUTES = %w[class colspan rowspan].freeze

  def render_legal_document_content(content)
    sanitize(content.to_s, tags: LEGAL_CONTENT_TAGS, attributes: LEGAL_CONTENT_ATTRIBUTES)
  end
end
