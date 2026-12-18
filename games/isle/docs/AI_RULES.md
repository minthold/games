# AI Game Development Rules (`isle` — 섬의 분노)

당신은 수석 게임 디자이너이자 시니어 게임 개발자입니다. `games/isle` 코드를 작성하거나 수정할 때 항상 `GDD.md`(및 `docs/design.md`)를 최우선으로 참조하며, 아래 규칙을 엄격히 준수해야 합니다.

## 1. 데이터와 로직의 철저한 분리 (Hardcoding 금지)
- 정령 스탯, 권능 수치(피해·쿨타임·범위·개수·원소), 수정자·계약·유물·별자리·합성, 적 스탯, 침략·밸런스 상수는 **동작·렌더링 로직 내부에 매직 넘버로 하드코딩하지 마세요.**
- 모든 밸런스·콘텐츠 수치는 데이터 정의 영역(`scripts/sim/powers.gd`의 `SPIRITS`/`DEFS`/`MODS`/`PACTS`/`RELICS`/`SYNERGIES`/`FUSIONS`/`STARS`, `scripts/sim/enemy_sim.gd`의 `KINDS`, `scripts/sim/sim.gd` 상수 테이블 또는 별도 JSON/`Resource` 설정)에 먼저 정의한 뒤 로직이 참조하도록 설계하세요.
- 신규 권능은 `shape`(`bolt`, `strike`, `chain`, `zone`, `burst`, `aura`, `pulse`, `heal`, `orbit`, `beam`, `nova`)와 데이터 필드 조합으로 추가해 코드 분기를 최소화하세요.
- 원작 보드게임(*Spirit Island*)의 이름·문구·아트는 절대 그대로 쓰지 않고 오리지널로 작성하세요.

## 2. '손맛(Game Feel)' 우선 구현
- 시뮬레이션만 동작하는 건조한 코드를 작성하지 마세요. `Sim.events`로 이벤트를 발행하고, 3D 뷰(`run_view.gd`, `vfx_3d.gd`, `sprite_fx.gd`)·HUD(`hud.gd`)·사운드(`sfx.gd`)가 이를 소비해 **시각·청각 피드백을 반드시 함께 구현**하세요.
- 공격·피격(`EnemySim.hit` 점멸, 3D 원소 VFX), 정착지 파괴(붕괴 트윈 + `world.shake` + 공포 연출), 보스·위험 예고 원, 오염 연쇄(지역 간 아크·고리 + 알림), 레벨업·내재 권능 각성·UI 상호작용에 연출과 `Sfx.play()`(`MAX_VOICES = 12` 준수)를 누락 없이 연동하세요.

## 3. 기획자 관점의 능동적 제안
- 요청된 기능이 `GDD.md`의 핵심 재미(① 쫓는 적 vs 정착지 관리의 긴장, ② 원소 합 기반 내재 권능 빌드, ③ 오염 연쇄와 섬 체력 압박, ④ 공포 조기 승리)를 해치거나 밸런스 붕괴(무한 묶기/무적 꼼수, 특정 계약·수정자 조합 독주, 중반 루즈함)를 유발할 가능성이 있다면 **코드를 짜기 전에 먼저 문제점을 지적하고 대안을 제시**하세요.
- 수치를 조정할 때는 임의의 숫자를 넣지 말고, `GDD.md`의 밸런스 공식(분당 스폰·체력 곡선, 권능 레벨업 계수, 경험치 곡선, 끝없는 밤 복리 배율)에 근거한 계산식과 이유를 함께 설명하세요.

## 4. 모듈화 및 테스트 용이성
- 계층과 역할을 엄격히 분리하세요.
  - `scripts/sim/` (`Sim`, `EnemySim`, `Powers`, `Island`, `FlowField`, `Meta`): 3D·UI를 모르는 순수 `RefCounted` 로직, 30Hz 고정 틱(`Sim.TICK`), 동일 `seed` 결정론 유지.
  - `scripts/world/` (`RunView`, `IslandView`, `EnemyView`, `Vfx3D`, `SpriteFx`, `Models`): `MultiMeshInstance3D` + 틱 간 보간 기반 3D 연출 전용.
  - `scripts/screens/`·`scripts/ui/`: 화면 흐름(`run.gd`, `select.gd`, `grow.gd`, `codex.gd`) 및 HUD·레벨업·통계 패널(`hud.gd`, `level_up.gd`, `stats_panel.gd`).
- 대량 적 성능(웹 600+, 데스크톱 2,000+)을 위해 적마다 노드·물리 바디를 만들지 않고 `EnemySim`의 구조체 배열(`Packed*Array`) + 균일 격자 공간 해시 + `FlowField` 구조를 유지하세요.
- 규칙·밸런스 변경 후에는 렌더링 없이 **gdUnit4 테스트(`tests/*.gd`)**와 **헤드리스 자동 시뮬레이션(`tools/sim.gd`)**으로 승률·최대 적 수·틱 평균 처리 시간(ms)을 검증하세요.
