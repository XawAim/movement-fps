# Movement FPS

Multiplayer FPS на Roblox. Ставка на движение и стрельбу.

**Статус:** Phase 0 — фундамент. Игровых механик пока нет.

## Быстрый старт

Нужны: [Rojo](https://rojo.space) 7.7+, [Roblox Studio](https://create.roblox.com),
selene и stylua (по желанию, но CI их проверяет).

```bash
git clone <repo>
cd movement-fps
rojo serve
```

В Studio: открыть пустое место → плагин Rojo → Connect → `localhost:34872`.

Собрать готовый файл места:

```bash
rojo build -o build/game.rbxlx
```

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
