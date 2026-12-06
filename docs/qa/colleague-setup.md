# Настройка коллеги / AI-агента

## Что нужно

- Git.
- Roblox Studio.
- [Rokit](https://github.com/rojo-rbx/rokit) для тулчейна.
- Репозиторий: `https://github.com/XawAim/movement-fps`.

## Первый запуск

```bash
git clone https://github.com/XawAim/movement-fps.git
cd movement-fps
git checkout dev
git pull
git checkout -b feature/cmb-13-health-respawn
rokit install
rojo plugin install
```

Проверки:

```bash
stylua --check src
selene src tests
lune run tests/run.luau
rojo build -o build/game.rbxlx
```

## Studio

Rojo нужен только для синхронизации кода со Studio.

```bash
rojo serve
```

В Studio: открыть пустое место → плагин Rojo → Connect → `localhost:34872`.

Каждый разработчик запускает **свой** Rojo на своей машине. Не подключаться к чужому
`localhost:34872`.

Если Studio нет (AI в облаке), он всё равно может менять код, гонять selene/stylua/
Lune и проверять `rojo build`; плейтест делает человек.

## Правила

- Ветка от `dev`, не пушить в `main`/`dev`.
- Один PR — одна задача.
- Не трогать чужие зоны без review.
- Перед PR: stylua, selene, тесты, `rojo build`.
- Не мержить свой PR самостоятельно.

## Ассеты

`.rbxm` и текстуры лежат в `assets/`. После `git pull` их не нужно импортировать
заново — Rojo подхватит модели. Текстуры, которые загружаются как Image, требуют
ID в конфиге/ассете.
