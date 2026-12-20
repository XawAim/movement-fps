# tools/

## studio_sync — код из Roblox Studio в `src/`

Основной код игры живёт в place 100 и редактируется прямо в Studio. Этот
инструмент переносит все скрипты из открытого place в `src/` репозитория.

Порядок:

1. Открой place 100 в Studio в Edit-режиме (не в Play).
2. В терминале репозитория:

   ```bash
   python tools/studio_sync.py
   ```

   Скрипт находит свежий лог Studio (`%LOCALAPPDATA%\Roblox\logs\*_Studio_*_last.log`)
   и ждёт в нём маркеры экспорта.

3. Пока он ждёт, выполни `tools/studio_sync_exporter.luau` в Studio
   (Command Bar → вставить код файла → Enter, либо через MCP `execute_luau`).
   Экспортёр печатает исходники в Output строками с маркерами `##STUDIOSYNC##`.

4. Скрипт собирает файлы, записывает их в `src/`, показывает `+`/`~`/`-`
   и завершается. Дальше — обычный `git add -A`, `git commit`, `git push`.

Соответствие путей Studio → `src/`:

| Studio | Репозиторий |
|---|---|
| `ReplicatedStorage.Shared.*` | `src/shared/` |
| `ServerScriptService.Server.*` | `src/server/` |
| `StarterPlayer.StarterPlayerScripts.Client.*` | `src/client/` |
| `StarterPlayer.StarterPlayerScripts.*` (прямые дети) | `src/starterscripts/` |

Расширения: `ModuleScript` → `.luau`, `Script` → `.server.luau`,
`LocalScript` → `.client.luau`.

Флаги `studio_sync.py`:

- `--prune` — удалять из `src/` файлы, которых больше нет в Studio
  (без флага они только показываются как лишние);
- `--log PATH` — указать лог Studio вручную;
- `--timeout S` — сколько ждать экспорт (по умолчанию 600 с).

Почему через лог, а не HTTP: Studio запрещает `HttpService`-запросы на
localhost/приватные адреса, а `print()` из Command Bar/`execute_luau` попадает
в лог Output, который скрипт читает с диска.

Ограничения: переносится только код (`LuaSourceContainer`). Ассеты, модели,
GUI, `StarterCharacter` и другие инстансы в git не попадают — они живут в
самом месте.
