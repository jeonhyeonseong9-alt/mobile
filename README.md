# 시계탑의 앨리스 · 첫 전투

마법학교 정원에서 앨리스가 회중시계와 카드로 슬라임을 막는 세로형 2D 타워 디펜스. 현재는 전투 한 판을 플레이할 수 있는 프로토타입이다. 제목, 강화, 적 수치와 배치는 시험용이다.

## Godot으로 열기

1. PC에서 이 저장소를 복제하거나 [ZIP으로 받기](https://github.com/jeonhyeonseong9-alt/mobile/archive/refs/heads/main.zip)를 선택해 압축을 푼다. 갤럭시에서는 Documents처럼 편집기가 접근 가능한 폴더에 둔다.
2. Godot 4.8 일반판의 프로젝트 관리 화면에서 가져오기를 선택하고 루트의 `project.godot`을 연다. GDScript와 Compatibility 렌더러를 사용하며 .NET이나 플러그인이 필요 없다.
3. 첫 리소스 가져오기가 끝나면 프로젝트 실행(▶ 또는 F5)을 누른다. 모바일에서도 개별 장면 대신 프로젝트를 실행한다. 원본 해상도는 1080 × 1920이며 화면 비율에 따라 여백이 생길 수 있다.

PC와 갤럭시에서 같은 버전의 Godot을 사용한다. 작업을 이어 갈 때는 각 기기에서 같은 저장소를 복제해 두고 편집기를 닫은 뒤 `git pull --ff-only`로 최신 변경을 받는다. 작업 후 변경 파일을 확인해 커밋하고 푸시한 다음 기기를 옮긴다. ZIP은 자동 동기화되지 않는다.

## 갤럭시에서 바로 편집하기

- 처음 한 번만 가져온다. 이후 Godot 프로젝트 목록에서 시계탑의 앨리스를 선택해 편집하고 ▶로 실행한다. HTML과 인터넷이 없어도 된다.
- main.tscn을 열고 장면 트리에서 GardenDefense를 선택한다. 인스펙터의 전투 테스트 항목에서 Starting Mana(마력), Starting Wave(시작 교시), Starting Speed(배속)를 편집한다. 장면을 저장하고 다시 실행한다. 처음 값은 520, 1, 1이다.
- 바로 보스와 싸워 보려면 마력 4200, 시작 교시 5를 사용한다. 게임 데이터는 scripts/battle.gd 상단에 있다. GRID의 1은 잔디 칸, 0은 배치 불가능한 자리다.

## 웹사이트 없이 GitHub 업데이트 받기 (선택)

기존 ZIP에서 수정한 것이 있으면 해당 폴더를 유지한다. 아래 명령은 별도 새 폴더에 처음 복제할 때만 사용한다. 안드로이드용 Termux에서 실행하고 저장공간 접근 요청을 허용한다.

```sh
pkg install git
termux-setup-storage
mkdir -p "$HOME/storage/shared/Documents"
git clone https://github.com/jeonhyeonseong9-alt/mobile.git "$HOME/storage/shared/Documents/AliceGit"
```

Godot에서 Documents/AliceGit/project.godot을 한 번 가져온다. 이후 새 버전을 받을 때 편집기를 닫고 Termux에서 아래 명령만 실행한다.

```sh
git -C "$HOME/storage/shared/Documents/AliceGit" pull --ff-only
```

휴대폰에서 수정한 내용은 자동 업로드되지 않는다. 같은 파일을 양쪽에서 바꿔 업데이트가 거부되면 로컬 작업을 먼저 백업하고 변경분을 비교한다.

## 조작 · v0.3.1

- 첫 화면에서는 앨리스가 선택되어 있다. 높은 잔디 단상의 빈 칸을 누르면 중앙에 한 명이 배치된다. 바로 옆 칸도 사용할 수 있다. 적의 길, 단상 벽면, 분수와 화단에는 배치할 수 없다.
- 하단 마법서에서 동료를 바꾸고 전투 시작을 누른다. 학사 문장 옆의 교시는 웨이브, 파란 보석은 전투 전용 마력이다. 총 15교시이고 5·10·15교시에 왕관 슬라임이 나온다.
- 배치한 동료를 누르면 사거리와 다음 강화 정보가 나온다. 마력으로 개별 강화하거나 판매 후 확인을 누르면 누적 비용의 70%를 돌려받는다. 빈 곳이나 명단으로를 누르면 소환 화면으로 돌아간다.
- 앨리스는 최대 3명, 물의 정령 루미는 2명까지 배치할 수 있다. 앨리스는 2강에서 세 적을 공격하고 3강에서 자동 감속, 4강에서 폭발, 5강에서 시간 정지를 해금한다.
- 처치와 교시 완료로 마력을 모은다. 강화와 소환을 진행 중에도 할 수 있다. 웨이브가 끝나면 다음 전투 시작을 누른다. 상단에서 배속 변경, 일시정지, 효과음 설정 및 재시작이 가능하다. 재시작하면 전투 성장이 초기화된다.

## 개발과 검증

- [게임 기획서](docs/GAME_DESIGN.md) · [테스트 결과와 다음 작업](docs/NEXT.md)
- 전투 수치 및 판정은 `scripts/battle.gd`, 입력과 전투 연출은 `scripts/game.gd`, 배경과 그리기는 `scripts/garden.gd`, `scripts/paint.gd`, 효과음은 `scripts/sound.gd`에 있다.
- 프로젝트 루트에서 아래 명령을 순서대로 실행한다. 테스트는 실패 시 종료 코드 1을 반환한다.

```sh
godot --headless --import
godot --headless --script res://tests/smoke.gd
```
