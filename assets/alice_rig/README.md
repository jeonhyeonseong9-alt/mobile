# 앨리스 전투용 SD

Godot에서 Preview.tscn을 열고 F6을 누른다. Attack은 카드 공격, Skill은 회중시계를 드는 동작이다. Alice.tscn에서 AnimationPlayer를 선택하면 키프레임을 편집할 수 있다.

## 전투 연결 예시

```gdscript
const ALICE = preload("res://assets/alice_rig/Alice.tscn")

func spawn_alice(ground: Vector2) -> Node2D:
	var unit := ALICE.instantiate() as Node2D
	add_child(unit)
	unit.position = ground
	unit.scale = Vector2.ONE * (63.0 / 512.0)
	return unit
```

배치 시 한 번 생성하고 판매 시 queue_free()로 해제한다. 공격 시작 시 unit.get_node("AnimationPlayer").play("attack")을 호출한다. 시간 정지 발동 시에는 "skill"을 재생한다. 매 프레임 재생을 다시 시작하지 않는다. idle은 2.2초 반복, attack은 0.36초, skill은 0.92초이며 두 동작 모두 끝나면 idle로 복귀한다. 피해 판정과 시간 정지는 기존 전투 로직이 담당한다.

## 관절

원본 512×512의 왼쪽 위가 (0, 0)이며 Alice 원점은 두 발 사이 지면 (246, 504)이다. 각 Sprite2D의 offset에 잘라낸 영역과 관절의 차이를 반영했다.

| 파츠 | 부모 | 원본 기준 회전 중심 |
|---|---|---|
| BootR / BootL | Alice | (188,414) / (291,428) |
| Torso | Alice | (258,315) |
| Skirt | Torso | (260,314) |
| Head | Torso | (264,244) |
| Cap | Head | (245,88) |
| Ponytail | Head | (139,247) |
| WatchArm | Torso | (208,290) |
| Watch | WatchArm | (120,310) |
| CardArm | Torso | (311,286) |
| Cards | CardArm | (427,223) |

기존 alice.webp에서 보이는 영역만 분리했다. 큰 회전에서 관절 사이가 벌어질 수 있다. RESET 자세의 픽셀 비교와 미리보기 버튼 검증은 프로젝트 루트에서 `godot --headless --script tests/alice_rig.gd`로 실행한다.
