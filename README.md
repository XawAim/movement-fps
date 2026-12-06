# Movement FPS

Multiplayer FPS на Roblox. Ставка на движение и стрельбу.

**Статус:** Phase 0 — фундамент + ранний прототип движения. Ворота G0 ещё не закрыты.

## Быстрый старт

Нужны: [Rojo](https://rojo.space) 7.7+, [Roblox Studio](https://create.roblox.com),
Rokit, selene и stylua (CI их проверяет).

```bash
git clone <repo>
cd movement-fps
rokit install
rojo plugin install
rojo serve
```

Подробнее для коллеги/AI: [docs/qa/colleague-setup.md](docs/qa/colleague-setup.md).

В Studio: открыть пустое место → плагин Rojo → Connect → `localhost:34872`.

Собрать готовый файл места:

```bash
mkdir -p build
rojo build -o build/game.rbxlx
```

Проверить чистые модули:

```bash
lune run tests/run.luau
```

## Управление

| Клавиша | Действие |
|---|---|
| WASD | движение |
| Shift | спринт (зажат — в любую сторону; отпущен — залипает только вперёд) |
| Повторный Shift | тактический спринт вручную, 4.5 секунды, только вперёд |
| F5 | авто-тактический спринт вкл/выкл |
| Ctrl или C | слайд на бегу, присед на месте |
| X | лежание / встать |
| Space | прыжок, слайд-прыжок, мантл у уступа (можно держать) |
| Z | дайв на спринте |
| V | первый / третий вид |
| F2 | отладочная панель |
| F3 | FOV-ченджер |
| B | следующий камуфляж / выкл |
| - / = | FOV меньше / больше |
| R | перезарядка оружия |
| F | осмотр оружия |
| LMB | стрельба |
| RMB | прицеливание |

Все числа движения — в `src/shared/Movement/Tuning.luau`.
Тестовый полигон собирается в Studio (`src/server/TestArena.server.luau`).

G0-документы:

- [контракты v1](docs/contracts/README.md);
- [ADR-002 сеть](docs/decisions/002-сеть.md) (на подпись);
- [два клиента](docs/qa/two-client-test.md);
- [TTK v0](docs/bal/ttk-v0.md);
- [метрики движения](docs/maps/movement-metrics-v0.md);
- [пакет решений G0](docs/qa/g0-decision-packet.md);
- [статус G0](docs/qa/g0-status.md).

## Структура

```
src/shared   контракты, конфиги, утилиты
src/server   серверная логика
src/client   клиентская логика
src/ui       интерфейс
tests/       юнит-тесты
docs/        планирование и решения
assets/      модели и ассеты
```

## Документация

Всё планирование — в [`docs/`](docs/README.md). Начинать с
[`docs/01-project-audit.md`](docs/01-project-audit.md),
затем [`docs/04-roadmap.md`](docs/04-roadmap.md).

Правила для людей и AI-агентов — в [`AGENTS.md`](AGENTS.md).

## Ветки

- `main` — стабильная, защищённая. Только через PR.
- `dev` — интеграция.
- `feature/<task-id>-<slug>` — работа над задачей.

## Правила

- Сервер авторитетен во всём, что касается урона, попаданий и данных.
- Клиент отвечает за отзывчивость, но не является источником истины.
- Никаких игровых чисел в логике — только в конфигах.
- Один PR — одна задача. Без прямых пушей в `main`.

## Лицензия

**Proprietary, all rights reserved.** Репозиторий публично виден, но это не
open source: копировать, изменять, распространять и использовать код или
ассеты в других проектах запрещено. Полный текст — в [`LICENSE`](LICENSE).

Публичная видимость нужна только для совместной работы и прозрачности.

