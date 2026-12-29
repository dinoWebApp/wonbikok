require "test_helper"

module Admin
  # A5 관리자 현금영수증 발행 관리 (Rule: CR-003·CR-004·CR-006·ADM-001)
  # 바로빌 실호출 금지 — CashReceiptService#from_credentials_with_tenant을 스텁으로 대체하고
  # BaseService#post_xml을 차단해 네트워크 호출 자체를 금지한다(cash_receipt_issue_job_test 패턴).
  class CashReceiptsControllerTest < ActionDispatch::IntegrationTest
    ADMIN_PASSWORD = "admin-pass-123".freeze
    REASON = "발행 실패 재시도 요청".freeze

    setup do
      @admin = AdminUser.create!(email: "ops@example.com", password: ADMIN_PASSWORD)
      admin_log_in(@admin)

      @tenant, @user = create_owner_user
      @student = create_student_with_guardian(tenant: @tenant)
      @invoice = create_invoice(@tenant, @student, status: :SENT)
      @receipt = CashReceipt.create!(
        tenant: @tenant, invoice: @invoice,
        mgt_key: CashReceipt.build_mgt_key(@invoice, :income_deduction),
        issue_type: :income_deduction, state: :pending,
        amount: @invoice.total_amount, trade_date: Time.current,
        identity_num: "01011112222"
      )
    end

    # ── 인증 가드 ──
    test "비인증 접근은 관리자 로그인으로 리다이렉트된다" do
      reset! # setup의 admin_log_in 세션 폐기
      get admin_cash_receipts_url
      assert_redirected_to new_admin_session_url

      member_route = admin_cash_receipt_url(@receipt)
      get member_route
      assert_redirected_to new_admin_session_url
    end

    # ── index: 발행 대장·필터·당월 집계 ──
    test "관리자는 발행 대장을 조회한다" do
      get admin_cash_receipts_url
      assert_response :ok
      assert_match @receipt.mgt_key, response.body
    end

    test "상태 필터가 동작한다" do
      create_receipt(state: :issued, mgt_key_suffix: "ISS1", issued_at: Time.current)
      get admin_cash_receipts_url, params: { state: "issued" }
      assert_response :ok
      assert_match mgt_key_with_suffix("ISS1"), response.body
      assert_no_match @receipt.mgt_key, response.body
    end

    test "테넌트 필터가 동작한다" do
      other_tenant, _ = create_owner_user(name: "다른 학원", phone_number: "01099998888")
      other_student = create_student_with_guardian(tenant: other_tenant, name: "이수현", phone_number: "01088887777")
      other_invoice = create_invoice(other_tenant, other_student, status: :SENT)
      create_receipt(state: :pending, mgt_key_suffix: "OT1", invoice: other_invoice, tenant: other_tenant)

      get admin_cash_receipts_url, params: { tenant_id: @tenant.id }
      assert_response :ok
      assert_match @receipt.mgt_key, response.body
      assert_no_match mgt_key_with_suffix("OT1"), response.body
    end

    test "당월 집계는 issued 한정으로 표시된다(CR-003)" do
      create_receipt(state: :issued, mgt_key_suffix: "AG1", amount: 100_000, issued_at: Time.current)
      create_receipt(state: :failed, mgt_key_suffix: "AG2", amount: 500_000)

      get admin_cash_receipts_url
      assert_response :ok
      assert_match "100,000", response.body # failed 50만원은 집계 제외
      assert_no_match "600,000", response.body
    end

    # ── retry: needs_info 선분기 ──
    test "needs_info 재시도 — 식별번호 재확정 후 pending 복귀·IssueJob 재큐·감사 로그(CR-004·ADM-001)" do
      @receipt.update!(state: :needs_info, identity_num: nil)

      assert_enqueued_with(job: CashReceipt::IssueJob) do
        post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
      end

      assert_redirected_to admin_cash_receipt_url(@receipt)
      assert_equal "pending", @receipt.reload.state
      assert_equal "01011112222", @receipt.identity_num # resolve_identity_num! 재확정
      assert AuditLog.exists?(admin_user_id: @admin.id, action: "cash_receipt_retry",
                              target_type: "CashReceipt", target_id: @receipt.id,
                              reason: REASON)
    end

    test "needs_info 재시도 — 재확정 실패 시 422·상태 유지·재큐 없음(CR-004)" do
      # 지급증명용이면서 보호자 사업자번호 미비 → resolve 후에도 needs_info 유지
      @receipt.update!(
        state: :needs_info, issue_type: :expense_evidence,
        mgt_key: CashReceipt.build_mgt_key(@invoice, :expense_evidence), identity_num: nil
      )

      assert_no_enqueued_jobs do
        post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
      end

      assert_response :unprocessable_entity
      assert_equal "needs_info", @receipt.reload.state
      assert_nil @receipt.identity_num
      assert_not AuditLog.exists?(action: "cash_receipt_retry", target_id: @receipt.id)
    end

    # ── retry: failed — 공급자 상태 조회 선행(CR-004) ──
    test "failed 재시도 — 조회 3000이면 processing 전환·SyncJob 동기화·감사 로그" do
      @receipt.update!(state: :failed)
      stub_state_result(Barobill::BaseService::Result.ok(value: { barobill_state: 3000 })) do
        assert_enqueued_with(job: CashReceipt::SyncJob) do
          post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
        end
      end

      assert_redirected_to admin_cash_receipt_url(@receipt)
      assert_equal "processing", @receipt.reload.state
      log = AuditLog.find_by(admin_user_id: @admin.id, action: "cash_receipt_retry", target_id: @receipt.id)
      assert_not_nil log
      assert_equal "already_issued_synced", log.detail["outcome"]
    end

    test "failed 재시도 — 3000이지만 processing 전환 실패 시 422·동기화 예약 없음(CR-003 가드 회귀 방지)" do
      @receipt.update!(state: :failed)
      stub_state_result(Barobill::BaseService::Result.ok(value: { barobill_state: 3000 })) do
        force_mark_processing_false(@receipt.id) do
          assert_no_enqueued_jobs do
            post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
          end
        end
      end

      assert_response :unprocessable_entity
      assert_equal "failed", @receipt.reload.state
      assert_not AuditLog.exists?(action: "cash_receipt_retry", target_id: @receipt.id)
    end

    test "failed 재시도 — 조회 실패 시 재큐 허용(IssueJob CR-004 2차 방어 의존)" do
      @receipt.update!(state: :failed, retry_count: 0)
      stub_state_result(Barobill::BaseService::Result.failure(-1000, "조회 실패")) do
        assert_enqueued_with(job: CashReceipt::IssueJob) do
          post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
        end
      end

      assert_redirected_to admin_cash_receipt_url(@receipt)
      assert_equal "pending", @receipt.reload.state
      assert_equal 1, @receipt.retry_count
      log = AuditLog.find_by(admin_user_id: @admin.id, action: "cash_receipt_retry", target_id: @receipt.id)
      assert_equal "requeued", log.detail["outcome"]
    end

    # ── 사유 필수(ADM-001) ──
    test "retry 사유 누락 시 422·감사 로그·큐 모두 없음(ADM-001)" do
      @receipt.update!(state: :failed)

      assert_no_enqueued_jobs do
        post retry_admin_cash_receipt_url(@receipt), params: { reason: "  " }
      end

      assert_response :unprocessable_entity
      assert_equal "failed", @receipt.reload.state
      assert_not AuditLog.exists?(action: "cash_receipt_retry", target_id: @receipt.id)
    end

    test "reissue 사유 누락 시 422·감사 로그 없음(ADM-001)" do
      @receipt.update!(state: :failed)

      assert_no_enqueued_jobs do
        post reissue_admin_cash_receipt_url(@receipt), params: { reason: "" }
      end

      assert_response :unprocessable_entity
      assert_not AuditLog.exists?(action: "cash_receipt_reissue", target_id: @receipt.id)
    end

    # ── reissue: 수동 재발행 — 상태 조회 선행 후 재발행 경로 ──
    test "reissue 사유 있음 — 조회 3000이면 동기화 경로·cash_receipt_reissue 감사 로그" do
      @receipt.update!(state: :failed)
      stub_state_result(Barobill::BaseService::Result.ok(value: { barobill_state: 3000 })) do
        assert_enqueued_with(job: CashReceipt::SyncJob) do
          post reissue_admin_cash_receipt_url(@receipt), params: { reason: REASON }
        end
      end

      assert_redirected_to admin_cash_receipt_url(@receipt)
      assert_equal "processing", @receipt.reload.state
      assert AuditLog.exists?(admin_user_id: @admin.id, action: "cash_receipt_reissue",
                              target_id: @receipt.id, reason: REASON)
    end

    test "retryable 외 상태(issued)는 422로 거부된다" do
      @receipt.update!(state: :issued, issued_at: Time.current,
                       nts_confirm_num: "123456789", barobill_state: 3000)

      assert_no_enqueued_jobs do
        post retry_admin_cash_receipt_url(@receipt), params: { reason: REASON }
      end

      assert_response :unprocessable_entity
    end

    # ── 스텁/차단 헬퍼 ──

    def admin_log_in(admin_user)
      post admin_session_url, params: { admin_session: { email: admin_user.email, password: ADMIN_PASSWORD } }
      post admin_session_otp_url, params: { otp_code: Admin::OtpService.current_code(admin_user) }
    end

    def stub_state_result(result)
      stub_instance = Data.define(:state_response) do
        def state(mgt_key:) = state_response
      end.new(result)
      Barobill::CashReceiptService.singleton_class.class_eval do
        alias_method :original_fcw, :from_credentials_with_tenant
        define_method(:from_credentials_with_tenant) { |_| stub_instance }
      end
      without_network do
        yield
      ensure
        Barobill::CashReceiptService.singleton_class.class_eval do
          alias_method :from_credentials_with_tenant, :original_fcw
          remove_method :original_fcw
        end
      end
    end

    def without_network
      Barobill::BaseService.class_eval do
        alias_method :original_post_xml, :post_xml
        define_method(:post_xml) { |*| raise "네트워크 호출 금지 — 바로빌 실호출 위반" }
      end
      yield
    ensure
      Barobill::BaseService.class_eval do
        alias_method :post_xml, :original_post_xml
        remove_method :original_post_xml
      end
    end

    # 컨트롤러는 find로 새 인스턴스를 로드하므로 모델 클래스 레벨에서만 가드 가능
    def force_mark_processing_false(receipt_id)
      CashReceipt.class_eval do
        alias_method :original_mark_processing, :mark_processing!
        define_method(:mark_processing!) { id == receipt_id ? false : original_mark_processing }
      end
      yield
    ensure
      CashReceipt.class_eval do
        alias_method :mark_processing!, :original_mark_processing
        remove_method :original_mark_processing
      end
    end

    def mgt_key_with_suffix(suffix)
      "CR#{@invoice.id}#{@invoice.target_month.delete('-')}#{suffix}"
    end

    def create_receipt(state:, mgt_key_suffix:, invoice: @invoice, tenant: @tenant, amount: 10_000, issued_at: nil)
      CashReceipt.create!(
        tenant: tenant, invoice: invoice,
        mgt_key: "CR#{invoice.id}#{invoice.target_month.delete('-')}#{mgt_key_suffix}",
        issue_type: :income_deduction, state: state, amount: amount,
        trade_date: Time.current, identity_num: "01011112222",
        issued_at: issued_at, barobill_state: state == :issued ? 3000 : nil
      )
    end
  end
end
