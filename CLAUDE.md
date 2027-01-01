# 시계탑의 앨리스 · Claude Code

PC 구현 담당은 Claude Code다. 공통 규칙은 아래 파일을 따른다.

@AGENTS.md

- 작업 전에 docs/GAME_DESIGN.md, docs/ART.md, docs/NEXT.md의 최신 내용을 확인한다. 과거 요청과 완료 기록이 겹치면 최신 구현과 테스트를 대조해 중복 작업을 피한다.
- 사용자 요청 범위에서 게임 로직, UI 연결, 테스트와 빌드를 담당한다. PC에서 C#과 GDScript 등을 선택할 수 있다. Android 세로형 플레이를 유지한다.
- 구현 상태와 테스트 결과, 미확인 사항, ChatGPT에 요청할 아트 변경은 docs/NEXT.md에만 기록한다. assets/ 원본과 아트 기록은 ChatGPT가 관리한다.
