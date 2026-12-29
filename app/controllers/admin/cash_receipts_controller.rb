# 현금영수증 발행 관리 (PRD 12장 A5 — 발행 대장·실패 모니터링·수동 조치).
#
# - index: 전체 발행 대장(최신순) — 상태·테넌트 필터, 당월 집계(발행 건수·금액).
# - show: 발행 상세 — 오류 코드·재시도 횟수·바로빌 상태, 취소 건 원본 연결 표시(CR-004).
# - retry: 실패 건 재시도 — needs_info는 식별번호 재확정 후 재큐(원장 앱 경로와 동일),
#   failed는 CR-004에 따라 공급자 상태 조회 선행(이미 성공이면 발행 반복 없이
#   동기화만), 미발행이면 IssueJob 재실행. 사유 필수(ADM-001) → 감사 로그 영구 보존.
# - reissue: 서버 장애 복구용 단건 수동 재발행 — retry와 동일한 상태 조회 선행·사유 필수.
#
# ※ 라우트는 3-S 통합(Phase 3-S)에서 결선 — 본 컨트롤러는 controller/action만 정의한다.
# ※ 실바로빌 호출은 운영에서만 유효하며, 호출은 반드시 Barobill 서비스 어댑터·기존 잡 경유.
class Admin::CashReceiptsController < Admin::BaseController
  INDEX_LIMIT = 100

  STATE_FILTERS = %w[all needs_info pending processing issued failed cancel_pending cancelled].freeze

  before_action :set_receipt, only: %i[show retry reissue]

  def index
    base = CashReceipt.order(created_at: :desc, id: :desc)
    base = base.where(tenant_id: params[:tenant_id]) if params[:tenant_id].present?
    base = base.where(state: params[:state]) if params[:state].present? && params[:state] != "all"

    @receipts = base.includes(:tenant).limit(INDEX_LIMIT)
    @tenants = Tenant.order(:id)
    @selected_state = params[:state].presence_in(STATE_FILTERS) || "all"
    @selected_tenant_id = params[:tenant_id]

    # A5 당월 집계 — 발행 완료(issued) 기준 건수·금액(CR-003: issued만 집계)
    month_scope = CashReceipt.where(state: :issued, issued_at: Time.current.beginning_of_month..)
    month_scope = month_scope.where(tenant_id: @selected_tenant_id) if @selected_tenant_id.present?
    @month_count = month_scope.count
    @month_amount = month_scope.sum(:amount)
    @failed_count = CashReceipt.where(state: :failed).count
  end

  def show
    # 취소는 원본 발행과 연결된 별도 취소거래 건(CR-005) — 원본 mgt_key 표시용
    @cancel_target = @receipt.cancelled? || @receipt.cancel_pending? ? @receipt : nil
  end

  # 실패 건 재시도 — CR-004: 공급자 상태 조회 선행, ADM-001: 사유 필수
  def retry
    perform_manual_recovery!(action_kind: :retry)
  end

  # 수동 재발행(서버 장애 복구) — 재시도와 동일한 상태 조회 선행·사유 필수 적용
  def reissue
    perform_manual_recovery!(action_kind: :reissue)
  end

  private

  def set_receipt
    @receipt = CashReceipt.find(params[:id])
  end

  def perform_manual_recovery!(action_kind:)
    reason = required_reason
    return render_reason_missing unless reason
    return render_action_failure(t("admin.cash_receipts.errors.not_retryable")) unless @receipt.retryable?

    # needs_info 선분기 — 원장 앱 경로와 동일하게 식별번호 재확정 후 pending 복귀 확인
    # (needs_info → failed 전이는 상태머신 위반이므로 failed 경로와 섞지 않는다)
    if @receipt.needs_info?
      @receipt.resolve_identity_num!
      unless @receipt.pending?
        return render_action_failure(t("admin.cash_receipts.errors.identity_info_missing"))
      end
      CashReceipt::IssueJob.perform_later(@receipt.id)
      log_admin_action!(action: "cash_receipt_#{action_kind}", target: @receipt, reason: reason,
                        detail: { mgt_key: @receipt.mgt_key, tenant_id: @receipt.tenant_id,
                                  state: @receipt.state, outcome: "needs_info_requeued" })
      return redirect_to admin_cash_receipt_path(@receipt), status: :see_other,
                         notice: t("admin.cash_receipts.notices.requeued")
    end

    service = Barobill::CashReceiptService.from_credentials_with_tenant(@receipt.tenant)
    state_result = service.state(mgt_key: @receipt.mgt_key) # CR-004 공급자 상태 조회 선행

    if state_result.success? && state_result.value[:barobill_state] == 3000
      # 기발행 확인 — 신규 발행 반복 없이 동기화 잡으로 발행 완료 확정(CR-003·CR-004)
      unless @receipt.mark_processing!
        return render_action_failure(t("admin.cash_receipts.errors.not_transitionable_to_processing"))
      end
      CashReceipt::SyncJob.perform_later(@receipt.id)
      outcome = "already_issued_synced"
    else
      # 미발행 — 재발행 큐 실행, retry_count 증가.
      # 조회 실패 시 재큐는 IssueJob#handle_failure의 CR-004 2차 방어(재조회 수렴 확인)에 의존한다.
      @receipt.update!(state: :pending)
      @receipt.increment!(:retry_count)
      CashReceipt::IssueJob.perform_later(@receipt.id)
      outcome = "requeued"
    end

    log_admin_action!(action: "cash_receipt_#{action_kind}", target: @receipt, reason: reason,
                      detail: { mgt_key: @receipt.mgt_key, tenant_id: @receipt.tenant_id,
                                state: @receipt.state, outcome: outcome,
                                provider_state: state_result.success? ? state_result.value[:barobill_state] : nil })

    redirect_to admin_cash_receipt_path(@receipt), status: :see_other,
                notice: t("admin.cash_receipts.notices.#{outcome == "already_issued_synced" ? "synced" : "requeued"}")
  rescue Barobill::Error => e
    render_action_failure(t("admin.cash_receipts.errors.provider_error", message: e.message.to_s.truncate(120)))
  end

  def render_reason_missing
    render_action_failure(t("admin.actions.errors.reason_required"))
  end

  def render_action_failure(message)
    flash.now[:alert] = message
    render :show, status: :unprocessable_entity
  end
end
