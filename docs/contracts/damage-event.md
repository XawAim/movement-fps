# DamageEvent v1

**Статус:** draft v1, требует подписи P1/P2.  
**Производитель:** сервер боя.  
**Потребители:** здоровье, UI, статистика, телеметрия.  
**Транспорт:** серверный домен → подписчики; наружу — только агрегаты.

## Поля

| Поле | Тип | Смысл |
|---|---|---|
| `version` | string | `"1.0.0"` |
| `eventId` | string | уникальный id события |
| `serverTime` | number | серверное время, с |
| `attackerUserId` | integer | кто нанёс |
| `victimUserId` | integer | кто получил |
| `weaponId` | string | оружие |
| `amount` | number > 0 | подтверждённый урон |
| `hitPart` | string | часть тела |
| `headshot` | boolean | множитель |
| `point` | Vec3 | точка попадания |
| `sourcePosition` | Vec3 | позиция атакующего для индикатора направления |
| `remainingHealth` | number ≥ 0 | остаток HP после урона |

## Инварианты

- Один `FireRequest` может породить несколько `DamageEvent` только для дробовика; для MVP `pellets=1`.
- `amount` применяется один раз по `eventId`; повторное событие игнорируется.
- `attackerUserId == victimUserId` допустим только для self-damage, которого в MVP нет.
- UI не считает урон сам; показывает серверные события.
