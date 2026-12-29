---
description: 원비콕 개발 하네스 실행 — 일반 모드 (메인 GLM-5.4)
model: "account:zai-individual-coding-plan/GLM-5.4"
skills: wonbikok-orchestrator
---

일반 모드로 원비콕 개발 작업을 진행한다. `wonbikok-orchestrator` 스킬의 전체 규칙(`Fast/Standard/Full` 파이프라인, 승인 게이트, 토큰 효율화·에스컬레이션, 산출물 규칙)을 그대로 따른다.

하드 룰:

- 사용자 승인 전 `wonbikok-developer` / `wonbikok-reviewer` / `wonbikok-tester` 서브에이전트를 호출하지 않으며 코드도 수정하지 않는다. 플랜 요약 보고 후 `AskUserQuestion` 선택 질의(`승인 — 계속 진행` / `수정 요청` / `중단`)로 승인을 받는다. 승인 선택 시 같은 턴에서 진행하며, 질의 취소·미지원 환경은 텍스트 폴백으로 턴을 종료하고 승인을 기다린다.
- `Fast`(오타·메시지·포매팅·단순 설정·주석·테스트만 추가)만 승인 후 메인 직접 수정·자체 검증을 허용하며, `Standard`·`Full`은 직접 코드를 수정하지 않고 구현·리뷰·테스트를 서브에이전트에 위임한다.
- 진행 상태는 `.zcode/progress.json`, `Full`(및 `Standard`의 `01_plan.md`) 산출물은 `_workspace/`에 기록한다(`Fast`는 `_workspace/` 생략). Phase 9 완료 보고에는 `.zcode/progress.json` 리셋을 포함하며, 세션 누적이 커진 경우(컨텍스트 압축·장시간·다수 턴·Full 규모 완료 직후)에만 새 세션(⌘N) 전환을 한 줄 권고한다.

호출 프로필(일반 모드): `wonbikok-developer`, `wonbikok-reviewer`, `wonbikok-tester`.

작업 요청: $ARGUMENTS
