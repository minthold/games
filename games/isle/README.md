# 섬의 분노 (`isle`)

**섬의 분노 (Wrath of the Isle)** — 섬의 정령이 되어 바다 건너 몰려오는 침략자를 20분 동안 막아 내는 3D 뱀서류 로그라이트 (Godot 4 3D, Steam). 원작 보드게임: Spirit Island.

- 웹 미리보기: https://minthold-isle.web.app (0-1 뼈대 PR 이후, `develop` 머지 시 자동 배포)
- 기획서: [docs/design.md](docs/design.md) / [docs/GDD.md](docs/GDD.md)
- AI 개발 규칙: [docs/AI_RULES.md](docs/AI_RULES.md)
- 개발 단계: [docs/plan.md](docs/plan.md)

공통 기준은 [`docs/game-guide.md`](../../docs/game-guide.md), 구조와 개발 환경은 [`games/rooster/docs/architecture.md`](../rooster/docs/architecture.md)를 따른다(Godot 4.7.x, GDScript, gdUnit4, 규칙 로직과 화면 분리). 3D 화면은 [`games/grove`](../grove)의 방식(CC0 팩 + 공통 재질 셰이더, Steam은 Forward+, 웹은 Compatibility)을 따른다.

## 에셋 출처

- 3D 모델·UI 테두리·파티클: [Kenney](https://kenney.nl) (CC0), Quaternius (CC0), Gobkit 동물 (CC0)
- 권능·유물·강화 아이콘: [game-icons.net](https://game-icons.net) (CC BY 3.0). 작가 목록은 `assets/art/icons/CREDITS.txt`
