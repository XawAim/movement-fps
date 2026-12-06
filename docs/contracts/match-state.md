# MatchState v1

**Статус:** draft v1, требует подписи P1/P2.  
**Производитель:** режим/матч (P2).  
**Потребители:** UI (P1), телеметрия, респавн.

## Поля

| Поле | Тип | Смысл |
|---|---|---|
| `version` | string | `"1.0.0"` |
| `matchId` | string | id матча |
| `phase` | string | `warmup/live/ended` |
| `timeRemaining` | number | секунды |
| `scoreA` | number | счёт команды A |
| `scoreB` | number | счёт команды B |
| `scoreLimit` | number > 0 | лимит |

## Инварианты

- `phase` меняется только сервером.
- UI не выводит счёт из киллов сам; читает `MatchState`.
- `timeRemaining` не уходит ниже 0.
