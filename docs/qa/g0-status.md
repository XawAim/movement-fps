# G0 status — 2026-12-04

**Вердикт:** **G0 закрыт владельцем 2026-12-05 с исключениями.** P2 на проекте отсутствует — review waived; two-client отложен до Phase 1; CI проверяется PR-ом. Исключения записаны, риск принят владельцем.

## Что готово

- [x] `rojo build -o build/game.rbxlx` собирает место — локально проверено, 2.2 МБ.
- [x] CI: stylua, selene, Lune-тесты, rojo build; Lune добавлен в workflow.
- [x] `ServiceRegistry`: порядок init/start, запрет дубликатов; тесты.
- [x] `Config`: версия, окружение, сетевые/матчевые допущения, `validate()`.
- [x] `RateLimiter` + `RemoteSchema` + `Remotes`: декларация, unreliable/reliable, token bucket.
- [x] `Contracts.luau` v1 + валидаторы; 10 тестов, 18 assertions.
- [x] Контракты v1 docs: MovementSnapshot, FireRequest, ShotResult, DamageEvent, WeaponDefinition, MapMetadata, MatchState.
- [x] ADR-002 draft, P1 подписал; P2 открыт.
- [x] TTK v0, movement metrics v0, two-client procedure, playtest protocol.
- [x] G0 decision packet: OQ-01/02/05/08/19 отмечены.
- [x] MVP first-person only: `AllowThirdPerson = false` (V остаётся dev-переключателем).

## Что осталось до G0

- [x] P2 review **waived владельцем** (P2 отсутствует); вернуться, когда появится второй человек.
- [x] ~~Два клиента~~ — **отложено владельцем 2026-12-04**; риск принят, процедура остаётся в docs/qa/two-client-test.md для Phase 1.
- [ ] CI в GitHub — проверяется этим PR; локально зелено.
- [x] Чистая копия дерева собирается: `mkdir -p build && rojo build -o build/game.rbxlx`; тесты проходят (проверено в `/tmp/movement-clean`).
- [x] OQ-04/14/26 приняты как defaults (возражений нет).
- [x] Прыжковые разрывы обновлены под `JumpVelocity=34`: 6 / 8 / 10.

## Что НЕ входит в G0

- Тюнинг движения до G1.
- Оружие, урон, TDM.
- Арт/руки/viewmodel как продукт.
- Сеть/репликация movement (после ADR-002/Phase 1).

## Следующий шаг

1. P2: подписать ADR-002 и контракты.
2. Запушить ветку/PR, дождаться зелёного CI.
3. Подтвердить/изменить OQ-04/14/26 defaults.
4. После этого G0 можно закрывать и официально стартовать Phase 1.
5. Two-client проверить в Phase 1, когда появится сетевой обмен движения.
