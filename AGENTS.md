# AGENTS.md

이 파일은 ZCode Agent와 원비콕 하네스 서브에이전트가 이 저장소에서 작업할 때 참고할 가이드입니다.

---

## 프로젝트 개요

- **원비콕(WonbiKok)**: 소규모 교습소·공부방 원장을 위한 "원비 납부 안내 → 입금 확인 → 현금영수증 자동 발행" 월간 마감 자동화 B2B SaaS. 1인 개발·운영.
- 핵심 가치: 원장의 매달 반나절 원비 마감을 15분 이내로. 학원 ERP가 아니라 원비 마감에만 집중하는 모바일 퍼스트 도구.
- 이용자: ① 원장(모바일 웹 앱, 메인) ② 학부모(비로그인 청구 링크 페이지) ③ 운영 관리자(1인, 데스크톱 콘솔).
- 외부 연동: **포트원**(정기결제 빌링키·본인인증) / **바로빌**(현금영수증 발급대행 — SOAP, 건당 과금·선불포인트제) / **솔라피**(알림톡 + SMS/LMS 자동 대체발송).

시스템 구성:

```text
Browser (ERB + Turbo + Stimulus, 모바일 웹 우선)
   │
Rails 단일 앱 (Puma)
   ├── 원장 앱 영역        — 인증 세션 기반
   ├── 학부모 공개 페이지   — 예측 불가 토큰 URL, 로그인 없음
   ├── 관리자 콘솔         — 별도 주소·별도 인계(OTP), 데스크톱 우선
   │
   ├── Solid Queue (발송·발행·배치 비동기 — 월 1일/월말 피크 큐 처리)
   ├── Solid Cache / Solid Cable
   │
   └── 외부 API (Active Job + Service 객체로만 호출)
       ├── 포트원 REST v2  — 구독 결제 / 본인인증
       ├── 바로빌 SOAP      — 현금영수증 발급·취소·조회(발급대행)
       └── 솔라피 Messages v4 — 알림톡 / SMS·LMS 대체발송
```

## 기술 스택

- **Ruby 4.0.10** (mise/.ruby-version 고정), **Rails 8.1.4**
- DB: SQLite3 (>= 2.1) — 개발/운영 동일, db/schema.rb 커밋 필수
- 인증: bcrypt(has_secure_password) + Rails 8 세션 — 원장 식별자는 휴대폰번호(Active Record Encryption 암호화)
- 웹서버 Puma + Thruster, 배포 Kamal 2 (config/deploy.yml)
- 프론트: ERB + Hotwire (turbo-rails, stimulus-rails) + Tailwind CSS + Propshaft + importmap-rails (Node/npm 없음)
- 캐시/큐/실시간: solid_cache / solid_queue / solid_cable (DB 기반)
- 테스트: minitest + fixtures (+ capybara, selenium-webdriver 시스템 테스트)
- 정적 분석: RuboCop (rubocop-rails-omakase), Brakeman, bundler-audit
- 상세 규약: **ARCHITECTURE_CONVENTION.md (v1.1.0) 우선 참조**

## 빌드 및 실행 명령어

```bash
bin/setup                 # 의존성 설치 + DB 준비
bin/dev                   # 개발 서버 (Procfile.dev: rails + css/js watch)
bin/rails test            # 전체 테스트
bin/rails test test/models/invoice_test.rb   # 개별 파일
bin/rubocop               # 린트 (0 에러 게이트)
bin/rubocop -A            # 자동 수정
bin/brakeman              # 보안 정적 분석 (0 경고 게이트)
bin/bundler-audit         # 젬 취약점 점검
bin/ci                    # 로컬 CI (Rails 8.1)
bin/kamal deploy          # 프로덕션 배포 (git-deploy 스킬 절차 경유)
```

품질 게이트(커밋/병합/배포 조건): **RuboCop 0 에러 + Brakeman 0 경고 + 테스트 통과**.

## 데이터베이스

| 환경 | DB | 비고 |
|:---|:---|:---|
| development | SQLite (storage/) | 커밋 금지 |
| test | SQLite (in-memory/file) | fixtures 기반 |
| production | SQLite (Docker 볼륨) | Kamal 배포, 일 1회 백업 |

- 마이그레이션: `bin/rails generate migration ...`, db/migrate + schema.rb 커밋 필수.
- 핵심 개체(구현 순서 참고): Tenant(교습소) / User(원장·운영자) / Student / Guardian / Invoice / Payment / CashReceipt / MessageLog / Subscription / SupportTicket / AuditLog — PRD.md 14장 참조.

## 아키텍처

**ARCHITECTURE_CONVENTION.md가 존재하므로 해당 문서를 우선 참조한다.** 요약:

- MVC 단방향: Controller → (Form/Service, 필요 시만) → Model + Scope. 하위 계층은 상위를 모른다.
- Skinny Controller, Fat Model. 모델 비대 시 `app/services/{domain}/`, `app/forms/{domain}/` 로 분리.
- 서버가 HTML 렌더링(ERB). Turbo 규약: 폼 실패 `status: :unprocessable_entity`(422), 성공 리다이렉트 `status: :see_other`(303).
- 요청은 동기, 지연·외부 API 호출은 Active Job(Solid Queue)으로 분리.
- 도메인 분할 = 네임스페이스 단위 (예: `Admin::`, 청구/발행 도메인 모델 그룹).
- Stimulus는 UI 표현만. 클라이언트 상태 최소화.

## 핵심 비즈니스 규칙 (도메인별)

모든 규칙은 **PRD.md 22장 Rule ID 체계**로 관리한다. 코드 작성·리뷰·테스트 시 반드시 해당 Rule ID를 참조한다.

| 접두어 | 도메인 | 핵심 |
|:---|:---|:---|
| TEN | 테넌시·개인정보 | Tenant 단위 격리(서버측 검증), 주민번호 수집 금지, 식별정보 암호화·마스킹, 청구 스냅샷 불변 |
| INV | 청구 | 원생×당월 중복 생성 금지, 확정 후 수정 사유 기록, 취소청구 수납합계 제외 |
| PAY | 수납 | 완납 재처리 차단, 정정은 이력으로, 처리자·시간 기록 |
| CR | 현금영수증 | 발행 유일성(멱등), 자동발행=입금확인 트리거만, 공급자 최종확인 전 성공 표시 금지, 취소는 원본 연결 |
| MSG | 메시지 | 발송 유일성, 알림톡 실패 시 SMS 대체 필수, 재시도 무한반복 금지 |
| LNK | 학부모 공개 페이지 | 예측 불가 토큰, 타 청구·내부정보 노출 금지, 만료 링크 차단 |
| SUB | 구독 | 원생 상한 초과 등록 차단, 결제실패 3회 재시도 후 일시정지 |
| ADM | 관리자 | 파괴적 조치 사유 필수+감사 로그, 개인정보 기본 마스킹 |
| REF | 추천·영업 | 코드 7일 유효·주간 로테이션, 첫 결제 할인 1회 멱등, 수수료 역할 정책·징수액 기준, 직원 스코프 격리, 휴대폰 인증 필수 |

데이터 무결성·멱등성 원칙의 상세는 PRD.md 14장·15장 참조.

## API · 라우팅 컨벤션

- JSON API 중심이 아닌 **ERB 풀스택 앱**. 라우팅은 `resources` 기반 RESTful 관례 준수(예외적 커스텀 라우트만).
- 원장 영역: 인증 세션 기반. 학부모 청구 페이지: 토큰 기반 공개 라우트(예: `/b/{token}`). 관리자: `Admin::` 네임스페이스 + 별도 레이아웃.
- 외부 API(포트원·바로빌·솔라피) 호출과 웹훅 수신은 Service 객체 + 전용 컨트롤러에서만.

## 코딩 컨벤션

- **들여쓰기: 스페이스만 사용(탭 금지). Ruby·JavaScript·HTML·ERB 2칸, 그 외 언어 4칸** — RuboCop(omakase)이 단일 기준.
- 네이밍: Rails 표준 관례(파일 snake_case, 클래스 CamelCase, DB snake_case 복수형 테이블).
- 금지: 뷰에서 DB 직접 쿼리, 컨트롤러에 비즈니스 로직, 외부 API를 Job/Service 밖에서 직접 호출.
- 문구(안내 알림톡 등)는 코드에 하드코딩하지 않고 config/locales/ko.yml 또는 Template 원본 관리 체계로.

## 테스트 전략

- minitest + fixtures. 계층: 모델(검증·도메인) → 통합(컨트롤러·플로우) → 시스템(브라우저 E2E, 필요 시).
- 외부 API(포트원·바로빌·솔라피)는 **테스트에서 실호출 금지** — 스텁/시리얼라이즈된 픽스처 응답으로 대체.
- Rule ID별 정상/경계/예외 시나리오 필수 (wonbikok-test-patterns 스킬 참조).

## 하네스: 원비콕 개발 자동화

**목표:** PRD 비즈니스 규칙과 AGENTS.md 아키텍처를 준수하는 코드의 구현·리뷰·테스트를 자동화한다.

**진입점:** 아래에 해당하는 모든 요청은 오케스트레이터 명령어로 실행한다:
- 일반 모드: `/wonbikok_orchestrator {요청}` — 메인 GLM-5.4 + 일반 프로필(wonbikok-developer/reviewer/tester)
- 절약 모드: `/wonbikok_orchestrator_lite {요청}` — 메인 GLM-5.3-Flash + lite 프로필(-developer-lite/-reviewer-lite/-tester-lite)
- 병렬 배치: `/wonbikok_orchestrator_parallel {태스크 목록}` / `/wonbikok_orchestrator_parallel_lite` — 서로 독립된 여러 작업 일괄 처리. 구현·테스트 작성만 fan-out, 문서·통합·게이트는 직렬(HARNESS_CONVENTION §6.14). 순차 의존 작업·단일 공유 파일 중심 작업은 일반/절약 모드 사용
- 대상: 기능 구현, 코드 수정, 리팩터링, 버그 수정, 코드 리뷰, 테스트 작성, 디버깅, 마이그레이션, 모델/컨트롤러/뷰 설계, 비즈니스 로직 검증, 외부 연동(포트원·바로빌·솔라피) 구현
- 위 작업의 후속 요청 (수정, 보완, 개선, 리팩터링, 재실행, 업데이트)도 동일 명령어로 처리

단, 순수한 문서 내용 확인 질문("~가 무슨 뜻이야?")은 직접 응답 가능.

**승인 게이트:** 오케스트레이터는 플랜 요약 보고 후 `AskUserQuestion` 선택 질의(승인 — 계속 진행/수정 요청/중단)로 사용자 승인을 받는다(HARNESS_CONVENTION §6.13). **승인 선택 전 어떤 Developer/Reviewer/Tester 서브에이전트도 호출하지 않는다.** 승인 선택 시 같은 턴에서 재승인 없이 파이프라인을 자동 진행하며, 질의 취소 시 텍스트 폴백으로 턴을 종료하고 승인을 기다린다.

**배포:** "git 배포", "커밋", "푸시", "배포", "push", "kamal 배포" 요청 시 `$wonbikok-git-deploy` 스킬을 사용하라.

**하네스 구성 요소:** 명령어는 `.zcode/commands/`(일반·절약·병렬 2종 합계 4개), 워크플로우·참조 스킬은 `.zcode/skills/`, 서브에이전트 프로필 6개(일반+lite)는 `.zcode/agents/`, 진행 상태는 `.zcode/progress.json`, 산출물은 `_workspace/`. 적용 버전·예외 요약은 `HARNESS_CONVENTION.md`(v4.2.7), 세부 절은 전역 원본 참조.

**변경 이력:**

| 날짜 | 변경 내용 | 대상 | 사유 |
|------|----------|------|------|
| 2026-10-20 | 초기 하네스 구성 | 전체 | 신규 구축 (HARNESS_CONVENTION v3.2.0 기준) |
| 2026-10-29 | omp→ZCode 하네스 전환 | 전체 | ZCode Desktop 런타임 이전 (HARNESS_CONVENTION v4.0.3 기준) |
| 2026-11-04 | §6.14 병렬 배치 확장 채택 — 명령어 4종·오케스트레이터 스킬 병렬 절·병렬 후보 힌트 | 전체 | HARNESS_CONVENTION v4.1.1 동기화 |
| 2026-11-13 | §6.13 승인 게이트 `AskUserQuestion` 선택 질의 방식 전환(텍스트 폴백 유지) — 명령어 4종·오케스트레이터 스킬(하드 룰 1·✋ 게이트·병렬 승인)·AGENTS.md | 전체 | HARNESS_CONVENTION v4.2.0 동기화 |
| 2026-11-24 | 일반 모드 Reviewer 모델 GLM-5.3 → GLM-5.4 상향 — `wonbikok-reviewer` frontmatter `model`만 변경(§1.4·§9.2) | wonbikok-reviewer | HARNESS_CONVENTION v4.2.1 동기화 |
| 2026-12-03 | `Fast/Standard/Full` 체계 통일·`HARNESS_CONVENTION.md` 1페이지 요약화·`PRD.md` 부분 읽기·Developer 단위 테스트 범위·Reviewer `APPROVED`/`CHANGES_REQUESTED`·2회 실패 1차 메인 진단 Circuit Breaker·`effort` 1회 실측·Phase 9 새 세션 안내·§6.14.5 워크트리 되돌림/테스트 파일 금지 반영 | 전체 | HARNESS_CONVENTION v4.2.5 동기화 |
| 2026-12-21 | 일반·병렬 명령어 메인 모델 GLM-5.3 → GLM-5.4 상향(§1.4·§9.2) + Phase 9 새 세션 고정 안내 → 조건부 권고 완화(§6.10) — 명령어 2종·오케스트레이터 스킬·규약 요약본·AGENTS.md | 전체 | HARNESS_CONVENTION v4.2.6·v4.2.7 동기화 |

## 구현 진행 상황 (로드맵)

PRD.md 18장 로드맵 기준. W1·W2 완료(2026-10-20/21).

| 단계 | 범위 | 상태 |
|:---|:---|:---|
| W1 | 온보딩·사업자 연동(F1), 원생 관리(F2) — 연습 모드 | ✅ 완료 (2026-10-20, 리뷰 APPROVED·테스트 73건 통과·실행검증 통과) |
| W2 | 월간 청구·납부 안내(F3), 솔라피 알림톡, 리마인더(F6) | ✅ 완료 (2026-10-21, 리뷰 지적 12건 수정·테스트 135건 통과·실행검증 통과) |
| W3 | 입금 확인(F4), 현금영수증(F5) + 학부모 청구 링크(F9) | ✅ 완료 — F5 바로빌 연동(2026-11-16, 스파이크 실측·승인번호 수령) + F4+F9 병렬 배치(2026-11-18, 리뷰 루프 1회 APPROVED·테스트 312건 통과·부트 검증 통과) |
| W4 | 대시보드(F7), 구독·결제(F8), 관리자 핵심(A1·A2·A3·A5) | 🔶 진행 중 — **F7·F8·A1·A2·A3 병렬 배치 ✅** (2026-11-18, F8 실결제 SIMULATED·리뷰 루프 1회 APPROVED·테스트 490건 통과·부트 검증 통과) / A5 ⬜ (후속) |
| 추가 | **F10 영업 직원·오피서 추천 시스템** (2026-11-19 추가 기능 — sales 20%/12개월 캡·officer 15%/무기한·첫 결제 20% 할인·휴대폰 알림톡 인증·REF-001~007) | ✅ 완료 (2026-11-19, 리뷰 루프 1회 APPROVED·테스트 592건 통과·부트 검증 통과·PRD v2.8) |
| 병행 | 랜딩페이지(13장) 신규 제작 + 전체 퍼블리싱 리디자인(16장) — uibowl 레퍼런스 기반, 반응형 | ✅ 완료 (2026-11-04, 리뷰 CRITICAL 1·WARNING 4 수정 반영·테스트 174건 통과·실행검증 통과) |
| 병행 | 전체 퍼블리싱 재구성 v2 — 웜 오렌지 에디토리얼(PRD 16.1 v2.4, uibowl 2차 조사: 클래스101 주 레퍼런스) | ✅ 완료 (2026-11-04, 리뷰 APPROVED·테스트 170건 통과·실행검증 통과) |
| 추가 | **PRD 잔여 — A5 현금영수증 발행 관리(관리자)·방문자 IP 보정(CF-Connecting-IP)·약관·정책 버전 관리(A9 일부, LegalDocumentVersion)** (2026-12-29 병렬 배치·절약) | ✅ 완료 (2026-12-29, 리뷰 CHANGES_REQUESTED 5건 수정 반영·테스트 622건 통과·부트 검증 통과·운영 미배포) |

**병렬 배치 후보 조합** (HARNESS_CONVENTION §6.14.11 — 힌트용이며 실행 판정은 Phase 1-P의 3조건이 우선):

- **W3 청크 내 분해 후보**: F4(입금 확인·Payment 도메인) ∥ F9(학부모 청구 링크·공개 페이지 도메인) — 파일 소유권 분리 가능. F5(현금영수증·바로빌 연동)는 바로빌 테스트서버 실발행 스파이크 선행 결과에 의존하므로 F4·F9와 병렬 그룹을 다르게 판정할 것.
- **W4 교차 그룹 후보**: F7(대시보드) ∥ F8(구독·결제) ∥ 관리자 A1·A2·A3(`Admin::` 네임스페이스로 소유권 분리 용이). 단 A5(현금영수증 발행 관리)는 W3 F5 완료에 의존.
- **공통 제약**: 마이그레이션 체인·`config/routes.rb` 결선·`config/locales/ko.yml`·공통 파셜(`app/views/shared/`)은 공유 파일이므로 병렬 태스크에서 직접 수정 금지 — 통합(Phase 3-S)에서 단일 처리.
- 완료 단계(W1·W2·랜딩·퍼블리싱): 후보 없음.

작업 재개 가이드: `.zcode/progress.json`의 currentPhase 확인 → `awaiting_approval`이면 플랜(01_plan.md) 재요약 후 승인 대기 → 이외에는 해당 Phase부터 재개. 상세는 HARNESS_CONVENTION.md §8.2.
