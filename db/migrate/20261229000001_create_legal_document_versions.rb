# 법정 고지 문서 버전 관리 (A9 일부 — 이용약관·개인정보처리방침·환불정책 버전별 보관).
# v1.0 시드 본문은 _workspace/parallel/t3_legal_versions/v1_seed_content.md 원본과 동일하게 유지.
class CreateLegalDocumentVersions < ActiveRecord::Migration[8.1]
  def change
    create_table :legal_document_versions do |t|
      t.string :kind, null: false
      t.string :version, null: false
      t.date :effective_on, null: false
      t.text :content, null: false

      t.timestamps
    end
    add_index :legal_document_versions, %i[kind version], unique: true

    reversible do |dir|
      dir.up do
        {
          "terms" => TERMS_CONTENT,
          "privacy" => PRIVACY_CONTENT,
          "refund" => REFUND_CONTENT
        }.each do |kind, content|
          LegalDocumentVersion.create!(
            kind: kind,
            version: "1.0",
            effective_on: Date.new(2026, 12, 28),
            content: content
          )
        end
      end
    end
  end

  TERMS_CONTENT = <<~HTML.freeze
    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제1조 (목적)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이 약관은 "원비콕" 서비스(이하 "서비스")를 이용하는 교습소·공부방 운영자(원장, 이하 "이용자")와 서비스 제공자인 벨로루프(이하 "회사") 간의 서비스 이용 조건과 절차, 양측의 권리·의무를 정합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제2조 (정의)</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li>"서비스": 회사가 제공하는 원비 납부 안내·입금 확인·현금영수증 발행 자동화 도구 "원비콕"</li>
      <li>"이용자": 서비스에 회원가입하여 운영하는 교습소·공부방(이하 "교습소")의 원장</li>
      <li>"테넌트": 이용자가 서비스에서 관리하는 자신의 교습소 단위 공간. 테넌트 단위로 데이터가 격리됩니다.</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제3조 (약관의 효력과 변경)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이 약관은 서비스 화면에 게시하여 효력이 발생합니다. 회사는 약관을 변경할 수 있으며, 변경 시 적용일과 변경 사유를 서비스 공지와 알림톡으로 미리 고지합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제4조 (이용 계약의 체결)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이용자는 휴대폰번호 인증을 통해 가입하고, 교습소의 사업자 정보(상호·사업자등록번호·주소)를 입력하여 이용 계약을 체결합니다. 가입 즉시 30일 무료 체험이 시작됩니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제5조 (서비스의 내용)</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li>월간 원비 청구서 생성 및 학부모 납부 안내(알림톡, 실패 시 SMS·LMS 대체발송)</li>
      <li>학부모용 비로그인 청구 확인 링크 제공</li>
      <li>입금 확인 및 미납·완납 관리, 리마인더 발송</li>
      <li>현금영수증 발급·취소(발급대행사 연동)</li>
      <li>마감 현황 대시보드</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제6조 (무료체험과 요금)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      서비스는 가입일부터 30일간 무료로 이용할 수 있습니다. 플랜과 요금은 서비스 내 요금 안내에 따르며, 유료 결제 개시 시점과 요금은 사전 고지 후 적용됩니다. 현재는 파일럿 기간으로 무료 운영 중입니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제7조 (이용자의 의무)</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li>자신의 교습소에 관한 실제 정보만 입력합니다.</li>
      <li>학생·학부모 개인정보를 서비스에 입력·발송에 이용할 수 있는 적법한 처리 근거(안내 목적 고지·동의 등)를 이용자가 확보해야 합니다.</li>
      <li>타인의 계정·정보를 무단으로 이용하거나 서비스의 안정적 운영을 방해해서는 안 됩니다.</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제8조 (이용자 데이터)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      테넌트에 입력한 데이터(원생·청구·수납·현금영수증 정보)는 이용자의 것입니다. 회사는 서비스 제공 목적 외에 사용하지 않습니다. 해지 시 이용자 요청에 따라 전체 데이터를 내보내기로 제공한 뒤 파기합니다(현금영수증 발행 이력은 세무 증빙 대응을 위해 5년 보관).
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제9조 (서비스의 변경·중단)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      회사는 서비스의 전부 또는 일부를 변경·중단할 수 있으며, 중대한 변경·중단은 사전에 고지합니다. 다만 천재지변 등 부득이한 경우는 사후에 고지할 수 있습니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제10조 (책임의 한계)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      회사는 서비스 제공에 합리적인 노력을 다합니다. 발행 불능·결제 오류 등 회사 귀책 사유가 발생한 경우 환불·해지 정책에 따라 구제합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제11조 (계약의 해지)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이용자는 언제든 서비스를 해지할 수 있습니다. 해지 절차와 데이터 처리는 환불·해지 정책과 개인정보처리방침을 따릅니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">제12조 (준거법과 분쟁)</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이 약관에 정하지 않은 사항은 관계 법령과 일반 상관례를 따릅니다. 서비스 이용과 관련한 분쟁은 전자상거래 등 관계 법령이 정하는 바에 따라 해결합니다.
    </p>

    <p class="mt-10 text-xs text-muted">문의: wonbikok@veloloop.kr ㅣ 070-8064-0120</p>
  HTML

  PRIVACY_CONTENT = <<~HTML.freeze
    <p class="mt-6 text-[15px] leading-relaxed text-ink">
      벨로루프(대표 김건준, 이하 "회사")는 "원비콕" 서비스를 제공하며 개인정보보호법 등 관계 법령을 준수합니다. 본 방침은 서비스가 처리하는 개인정보의 항목·목적·보유기간과 이용자의 권리를 안내합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">1. 수집·이용하는 개인정보</h2>
    <table class="mt-4 w-full border-collapse text-sm">
      <thead>
        <tr>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">구분</th>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">항목</th>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">목적</th>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">보유기간</th>
        </tr>
      </thead>
      <tbody class="text-muted">
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">원장(회원)</td>
          <td class="border-b border-line p-2 align-top">휴대폰번호(암호화 저장), 비밀번호(일방향 해시), 교습소 사업자 정보(상호·사업자등록번호·주소)</td>
          <td class="border-b border-line p-2 align-top">회원 식별·인증, 서비스 제공</td>
          <td class="border-b border-line p-2 align-top">탈퇴 시까지</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">학생·학부모</td>
          <td class="border-b border-line p-2 align-top">학생 이름, 학부모 이름·휴대폰번호(암호화 저장·화면 마스킹), 청구·수납 내역, 현금영수증 발행 정보(소득공제용 휴대폰번호 또는 지급증명용 사업자등록번호 포함)</td>
          <td class="border-b border-line p-2 align-top">원비 청구·수납 관리, 납부 안내 발송, 현금영수증 발행</td>
          <td class="border-b border-line p-2 align-top">서비스 해지 시까지(현금영수증 발행 이력은 5년)</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">파일럿 신청</td>
          <td class="border-b border-line p-2 align-top">신청 시 입력한 이름·연락처 등</td>
          <td class="border-b border-line p-2 align-top">파일럿 모집·안내</td>
          <td class="border-b border-line p-2 align-top">모집 목적 달성 시까지</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">접속 기록</td>
          <td class="border-b border-line p-2 align-top">IP 주소, 접속 일시, 관리자 조치 이력(사유·처리 결과 포함)</td>
          <td class="border-b border-line p-2 align-top">부정 이용 방지, 서비스 안정성, 감사 추적</td>
          <td class="border-b border-line p-2 align-top">조치 이력은 영구 보존, 그 외 일정 기간</td>
        </tr>
      </tbody>
    </table>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      회사는 주민등록번호를 수집하지 않습니다. 현금영수증 소득공제용은 휴대폰번호, 지급증명용은 사업자등록번호만을 받습니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">2. 개인정보의 암호화·보호 조치</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li>휴대폰번호 등 식별 정보는 암호화하여 저장하고, 화면에는 마스킹하여 표시합니다.</li>
      <li>비밀번호는 일방향 해시로 저장합니다.</li>
      <li>교습소(테넌트) 단위로 데이터가 격리되어 다른 교습소가 서로의 데이터에 접근할 수 없습니다.</li>
      <li>개인정보 열람 등 관리자의 조치는 사유와 함께 이력으로 영구 보존됩니다.</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">3. 처리 위탁</h2>
    <table class="mt-4 w-full border-collapse text-sm">
      <thead>
        <tr>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">수탁사</th>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">위탁 업무</th>
          <th class="border-b border-line p-2 text-left font-semibold text-ink">제공 정보</th>
        </tr>
      </thead>
      <tbody class="text-muted">
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">솔라피</td>
          <td class="border-b border-line p-2 align-top">알림톡·SMS/LMS 발송</td>
          <td class="border-b border-line p-2 align-top">수신자 휴대폰번호, 발송 메시지 내용</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">바로빌</td>
          <td class="border-b border-line p-2 align-top">현금영수증 발급·취소(발급대행)</td>
          <td class="border-b border-line p-2 align-top">발행에 필요한 소득자 정보(신분확인번호·지급액 등)</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">포트원</td>
          <td class="border-b border-line p-2 align-top">구독 결제(유료 결제 개시 시)</td>
          <td class="border-b border-line p-2 align-top">카드 정보는 포트원이 직접 처리하며, 회사는 결제 식별자만 보관</td>
        </tr>
        <tr>
          <td class="border-b border-line p-2 align-top text-ink">Cloudflare</td>
          <td class="border-b border-line p-2 align-top">웹 트래픽 전송·보호</td>
          <td class="border-b border-line p-2 align-top">접속 트래픽</td>
        </tr>
      </tbody>
    </table>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">4. 개인정보의 파기</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      보유기간이 끝나거나 처리 목적이 달성되면 해당 개인정보를 지체 없이 파기합니다. 서비스 해지 시 이용자 요청에 따라 전체 데이터를 내보내기로 제공한 뒤 파기하며, 백업본도 보유 기간 경과 후 순차 삭제합니다. 현금영수증 발행 이력은 세무 증빙 대응을 위해 5년 보관합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">5. 쿠키의 운용</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      서비스는 로그인 상태 유지에 필요한 필수 쿠키만 사용하며, 광고·행태 추적용 쿠키는 사용하지 않습니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">6. 이용자의 권리</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이용자와 학부모는 자신의 개인정보에 대해 열람·정정·삭제·처리정지를 요구할 수 있습니다. 아래 문의처로 요청하면 회사는 본인 확인 후 지체 없이 조치합니다. 원장은 서비스 내에서 학부모 데이터를 직접 조회·수정·삭제할 수 있고, 해지 시 전체 데이터 내보내기를 제공받습니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">7. 방침의 변경</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      본 방침을 변경할 때는 시행일과 변경 내용을 서비스 공지와 알림톡으로 고지합니다. 변경 전 버전은 버전별로 보관됩니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">8. 문의처</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      개인정보 보호 담당: 벨로루프 ㅣ wonbikok@veloloop.kr ㅣ 070-8064-0120
    </p>
  HTML

  REFUND_CONTENT = <<~HTML.freeze
    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">1. 현재 운영 방식</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      서비스는 현재 파일럿 기간으로 무료 운영 중이며 유료 결제가 발생하지 않습니다. 유료 결제 개시 시점에는 본 정책을 갱신하고 사전 고지합니다.
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">2. 환불 규정 (유료 결제 개시 후 적용)</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li><strong class="text-ink">서비스 귀책</strong>(결제 오류, 현금영수증 발행 불능 등): 결제 금액 전액 환불</li>
      <li><strong class="text-ink">연간 결제</strong>: 해지 시 잔여 개월 기준 일할 환불</li>
      <li><strong class="text-ink">이용자 귀책(월 결제)</strong>: 당월 내 환불 규정은 유료 결제 개시 전 법률 검토를 거쳐 확정·고지하며, 그 전까지 보수적으로 운영합니다.</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">3. 해지</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      이용자는 언제든 서비스를 해지할 수 있습니다. 해지는 서비스 내 설정 또는 고객 문처(wonbikok@veloloop.kr ㅣ 070-8064-0120)로 요청합니다. 해지 시 이용자 요청에 따라 전체 데이터를 내보내기로 제공한 뒤 파기합니다(현금영수증 발행 이력은 5년 보관).
    </p>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">4. 환불 처리 절차</h2>
    <ul class="mt-3 list-disc space-y-1 pl-5 text-[15px] leading-relaxed text-ink">
      <li>환불 요청 접수 → 사유 기록 → 정책 분기에 따른 환불액 산정 → 처리 확정</li>
      <li>환불 처리 후 구독 상태에 즉시 반영되고, 확인 알림톡이 발송됩니다.</li>
    </ul>

    <h2 class="mt-10 border-t border-line pt-6 text-lg font-bold text-ink">5. 문의</h2>
    <p class="mt-3 text-[15px] leading-relaxed text-ink">
      환불·해지 관련 문의: wonbikok@veloloop.kr ㅣ 070-8064-0120
    </p>
  HTML
end
