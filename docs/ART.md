# 기획·아트 인계

채팅 담당이 작성한다. 구현 결과는 [PC 작업 기록](NEXT.md)에서 같은 작업명으로 확인한다. [담당 경로와 인계 절차](../AGENTS.md)를 따른다.

## 앨리스 전투 연결 · PC 구현 완료 확인

- 제공 파일은 [Alice.tscn](../assets/alice_rig/Alice.tscn)과 같은 폴더의 파츠 11개, [미리보기](../assets/alice_rig/Preview.tscn), [관절과 재생 규격](../assets/alice_rig/README.md)이다.
- 발밑을 기준으로 배치한다. AnimationPlayer의 idle은 반복한다. attack과 skill은 한 번 재생한 뒤 idle로 돌아간다. 전투 판정은 PC 코드에서 관리한다.
- Godot 4.8 헤드리스에서 tests/alice_rig.gd로 원본과 정지 자세의 픽셀 차이 0개, 두 버튼과 대기 복귀를 확인했다. PC 구현 기록에 따르면 Windows에서 전투 연결과 배속·판매·재시작 검증이 끝났다. 전체 동작의 관절 경계와 Android 실기기 시인성은 미확인이다.

## 구현 담당 변경 · Claude Code

PC 구현은 Claude Code가 이어받는다. AGENTS.md와 CLAUDE.md에 분담과 인계 절차를 반영했다. 기존 앨리스 연결은 재작업할 필요가 없다. 이번 변경은 문서만 해당하며 게임 테스트는 다시 실행하지 않았다.

## 다음 후보 · 일반 몬스터와 첫 보스

채팅에서 외형과 동작을 설계한다. 신규 제작은 아직 시작하지 않았다. 전투 수치, 경로 이동, 공격 판정과 배치는 PC가 맡는다.
