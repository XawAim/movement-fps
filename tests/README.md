# tests

Юнит-тесты для **чистых** модулей: реестр сервисов, rate limiter, конфиг,
валидаторы контрактов. Всё, что требует Roblox Studio, проверяется руками
по `docs/qa/two-client-test.md` и `docs/qa/playtest-protocol.md`.

## Запуск

```bash
lune run tests/run.luau
```

Раннер — `tests/framework.luau`, без внешних зависимостей.
CI ставит Lune 0.11.2 и запускает этот же файл.
