# docs/contracts

Здесь лежат **замороженные интерфейсы** между системами. Это не документация
«как всё устроено», а обещания: «если ты пишешь систему, которая читает это —
вот ровно такая форма данных, и она не поменяется молча».

## Правила

1. Контракт меняется только PR-ом, который затрагивает и производителя,
   и потребителя. Оба владельца ставят approve.
2. У каждого контракта есть поле `version`. Несовместимое изменение = новая версия.
3. Контракт — это **форма данных**, а не логика. Никаких функций «на всякий случай».
4. Если система хочет поле, которого нет в контракте, — сначала PR в контракт,
   потом код. Не наоборот.

## Планируемые контракты (PLT-08, Phase 0)

| Контракт | Производитель | Потребители |
|---|---|---|
| `MovementSnapshot` | движение (P1) | бой (P2), UI (P1), валидация (P1) |
| `MovementCorrection` | валидация движения (P1) | клиентский Controller (P1) |
| `FireRequest` / `ShotResult` | клиент/сервер боя (P2) | UI (P1), телеметрия (P2) |
| `AmmoState` / `ReloadRequest` | сервер/клиент боя (P2) | UI (P1), бой (P2) |
| `DamageEvent` | бой (P2) | здоровье, UI, статистика (P1) |
| `WeaponDefinition` | бой (P2) | прогрессия (P1), UI (P1) |
| `MapMetadata` | карты (P2) | режимы (P2), спавны (P2) |
| `MatchState` | режимы (P2) | UI (P1) |

## Статус v1

Контракты v1 заморожены как v1: P1 проверил 2026-12-04; P2 review waived владельцем 2026-12-05.

- [MovementSnapshot](movement-snapshot.md)
- [MovementCorrection](movement-correction.md)
- [FireRequest](fire-request.md)
- [AmmoState](ammo-state.md)
- [ReloadRequest](reload-request.md)
- [ShotResult](shot-result.md)
- [DamageEvent](damage-event.md)
- [WeaponDefinition](weapon-definition.md)
- [MapMetadata](map-metadata.md)
- [MatchState](match-state.md)

Код формы и валидаторы: `src/shared/Contracts.luau`.
Транспорт: `src/shared/RemoteSchema.luau`, `src/shared/Remotes.luau`.

