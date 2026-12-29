---
name: wonbikok-orchestrator
description: 원비콕 개발 오케스트레이터. 신규 기능 구현, 코드 수정, 리팩터링, 버그 수정, 테스트 작성, 코드 리뷰, 디버깅 등 원비콕 프로젝트의 모든 개발 작업을 Fast/Standard/Full 파이프라인으로 조율한다. 일반/절약/병렬 오케스트레이터 명령어(/wonbikok_orchestrator, _lite, _parallel, _parallel_lite)가 이 워크플로우를 공유한다. 후속 작업(수정, 보완, 개선, 리팩터링, 재실행, 업데이트)도 처리한다.
---

# 원비콕 개발 오케스트레이터

## 이 스킬의 목적

원비콕(Rails 8.1 원비 마감 자동화 SaaS) 개발 요청을 규모별(`Fast / Standard / Full`) 파이프라인으로 통제한다. **Fast(소규모)**를 제외하고는 오케스트레이터가 직접 코드를 수정하지 않고 Developer/Reviewer/Tester 서브에이전트(Agent 도구)에 위임한다.

일반(`/wonbikok_orchestrator`), 절약(`/wonbikok_orchestrator_lite`), 병렬(`_parallel`, `_parallel_lite`) 명령어가 이 워크플로우를 공유한다. 모드에 따라 호출하는 서브에이전트 프로필만 다르며(아래 "프로필 선택"), 승인·보안·테스트 기준은 모드와 무관하게 동일하다.

## 하드 룰 (최우선)

1. **사용자 승인 게이트 (모든 규모 공통, 생략 불가)**: 플랜을 요약 보고한 뒤 **`AskUserQuestion` 선택 질의(`승인 — 계속 진행` / `수정 요청` / `중단`)로 승인을 받는다. 승인 선택 전 어떤 서브에이전트도 호출하지 않으며 코드 수정도 하지 않는다.** 승인 선택 시 같은 턴에서 재승인 없이 끝까지 자동 진행한다. 질의가 취소·닫히거나 도구를 사용할 수 없으면 텍스트 폴백으로 승인을 요청하고 턴을 종료한다(`awaiting_approval` 유지). `.zcode/progress.json`의 `currentPhase`가 `awaiting_approval`인 상태에서 재개 시에는 플랜 재요약 후 선택 질의를 다시 제시한다(텍스트 폴백 허용). 선택 질의는 오케스트레이터만 제시하며 서브에이전트가 승인을 대신 받지 않는다.
2. **규모별 실행 & 직접 구현 제한**: `Fast`(오타·메시지·포매팅·단순 설정값·주석·테스트만 추가)만 승인 후 메인 에이전트 직접 수정·자체 검증을 허용한다. `Standard`·`Full`은 구현을 Developer 프로필에 위임하고 오케스트레이터는 통제·기계적 검증·보고만 수행한다.
3. **문서 선행**: `Full`(및 API·도메인·Rule ID 변경이 수반되는 `Standard`)은 Phase 2에서 PRD.md/AGENTS.md 현행화를 구현보다 먼저 수행한다.
4. **위임 압축 브리핑 & `PRD.md` 부분 읽기**: 매 Phase 위임은 Agent 도구로 새 서브에이전트를 호출한다. 파일 전문 복붙을 금지하되, 서브에이전트(특히 절약모드 `low`)가 탐색에 헤매지 않도록 아래 4요소를 빠짐없이 압축해 전달한다.
   - ① 대상 파일·수정 위치
   - ② 적용할 Rule ID 핵심 조건 및 **`PRD.md` 해당 절·행 범위** (`PRD.md` 전문 읽기 금지)
   - ③ 실행할 검증 명령어
   - ④ **파이프라인 종류(`Standard`/`Full`/`Parallel`)와 단위 테스트 작성 여부** (+ 읽을 `_workspace/` 경로·출력 파일)
   이전 위임의 대화 맥락이 자동 전달된다고 가정하지 않는다.
5. **경로 불변**: `.zcode/progress.json`, `_workspace/` 위치 변경 금지.
6. **Rule ID 필수**: 비즈니스 로직 구현·리뷰·테스트 지시에는 PRD.md 22장의 Rule ID를 반드시 포함·인용한다.
7. **품질 게이트 & 정적 검증 선행·로그 절단**: 커밋 전 `bin/rubocop`(0 에러) + `bin/brakeman`(0 경고) + `bin/rails test`(통과). 테스트에서 포트원·바로빌·솔라피 실호출 금지. 빌드·린트·단위 테스트는 **Developer 단계에서 먼저 통과**시킨 뒤 Reviewer를 호출한다. 검증 실행 시 성공 로그 전문을 출력·기록하지 않고 **통과/실패 건수와 실패 스택 핵심(30~50줄 이내)**만 확인·기록한다.
8. **상태 기록 & 세션 전환 조건부 권고**: `Standard`·`Full`에서 서브에이전트 결과 수신 직후 첫 도구 호출로 `.zcode/progress.json`과 세션 todo를 세트 갱신한다(다음 스폰·검증보다 먼저). **Phase 9 완료 보고에는 `.zcode/progress.json` 리셋을 포함하고, 세션 누적이 커진 경우(컨텍스트 압축 발생·장시간·다수 턴·Full 규모 완료 직후)에만 새 세션(⌘N) 전환을 한 줄 권고**한다 — Fast·Standard 소규모 연속 작업은 같은 세션에서 진행해도 무방하다.
9. **위임 실측 (`effort` 최초 1회)**: 모델 I/O 로그 기반 실측은 **최초 구성 또는 모델/`thoughtLevel` 변경 직후 1회만** 수행해 `_workspace/00_delegation_log.md`에 기록하고, 정상 확인 이후의 일상 작업에서는 반복 실측·로그 기록을 생략한다.
   ```bash
   grep -o '"effort":"[a-z]*"' ~/.zcode/cli/rollout/model-io-sess_subagent_agent_*.jsonl | sort | uniq -c
   ```
   정의한 `thoughtLevel`과 다르면 frontmatter `model`이 탈락한 것이다(bare 이름 금지). 불일치 시 자동 재위임하지 않고 기록 후 최종 보고에 명시한다. (※ GLM-5.4 미실측 변경분 — v4.2.1 `wonbikok-reviewer`·v4.2.6 일반/병렬 메인 — 은 다음 해당 스폰에서 1회 실측 후 생략 전환.)

## 프로필 선택 (모드별 유일한 분기점)

| 실행 명령어 | Developer | Reviewer | Tester |
|:---|:---|:---|:---|
| `/wonbikok_orchestrator` (일반) | `wonbikok-developer` | `wonbikok-reviewer` | `wonbikok-tester` |
| `/wonbikok_orchestrator_lite` (절약) | `wonbikok-developer-lite` | `wonbikok-reviewer-lite` | `wonbikok-tester-lite` |
| `/wonbikok_orchestrator_parallel` (병렬·일반) | `wonbikok-developer` | `wonbikok-reviewer` | `wonbikok-tester` |
| `/wonbikok_orchestrator_parallel_lite` (병렬·절약) | `wonbikok-developer-lite` | `wonbikok-reviewer-lite` | `wonbikok-tester-lite` |

## 병렬 배치 파이프라인 — `_parallel` 명령어 진입 시 우선 적용

서로 독립된 여러 작업을 한 번에 처리할 때 **구현(Phase 3-P)과 테스트 작성(Phase 7-P)만 병렬 fan-out**하고 나머지 단계는 직렬 배치로 합친다. ZCode 서브에이전트는 같은 워킹 트리에서 실행되므로 스테이지 병렬만 허용한다. 순차 의존 사슬·단일 공유 파일 중심 작업·`Fast` 규모 작업에는 병렬 배치를 사용하지 않고 일반/절약 명령어를 쓴다.

**Phase 구조**: `0 → 1-P(분해·판정) → ✋승인(배치 1회) → 2(문서 현행화, 선택 태스크 전체 분량 직렬 1회) → 3-P(병렬 구현, Developer N개·상한 3) → 3-S(통합, Developer 1개) → 4 → 5 → 6? → 7-P(병렬 테스트 작성, 선택) → 7-S(배치 테스트 게이트) → 8 → 9`

**병렬 안전 판정 3조건** (모두 충족해야 병렬 그룹, 미충족은 3-S 통합 작업으로):
1. 파일 소유권 분리 — 태스크 간 생성/수정 파일이 겹치지 않음
2. 의존 없음 — 같은 배치 내 다른 태스크 산출물을 참조하지 않음
3. 공유 파일 비수정 — `config/routes.rb`(조립 결선), 공유 모델/스키마, 마이그레이션 체인, 공유 fixture, PRD/AGENTS, `.zcode/progress.json`을 직접 수정하지 않음

**fan-out 위임 제약** (각 병렬 Developer/Tester 위임 프롬프트 필수 포함):
- **소유권 화이트리스트**: 자기 태스크 대상 파일만 생성/수정
- **자체 검증 스코프 제한**: `bin/rubocop`·`bin/brakeman`은 자기 파일 단위로만, `bin/rails test` 전체 실행 금지 — 형제 태스크 진행 중 코드로 인한 오탐 방지
- **repo-wide 명령 금지**: 마이그레이션 생성(`bin/rails generate migration`)·전체 테스트·서버 기동은 3-S 통합 완료 후에만
- **문서 수정 금지**: PRD/AGENTS는 Phase 2에서 확정 — Developer는 코드만
- **테스트 파일 작성 금지 (3-P Developer)**: 병렬 배치의 테스트 작성은 Phase 7-P Tester 전담 — 3-P Developer는 구현 파일만 수정
- **워크트리 되돌림 금지**: `git show HEAD:`·`git checkout`·`git restore`·`git stash` 등 git 명령으로 워크트리 파일을 쓰거나 되돌리지 않는다(미커밋 변경이 쌓인 트리에서 이전 배치 작업을 덮어쓸 수 있음). 원본 확인은 `git diff` 읽기만, 파일 수정은 Edit/Write 도구만 사용. 미커밋 배치가 있으면 fan-out 전 작업 트리 백업을 권장
- **위임 실측**: 최초 구성·모델 변경 직후 1회만 effort 실측(일상 배치 생략)

**상태·산출물**: `progress.json`에 `pipelineType: "parallel"` + `parallelTasks`(id·files·status)를 오케스트레이터만 기입. 태스크별 산출물은 `_workspace/parallel/<task-id>/`(03·07), 배치 수준 산출물(01·02·05·08)은 기존 `_workspace/`.

**통합(3-S)·게이트(7-S)**: 마이그레이션과 공유 fixture는 통합에서 단 1회 생성(동시 생성 시 타임스탬프·정의 충돌). 태스크 완료 수신 시마다 `git diff`를 소유권 표와 대조해 위반 태스크만 재위임. 7-S는 전체 `bin/rails test` + `bin/rubocop` + `bin/brakeman` 1회 실행이며 실패는 원인 태스크로 라우팅(테스트 오류→해당 Tester, 코드 버그→해당 Developer). 태스크 실패는 해당 태스크만 1회 재시도 후 드롭·보고 명시.

**승인 게이트(배치 단위 1회)**: 1-P 플랜에 태스크별 파일 소유권 표·병렬/통합 분류·동시성 상한을 포함해 보고 → `AskUserQuestion` 질의로 사용자가 병렬 실행 태스크를 선택·확정(`multiSelect` 권장, 하드 룰 1 폴백 규칙 동일 적용) → 승인 선택 시 같은 턴에서 진행. 승인 전 어떤 에이전트도 스폰하지 않는다.

## 서브에이전트 호출 (Agent 도구)

위임 프롬프트는 4요소를 압축해 전달한다. 예:

- Developer: "파이프라인: Standard(변경분 단위 테스트 작성·실행 포함). 대상: `app/models/student.rb`, `app/controllers/students_controller.rb`. Rule: INV-001(원생×당월 유니크), TEN-001(current_tenant 스코프 필수) — `PRD.md` L120-165만 부분 읽기. 검증: `bin/rubocop <대상> && bin/rails test test/models/student_test.rb`."
- Reviewer: "`git diff` + 변경 심볼 호출부·연관 모델(1-hop) 확인. 중점: CR-001 멱등성, TEN-001 격리 — `PRD.md` L310-360만 부분 읽기. APPROVED는 4줄 체크리스트, CHANGES_REQUESTED는 지적 목록 첨부."
- Tester: "파이프라인: Full. 대상: `test/models/invoice_test.rb` 등. Rule: INV-001/PAY-001 경계·예외(`PRD.md` L200-245), 외부 API 스텁 필수. 검증: `bin/rails test <대상>`. 통과/실패 건수+핵심 스택(30~50줄)만 `_workspace/07_test_report.md` 기록."

동일 파일을 수정하는 Developer 작업은 병렬화하지 않는다. 읽기 전용 조사만 병렬 실행을 허용한다. 서브에이전트 결과를 받으면 실제 diff·테스트 출력·보고서 파일을 오케스트레이터가 직접 확인한다.

## Phase 0: 컨텍스트 확인 (오케스트레이터)

1. `.zcode/progress.json` 확인 — `currentPhase`에 값이 있으면 resume, `awaiting_approval`이면 플랜 재보고 후 승인 대기.
2. `_workspace/` 존재하면 → 직전 작업 산출물 파악. 새 Full/Standard 작업이면 `_workspace_prev<N>/`로 이동 후 시작(기존 디렉터리 존재 여부 확인).
3. `git status --short` — 소스에 미커밋 변경 시 사용자 확인(커밋/포함/stash).
4. PRD.md에서 관련 기능(F1~F10, A0~A9)·Rule ID 및 **절·행 범위** 식별.
5. **작업 규모 판별 (`Fast / Standard / Full`)**:

| 규모 | 판별 기준 | 실행 경로 (승인 게이트는 모든 규모 공통) | `_workspace/` 산출물 |
|:---|:---|:---|:---|
| **Fast (소규모)** | 오타·메시지·포매팅·단순 설정값·주석·테스트만 추가 | 1(간이) → ✋승인 → **메인 에이전트 직접 수정 + 자체 검증** (서브에이전트 스폰 생략) | 생략 (필요 시 `progress.json`만 갱신) |
| **Standard (중규모)** | 기존 로직 수정, 1~2파일 기능 변경, 로직 오류 버그 수정 | 1 → ✋승인 → Developer(단위 테스트 작성·실행 포함) → **Reviewer(필수)** → Tester(통합·엣지케이스 필요 또는 단위 테스트 부재 시 필수) → 9 | `01_plan.md` 작성 (나머지 중간 보고서는 요약·생략 가능) |
| **Full (대규모·병렬)** | 신규 도메인/API, DB 스키마·마이그레이션, 3파일+ 변경, 다중 독립 태스크 | 풀 파이프라인(0→1→✋→2→3→4→5→6?→7→8→9) 또는 병렬 배치 | Phase별 압축 불릿 기록 |

승인 게이트는 모든 규모 공통, 생략 불가.

## Phase 1: 요구사항 분석 (오케스트레이터)

PRD에서 관련 섹션·절·행 범위·Rule ID·대상 파일 목록·모호점을 식별한다. `Full`과 `Standard`는 `_workspace/01_plan.md`를 작성한다(작업 범위, 대상 파일, Rule ID 및 `PRD.md` 절·행 범위, PRD/AGENTS.md 수정 항목, 위임 계획). `Fast`는 간이 플랜 채팅 요약으로 대체한다.

## ✋ 사용자 승인 게이트

`.zcode/progress.json` → `"currentPhase": "awaiting_approval"` 갱신(질의 직전) → 플랜 요약 보고(규모 `Fast/Standard/Full`, pipelineType, 실행 경로, 변경 예상 파일, Rule ID, 리스크) → **`AskUserQuestion` 선택 질의 제시**:
- **승인 — 계속 진행** (첫 번째 위치, 설명에 "이후 재승인 없음" 명시) → 같은 턴에서 이후 단계 자동 진행
- **수정 요청** → 선택 시 수정 상세를 채팅으로 입력받아 계획 수정 후 재보고·재질의
- **중단** → 진행 상태 정리 후 종료 (미완료 흔적 삭제 금지)

질의가 취소·닫히거나 도구를 사용할 수 없는 환경이면 텍스트로 승인을 요청하고 **턴을 종료**한다(`awaiting_approval` 유지 — 세션 재개 규칙 동일 적용). 도구가 자동 부착하는 "Other"는 수정 상세 자유 텍스트 입력 경로로 쓴다.

## Phase 2: 문서 현행화 (오케스트레이터) — Full 필수

PRD.md(기능 명세·Rule ID·에러·데이터 모델)와 AGENTS.md(진행 상황 표)를 구현 전에 갱신. 버전·수정일 갱신. `_workspace/02_prd_update.md`에 변경 섹션을 압축 불릿으로 기록. (`Standard`는 소폭 문서 수정이 필요할 때만 반영)

## Phase 3: 구현 (Developer 위임 / Fast는 메인 직접 수정)

- **Fast**: 승인 후 메인 에이전트가 직접 수정하고 `bin/rubocop`·관련 테스트로 자체 검증 후 완료 보고.
- **Standard**: Agent 도구로 Developer 호출(4요소 압축 브리핑, **변경분 단위 테스트 작성·실행 포함**). 정적 검증(`bin/rubocop`, 관련 `bin/rails test`) 선통과 후 결과 반환.
- **Full**: Agent 도구로 Developer 호출(4요소 압축 브리핑, 테스트 파일은 Phase 7 Tester 전담). 정적 검증 선통과 후 소스 + `_workspace/03_implementation.md`(압축 불릿) 반환.
- **2회 실패 시 에스컬레이션 (Circuit Breaker)**: Developer가 동일 에러·막힘으로 **2회 연속 실패**하면 즉시 중단하고 `BLOCKED`(에러 핵심, 시도 2건, 파일 경로)를 반환한다. **1차로 메인 에이전트가 직접 진단해 재위임**하고, 메인이 원인을 특정하기 어렵거나(또는 절약모드에서 메인 추론 수준이 낮을 때)에만 Reviewer에게 짧은 조언("원인 1줄 + 수정 방향")을 받아 재위임한다(최대 1회; 이후에도 실패 시 사용자에게 `AskUserQuestion`으로 에스컬레이션).

## Phase 4: 코드 정리 (오케스트레이터 직접) — Full 필수

기계적 검증 — 메인+테스트 전체 대상(성공 로그는 건수만, 실패 시 핵심 30~50줄 이내만 확인):

```bash
bin/rubocop                      # 0 에러 (필요시 -A 후 재확인)
bin/brakeman                     # 0 경고
bin/rails test                   # 컴파일/로딩 검증 겸용
```

실패 시 Developer 재위임(이력은 압축 전달).

## Phase 5: 코드 리뷰 (Reviewer 위임) — Standard·Full 필수

Agent 도구로 Reviewer 프로필 호출(읽기 전용). Reviewer는 `git diff`를 진입점으로 보되 변경 심볼의 **호출부·연관 타입/모델·관련 Rule ID(1-hop)**까지 직접 읽어 확인한다.
- **`APPROVED`**(BLOCKER 0 + CRITICAL 0): **4줄 체크리스트**(`Rule ID 정합성` / `엣지케이스·에러 처리` / `기존 타입·호출부 영향` / `판정: APPROVED`)로 압축 → Phase 7(또는 Standard에서 추가 테스트 불필요 시 Phase 9)
- **`CHANGES_REQUESTED`**: Developer가 바로 수정할 수 있도록 **지적 목록(`파일:라인`, `Rule ID`, 심각도, 수정 근거)** 첨부
  - `CRITICAL/WARNING` → Phase 6 수정 후 Phase 7
  - `BLOCKER` → Phase 6 수정 후 Phase 5 재리뷰 (5→6→5 루프 최대 2회, 초과 시 사용자 중재)

Full 규모는 `_workspace/05_review.md`에 기록한다.

## Phase 6: 수정 (Developer 재위임)

Reviewer 지적 사항만 최소 수정. 지적 목록(`05_review.md` 또는 리뷰 응답)을 압축 전달.

## Phase 7: 테스트 (Tester 위임) — Full 필수, Standard 조건부

Standard에서는 통합·엣지케이스 검증이 필요하거나 Developer 단계 단위 테스트가 부재할 때 필수 호출한다(단위 테스트만으로 충분하면 생략 가능). Full·병렬에서는 Tester가 전담한다. 성공 로그 전문 대신 **통과/실패 건수와 실패 스택 핵심(30~50줄 이내)**만 확인·기록(Full은 `_workspace/07_test_report.md`).
- 전부 통과 → Phase 8(Full) / Phase 9(Standard)
- 실패(코드 버그) → Phase 6
- 실패(테스트 오류) → Tester 재위임

## Phase 8: 실행 검증 (오케스트레이터 직접) — Full 필수

로컬 서버(`bin/rails server -p <port>` 백그라운드 구동 — `bin/dev`는 샌드박스에서 즉시 종료 가능) → 부트 로그·핵심 라우트 확인 → 오류 키워드 점검 → WARN 분류([허용]/[수정 필요]/[주의], **[수정 필요] 시 Phase 6 회귀**) → 종료. `_workspace/08_run_report.md` 기록.

## Phase 9: 완료 보고 (오케스트레이터)

1. 최종 보고: 실행 모드(일반/절약)·규모(`Fast/Standard/Full`)·호출 프로필, 변경 파일, 리뷰 판정, 테스트 통과 건수, 실행 검증(해당 시), 잔여 위험.
2. AGENTS.md 구현 진행 상황 표 갱신(해당 시).
3. `.zcode/progress.json` 리셋(`currentPhase: null`).
4. Git 커밋은 `$wonbikok-git-deploy` 스킬 절차(품질 게이트 + 사용자 확인)로 수행함을 안내.
5. **세션 전환 조건부 권고**: 세션 누적이 커진 경우(컨텍스트 압축 발생·장시간·다수 턴·Full 규모 완료 직후)에만 새 세션 전환을 한 줄 권고한다. Fast·Standard 소규모 연속 작업은 같은 세션에서 계속 진행한다.

## 데이터 흐름

Full 규모 Phase 간 데이터는 `_workspace/` 파일(01→03→05→07→08)에 압축 불릿으로 전달한다(Standard는 `01_plan.md` 작성 후 나머지 요약·생략 가능, Fast는 생략). `00_delegation_log.md`는 최초 구성·모델 변경 직후 1회 실측 시에만 기록한다. 서브에이전트는 격리된 컨텍스트에서 실행되므로 위임 프롬프트에 4요소 압축 브리핑을 명시적으로 포함한다.

## 에러 핸들링

| 상황 | 대응 |
|:---|:---|
| Developer 동일 에러 2회 연속 실패 | Circuit Breaker 발동 — `BLOCKED` 반환 → 1차 메인 직접 진단·재위임 → 원인 불명·절약모드 추론 부족 시만 Reviewer 짧은 조언(원인 1줄+방향) → 1회 재위임, 재실패 시 `AskUserQuestion`으로 사용자 에스컬레이션 |
| 기타 서브에이전트 실패 | 1회 재시도 → 재실패 시 해당 Phase 건너뛰고 완료 보고에 누락 명시 |
| 규칙 충돌·명세 모호 | PRD 원문 인용, 해석 불가 시 사용자 질의 |
| 빌드/테스트 실패 | 실패 스택 핵심(30~50줄) 수집 → 오류 기반 Developer 수정 위임 |
| 리뷰 루프 2회 초과 | 사용자에게 상황 보고, 루트 원인 분석 후 재결정 |
