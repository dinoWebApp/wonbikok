require "test_helper"

# 약관·정책 버전 관리 모델 테스트 (A9 일부 — PRD L746 버전별 보관).
# 초점: kind 포함 검증, 필수 항목, [kind, version] 유니크(멱등성), latest_for 최신 조회.
class LegalDocumentVersionTest < ActiveSupport::TestCase
  def valid_attributes(overrides = {})
    {
      kind: "terms",
      version: "1.0",
      effective_on: Date.new(2026, 12, 28),
      content: "<p>본문</p>"
    }.merge(overrides)
  end

  test "정상 속성으로 생성된다" do
    doc = LegalDocumentVersion.new(valid_attributes)
    assert doc.valid?
  end

  test "kind는 KINDS에 포함된 값만 허용한다 (이외 kind 거부)" do
    doc = LegalDocumentVersion.new(valid_attributes(kind: "signup_verification"))
    assert_not doc.valid?
    assert doc.errors[:kind].present?
  end

  test "kind·version·content·effective_on 누락 시 거부한다 (presence)" do
    LegalDocumentVersion::KINDS.each do |kind|
      doc = LegalDocumentVersion.new(valid_attributes(kind: kind, version: "", content: "", effective_on: nil))
      assert_not doc.valid?
      assert doc.errors[:version].present?
      assert doc.errors[:effective_on].present?
      assert doc.errors[:content].present?
    end
  end

  test "같은 kind·version 조합은 거부한다 (유니크 — 중복 발행 차단)" do
    LegalDocumentVersion.create!(valid_attributes)
    dup = LegalDocumentVersion.new(valid_attributes)
    assert_not dup.valid?
    assert dup.errors[:version].present?
  end

  test "다른 kind라면 같은 version도 허용한다 (scope 유니크)" do
    LegalDocumentVersion.create!(valid_attributes)
    doc = LegalDocumentVersion.new(valid_attributes(kind: "privacy"))
    assert doc.valid?
  end

  test "latest_for는 effective_on이 가장 최신인 1건을 반환한다" do
    old_doc = LegalDocumentVersion.create!(valid_attributes(version: "1.0", effective_on: Date.new(2026, 12, 28)))
    new_doc = LegalDocumentVersion.create!(
      valid_attributes(
        version: "1.1",
        effective_on: Date.new(2027, 1, 15),
        content: "<p>개정 본문</p>"
      )
    )
    latest = LegalDocumentVersion.latest_for("terms")
    assert_equal new_doc.id, latest.id
    assert_not_equal old_doc.id, latest.id
  end

  test "latest_for는 존재하지 않는 kind에 대해 nil을 반환한다" do
    assert_nil LegalDocumentVersion.latest_for("privacy")
  end
end
