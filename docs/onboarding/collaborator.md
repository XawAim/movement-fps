# Онбординг коллеги: Git + Rojo

## 1. Доступ

Владелец репозитория добавляет тебя в GitHub:

`Repository → Settings → Collaborators → Add people`

После приглашения прими его. Нужен свой GitHub-аккаунт и 2FA.

## 2. Что установить

- Git
- Roblox Studio
- Rojo **7.7.1** (`rojo --version`)
- Плагин **Rojo** из Creator Store в Studio
- По желанию: `stylua`, `selene`, `lune` для локальных проверок

Если Rojo нет:

```bash
cargo install rojo --version 7.7.1
```

## 3. Клонирование

```bash
git clone https://github.com/XawAim/movement-fps.git
cd movement-fps
git switch dev
git pull
git switch -c feature/<короткое-имя>
```

Не работай напрямую в `main` или `dev`.

## 4. Запуск в Studio

Первый вариант — собрать готовый place:

```bash
mkdir -p build
rojo build -o build/game.rbxlx
```

Открыть `build/game.rbxlx` в Studio и нажать Play.

Второй вариант — живая синхронизация:

```bash
rojo serve
```

В Studio:

1. Открой пустой Baseplate или текущий place.
2. Открой плагин **Rojo**.
3. Connect → `localhost:34872`.
4. Accept синхронизацию.

После этого изменения в `src/` применяются в Studio автоматически.

## 5. Правила работы

- Редактируй `src/`, `assets/`, `docs/`.
- **Не редактируй `build/`** — это сгенерированные файлы.
- Не трогай чужие системы без review владельца.
- Один PR — одна задача.
- Не публикуй место и не меняй настройки Roblox без разрешения.
- Не коммить секреты, ключи, пароли.

## 6. Проверки перед PR

```bash
stylua --check src tests
selene src
lune run tests/run.luau
rojo build -o build/game.rbxlx
```

Если `stylua`/`selene` не установлены — поставь их или попроси владельца.

## 7. Git-цикл

```bash
git add <файлы>
git commit -m "тип(область): что сделано"
git push -u origin feature/<короткое-имя>
```

Открой PR в `dev`. В описании:

- что изменено;
- какие файлы затронуты;
- что проверено автоматически;
- что надо проверить руками в Studio;
- известные риски.

Мержит владелец после review.

## 8. Team Create

Если нужно вместе редактировать сцену:

1. Publish place в Roblox.
2. Studio → **Collaborate**.
3. Invite по username, роль Editor.
4. Партнёр принимает приглашение.

Team Create — для сцены/арта. Код всё равно ведите через Git + Rojo, иначе конфликты скриптов.
