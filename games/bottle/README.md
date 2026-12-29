# 병 마녀 (`bottle`)

**병 마녀 (Bottle Witch)** — 병의 칸에 재료·손질·마개를 순서대로 꽂아 물약을 조립하고, 직접 조준해 던지는 방 단위 액션 로그라이트 (Godot 4 2D, Steam).

- 웹 미리보기: https://minthold-bottle.web.app (`develop` 머지 시 자동 배포)
- 기획서: [docs/design.md](docs/design.md)
- 개발 단계: [docs/plan.md](docs/plan.md)

공통 기준은 [`docs/game-guide.md`](../../docs/game-guide.md), 구조와 개발 환경은 [`games/rooster/docs/architecture.md`](../rooster/docs/architecture.md)를 따른다(Godot 4.7.x, GDScript, gdUnit4, 규칙 로직과 화면 분리).

지금은 그림 없이 도형만으로 된 시제품이다. 규칙은 `scripts/sim/`(`BottleParser`, `Sim`), 화면은 `scripts/main.gd`.

## 조작

- WASD 이동, 마우스 조준, 왼쪽/오른쪽 클릭으로 왼손/오른손 병 던지기, 스페이스 대시
- Tab 또는 E: 작업대(전투 중에는 시간이 느려짐). 조각을 끌어다 칸에 꽂는다

## 에셋 출처

- 글꼴: Pretendard (SIL OFL 1.1)
