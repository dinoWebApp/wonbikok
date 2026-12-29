# HARNESS_CONVENTION.md — 원비콕 하네스 적용 요약

- **적용 규약 버전**: `v4.2.7` (동기화일: 2026-12-21)
- **전역 원본 경로**: `~/.zcode/skills/harness/HARNESS_CONVENTION.md` (100KB+ 대용량 — 전문 읽기 금지, 세부 절 확인이 필요할 때만 부분 읽기)
- **핵심 규칙 위치**: 승인 게이트·규모별 파이프라인(`Fast/Standard/Full`)·병렬 제약·Circuit Breaker·로그 절단 핵심은 `.zcode/skills/wonbikok-orchestrator/SKILL.md`에 직접 인라인되어 있다.

---

## 1. 원비콕 채택 구성

| 구성 요소 | 적용 내용 |
|---|---|
| 진입 명령어 (4종) | `/wonbikok_orchestrator`(일반·메인 GLM-5.4), `/wonbikok_orchestrator_lite`(절약·메인 GLM-5.3-Flash), `/wonbikok_orchestrator_parallel`(병렬·일반·메인 GLM-5.4), `/wonbikok_orchestrator_parallel_lite`(병렬·절약·메인 GLM-5.3-Flash) — 모두 `wonbikok-orchestrator` 단일 스킬 공유 |
| 서브에이전트 (6종) | `wonbikok-{developer,reviewer,tester}` × 일반/`-lite` (v4.2.7 모델·추론 표 100% 준수: 일반 Reviewer `GLM-5.4/high`, `reviewer-lite` `GLM-5.3-Flash/high`, 일반 Dev/Tester `GLM-5.3-Flash/high`, lite Dev/Tester `GLM-5.3-Flash/low`) |
| 참조 스킬 (5종 유지) | `wonbikok-{business-rules,feature-dev,git-deploy,review-checklist,test-patterns}` — 프로젝트 고유 도메인·배포 규칙을 담고 있어 온디맨드 원칙 하에 유지 |
| 병렬 배치 (§6.14) | 채택 — Phase 3-P(구현)·7-P(테스트 작성)만 fan-out, 문서·통합·게이트·리뷰는 직렬. 3-P Developer는 테스트 파일 작성 및 워크트리 되돌림 명령 금지 |
| 컨텍스트 경량화 | 루트 `AGENTS.md` 150~200줄 이내 유지, 모든 서브에이전트 `PRD.md` 전문 읽기 금지(브리핑 지정 절·행 범위만 부분 읽기), Phase 9 새 세션 전환은 조건부 권고 — 세션 누적 기준(컨텍스트 압축·장시간·다수 턴·Full 완료 직후)에만 한 줄 권고(v4.2.7) |

---

## 2. 원비콕 프로젝트 예외 및 로컬 환경 규칙

1. **품질 게이트 & CI 정합**:
   - 로컬 필수 게이트: `bin/rubocop`(0 에러) + `bin/brakeman`(0 경고) + `bin/rails test`(통과).
   - GitHub CI(`scan_ruby`, `scan_js`) 실패 예방을 위해 푸시 전 `bin/bundler-audit`·`bin/importmap audit`도 함께 실행한다.
   - `bin/brakeman`은 `--ensure-latest`가 기본 포함되어 새 버전 출시 시 검사 없이 exit 5로 종료하므로 `bundle update brakeman` 후 재실행한다.
2. **Phase 8 로컬 실행 검증**:
   - 샌드박스 환경에서 `bin/dev`(foreman)는 `tailwindcss:watch` 종료로 즉시 내려갈 수 있으므로 `bin/rails server -p <port>`를 백그라운드로 구동한다.
   - `curl`이 없으므로 HTTP 확인은 mise Ruby(`ruby -rnet/http`) 또는 `bin/rails runner`로 수행한다.
3. **외부 API 실호출 제한**:
   - 포트원·바로빌·솔라피는 테스트에서 실호출 금지(스텁·픽스처 대체).
   - 바로빌 실호출은 `BAROBILL_LIVE=1` + 비연습(non-practice) 테넌트에서만 허용한다.
4. **`effort` 최초 1회 실측 (잔여 1건)**:
   - 일상 작업에서는 모델 I/O 로그 실측·`00_delegation_log.md` 기록을 생략한다.
   - 단, GLM-5.4 미실측 변경분(v4.2.1 `wonbikok-reviewer`·v4.2.6 일반/병렬 메인)은 다음 해당 스폰에서 1회 실측 후 생략으로 전환한다.
