# harness_audit.md — 하네스 동기화 감사 기록 (모드 C)

- 실행일: 2026-11-24
- 대상: 전역 하네스 수정(HARNESS_CONVENTION v4.2.0 → v4.2.1)의 프로젝트 로컬 적용
- 승인: 사용자가 변경 계획 승인(AskUserQuestion 선택 질의). 오케스트레이터 없이 오케스트레이터 본인이 직접 수정(사용자 지시)

## 변경 원본 (전역, 2026-11-23 수정)

- v4.2.1: 일반 모드 Reviewer 모델을 GLM-5.3 → GLM-5.4로 상향(§1.4 모델 프로필 표·§9.2 6단계).
  메인·Developer·Tester와 절약 모드 프로필은 기존 유지.
- 전역 메타 스킬($harness) §3.3·§3.4 표 동기화. GLM-5.4 미제공 계정의 예외 처리 지침 신설.

## 감사 결과

| 항목 | 경로 | 상태 | 조치 |
|---|---|---|---|
| 규약 사본 | `HARNESS_CONVENTION.md` | 불완전 (v4.2.0, 전역과 6곳 상이) | v4.2.1 사본으로 교체 |
| 일반 Reviewer 모델 | `.zcode/agents/wonbikok-reviewer.md` | 불완전 (`GLM-5.3`) | `GLM-5.4`로 변경 |
| 규약 버전 표기·변경 이력 | `AGENTS.md` | 불완전 (v4.2.0) | v4.2.1 표기, 이력 행 추가 |
| 메인 모델(명령어 4종)·나머지 프로필 5개 | `.zcode/commands/`, `.zcode/agents/` | 정상 | 변경 없음 (이번 개정 범위 밖) |
| 오케스트레이터 스킬·승인 게이트 3곳·병렬 후보 블록 | `.zcode/skills/`, `AGENTS.md` | 정상 | 변경 없음 |
| 플러그인·OMP 흔적 | `.zcode/` | 없음 | 없음 |
| GLM-5.4 사용 가능 여부 | 계정 모델 목록 | 정상 (`low`·`high`·`max`) | 예외 처리 불필요 |

## 변경 사항

1. `HARNESS_CONVENTION.md` — 전역 v4.2.1 사본으로 교체(프로젝트 전용 예외 규칙은 없었음 — 기존 사본도 전역 v4.2.0과 동일).
2. `.zcode/agents/wonbikok-reviewer.md` — frontmatter `model`만 `GLM-5.3` → `GLM-5.4`. `thoughtLevel: high`와 본문은 무변경.
3. `AGENTS.md` — 하네스 구성 요소의 규약 버전 v4.2.0 → v4.2.1, 변경 이력표에 2026-11-24 행 추가.

## 검증 결과

- 규약 사본 체크섬: 전역과 일치(`da137afb96ba1ab9df20a570baa93ed2`).
- 프로필 6개 frontmatter YAML 파싱 통과, v4.2.1 §3.4 표와 전부 일치:
  developer GLM-5.3-Flash/high · reviewer GLM-5.4/high · tester GLM-5.3-Flash/high ·
  developer-lite Flash/low · reviewer-lite Flash/high · tester-lite Flash/low.
- 명령어 4종 메인 모델 무변경(일반·병렬 GLM-5.3, 절약·병렬 절약 GLM-5.3-Flash) — 규약대로.
- Reviewer를 GLM-5.3로 적은 잔존: 없음(AGENTS.md 126행의 "메인 GLM-5.3"은 메인 모델 표기라 정상).

## 미검증·후속

- Reviewer가 실제로 GLM-5.4로 구동되는지는 아직 실측하지 못함 — 다음 오케스트레이터 실행의 Phase 5(리뷰)에서
  모델 I/O 로그로 확인해 `_workspace/00_delegation_log.md`에 기록한다.
- 명령어·에이전트 발견은 세션 시작 시 스캔되므로 새 세션에서 적용 여부를 확인한다.

## 커밋 게이트 경위 (2026-11-24)

첫 시도에서 게이트 3종이 모두 실행되지 않았다. 변경 자체의 문제는 아니고 실행 환경 원인 두 가지였다.

1. **mise 기본 Ruby가 4.0.10으로 바뀜** — 이 디렉터리의 `.ruby-version`(4.0.7)이 신뢰되지 않아("No trusted config
   files") `bin/*`가 젬 없는 4.0.10으로 실행돼 `GemNotFound`. 일단 PATH에 4.0.7을 넣어 실행했다.
2. **`bin/brakeman`의 `--ensure-latest`** — brakeman 8.1.1 출시 이후 8.1.0에서는 검사 없이 exit 5로 종료한다
   (CI의 `bin/brakeman --no-pager`도 같은 영향). `bundle update brakeman`으로 8.1.1을 적용했다.
3. 8.1.1이 **Ruby 4.0.7의 치명적 RCE(CVE-2026-132825)** 경고 1건을 보고했다 → 사용자 지시로 프로젝트를 Ruby 4.0.10으로
   올렸다(`.ruby-version`·`Dockerfile`·`config/deploy.yml`·`AGENTS.md`·`bundle install`). 이후 PATH 조정 없이 게이트 통과.

최종 게이트(Ruby 4.0.10·brakeman 8.1.1): RuboCop 198파일 0 에러 · Brakeman 경고 0(exit 0) · 테스트 592 runs 0 실패.

---

## 2026-12-03 동기화 감사 기록 (모드 C — v4.2.1 → v4.2.5)

- 실행일: 2026-12-03
- 대상: 전역 `$harness` 메타 스킬 및 `HARNESS_CONVENTION.md`(v4.2.1 → v4.2.5) 변경 사항의 원비콕 로컬 하네스 반영
- 승인: 감사표 보고 후 사용자 직접 승인("진행해주세요"). 소규모 하네스 문서 동기화이므로 메인 에이전트가 직접 편집·검증.

### 변경 원본 (전역 v4.2.2 ~ v4.2.5 정합화)

- v4.2.2 → v4.2.4: `reviewer-lite` 추론 수준 `max` 상향 후 `high` 복귀 (원비콕은 이미 `high` → 변경 없음).
- v4.2.3: 병렬 fan-out 위임 제약(§6.14.5)에 **워크트리 되돌림 금지** 추가(`git show HEAD:`·`checkout`·`restore`·`stash` 금지, 수정은 Edit/Write만).
- v4.2.5 (본문 정합화 포함): **토큰 효율화 및 에스컬레이션 원칙(§1.3.1)** 신설 — `Fast/Standard/Full`(§6.1) 체계 통일(Fast 메인 직접 수정, Standard `01_plan.md`·Reviewer 필수·Developer 단위 테스트 한정·통합 검증/단위 테스트 부재 시 Tester 필수), `HARNESS_CONVENTION.md` 1페이지 요약화·스킬 내 핵심 인라인, `AGENTS.md` 150~200줄 상한, `PRD.md` 부분 읽기 강제(브리핑 절·행 범위 + 6개 프로필 기재), 병렬 3-P 테스트 파일 작성 금지(Tester 전담), 정적 검증 선행·로그 절단(30~50줄), Reviewer `diff + 1-hop` (`APPROVED` 4줄 체크리스트 / `CHANGES_REQUESTED` 지적 목록), 2회 연속 실패 시 Developer `BLOCKED` 반환·1차 메인 진단·조건부 Reviewer 에스컬레이션, `effort` 최초 1회 실측, Phase 8 `[수정 필요]` → Phase 6 회귀 교정, Phase 9 새 세션(⌘N) 전환 고정 안내.

### 반영 내역

1. `HARNESS_CONVENTION.md` — 1,689줄 전문 사본 대신 **적용 버전(v4.2.5)·원비콕 채택/예외 규칙 1페이지 요약**으로 전환(세부 절은 전역 원본 부분 읽기).
2. `.zcode/skills/wonbikok-orchestrator/SKILL.md` — `Fast/Standard/Full` 체계 통일, 4요소 압축 브리핑(`PRD.md` 절·행 범위·파이프라인/단위테스트 여부), 정적 검증 선행·로그 절단, Reviewer `APPROVED`(4줄)/`CHANGES_REQUESTED`(지적 목록), 1차 메인 진단 Circuit Breaker, `effort` 최초 1회 실측, §6.14.5 워크트리 되돌림·테스트 파일 작성 금지, Phase 8→6 회귀 교정, Phase 9 새 세션(⌘N) 고정 안내 반영 및 핵심 규칙 직접 인라인.
3. `.zcode/commands/` (4종) — 일반/절약 2종에 `Fast` 직접 수정 예외·`Standard`/`Full` 산출물·새 세션 안내 정합화; 병렬 2종에 테스트 파일 작성 금지·워크트리 되돌림 금지 추가.
4. `.zcode/agents/` (6종) — frontmatter(모델·`thoughtLevel`) 무변경; 6종 공통 `PRD.md` 전문 읽기 금지 기재, Developer(Standard 한정 단위 테스트·정적 검증 선행·로그 절단·2회 실패 `BLOCKED`·워크트리 되돌림 금지), Reviewer(`diff + 1-hop`·`APPROVED` 4줄/`CHANGES_REQUESTED` 지적 목록·에스컬레이션 조언 모드), Tester(로그 절단·워크트리 되돌림 금지) 반영.
5. `AGENTS.md` — 규약 요약 표기(`v4.2.5`) 및 2026-12-03 변경 이력 행 갱신(172줄, 150~200줄 상한 충족).
6. 참조 스킬 5종(`wonbikok-{business-rules,feature-dev,git-deploy,review-checklist,test-patterns}`) — 프로젝트 고유 규칙을 담고 있어 기존 유지.

### 후속 확인

- v4.2.1의 `wonbikok-reviewer` GLM-5.4 `effort` 실측은 아직 미수행 상태 — 다음 리뷰 Phase에서 1회 실측 후 일상 작업 생략으로 전환.
- 명령어·스킬·에이전트 변경은 새 ZCode 세션에서 적용 여부를 확인한다.

---

## 2026-12-04 동기화 요청 재확인 (변경 없음)

- 요청: 전역 하네스 스킬 수정 반영 요청 → 전역 파일 변경 없음을 확인해 프로젝트 하네스 파일은 수정하지 않았다.
- 전역 기준(변경 판정용 체크섬): `HARNESS_CONVENTION.md` md5 `9e58c3b8020576b20a1ee1cb5ac03d41`(1712줄) · `SKILL.md` md5 `ec3ff6104935c341bcf7cb3bf2d6da76`(155줄), 둘 다 수정 2026-12-03 09:56:43, 버전 v4.2.5 — 직전 반영(2026-12-03 정합화본)과 동일.
- 재검증(자동 점검 76건 전부 통과): 에이전트 6종(모델·추론 수준·`PRD.md` 부분 읽기·Developer Standard 단위 테스트·Reviewer 읽기 전용·판정명) / 명령어 4종(단일 스킬·승인 게이트·호출 프로필·병렬 제약·새 세션 안내) / 오케스트레이터 스킬 12항목 / `AGENTS.md` 172줄 / 요약 규약 35줄 / 플러그인·OMP 잔재 없음.
- 다음 동기화 요청 시: 전역 파일 두 개의 md5가 위 값과 같으면 "변경 없음"으로 보고한다. 다르면 버전·변경 이력 마지막 행을 확인해 차분을 반영하고 이 체크섬을 갱신한다(프로젝트 규약은 1페이지 요약이라 전문 diff는 불가).
