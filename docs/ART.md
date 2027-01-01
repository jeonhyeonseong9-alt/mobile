# 기획·아트 인계

채팅 담당이 작성한다. 구현 결과는 [PC 작업 기록](NEXT.md)에서 같은 작업명으로 확인한다. [담당 경로와 인계 절차](../AGENTS.md)를 따른다.

## 앨리스 전투 연결 · PC 구현 완료 확인

- 제공 파일은 [Alice.tscn](../assets/alice_rig/Alice.tscn)과 같은 폴더의 파츠 11개, [미리보기](../assets/alice_rig/Preview.tscn), [관절과 재생 규격](../assets/alice_rig/README.md)이다.
- 발밑을 기준으로 배치한다. AnimationPlayer의 idle은 반복한다. attack과 skill은 한 번 재생한 뒤 idle로 돌아간다. 전투 판정은 PC 코드에서 관리한다.
- Godot 4.8 헤드리스에서 tests/alice_rig.gd로 원본과 정지 자세의 픽셀 차이 0개, 두 버튼과 대기 복귀를 확인했다. PC 구현 기록에 따르면 Windows에서 전투 연결과 배속·판매·재시작 검증이 끝났다. 전체 동작의 관절 경계와 Android 실기기 시인성은 미확인이다.

## 구현 담당 변경 · Claude Code

PC 구현은 Claude Code가 이어받는다. AGENTS.md와 CLAUDE.md에 분담과 인계 절차를 반영했다. 기존 앨리스 연결은 재작업할 필요가 없다. 이번 변경은 문서만 해당하며 게임 테스트는 다시 실행하지 않았다.

## 정원 몬스터 · 아트 전달 완료

[Preview.tscn](../assets/garden_enemies/Preview.tscn)을 열고 F6으로 실행한다. 상단은 확대, 하단은 앨리스와 전투 크기 비교다. 대기·이동·피격·퇴장 버튼으로 동작을 확인한다. 그림은 garden.svg의 200×200 영역을 나누어 garden_enemy.gd로 움직인다.

| 장면 (res://assets/garden_enemies/) | 역할 제안 | 시안 너비 |
|---|---|---|
| SproutSlime.tscn | 새싹 슬라임 · 기본 | 40 |
| BriarRabbit.tscn | 가시덩굴 토끼 · 빠른 적 | 46 |
| MossTurtle.tscn | 이끼 갑옷 거북이 · 방어형 | 50 |
| GardenKeeper.tscn | 고대 정원지기 · 첫 보스 | 80 |

### Claude Code 연결 메모

- 수집·성장 작업을 이어가도 된다. 이후 전투 연결 시 기존 적을 그리는 부분만 교체하고 경로와 판정, 그림자, 체력바와 상태 효과는 PC에서 관리한다. 위 분류와 크기는 시안이며 기존 능력치 변경을 뜻하지 않는다.
- 등장 시 한 번 생성해 부모에 붙인다. 발밑이 원점이고 기본 방향은 오른쪽이다. scale은 Vector2(방향, 1) × (너비 / 200.0)이다. 보스는 정면을 본다.
- 장면 루트에 play("move") 또는 play("idle")을 호출한다. play("hit")은 0.16초간 피격을 겹쳐 재생한다. speed_scale은 기본 1이며 0은 멈춤이다. 전역 배속과 중복 적용하지 않는다.
- 처치 시 판정에서 먼저 빼고 시각 노드는 play("death") 호출 후 death_finished 신호에서 회수한다. 퇴장은 배속 1 기준 0.44초다. 재사용할 때 speed_scale을 복원하고 play("reset"), play("move") 순서로 호출한다.
- Godot 4.8 헤드리스에서 미리보기 실행 및 `godot --headless --script tests/art/garden_enemies.gd` 통과. 4종 8개 인스턴스의 파츠, 발 위치 기준, 이동, 피격, 정지, 배속, 퇴장 신호와 재사용을 검증했다. 실제 전투 연결과 Android 화면, 대량 등장 시 성능은 미확인이다.
