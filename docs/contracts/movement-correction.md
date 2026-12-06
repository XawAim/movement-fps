# MovementCorrection v1

**Статус:** draft v1, серверная коррекция движения.  
**Производитель:** серверная валидация движения (P1).  
**Потребитель:** клиентский Controller (P1).  
**Код:** `Contracts.MovementCorrection.validate`, remote `MovementCorrection`.

## Поля

| Поле | Тип | Смысл |
|---|---|---|
| `version` | string | `"1.0.0"` |
| `sequence` | integer ≥ 0 | порядковый номер коррекции |
| `position` | Vec3 | последняя валидная позиция root |
| `hard` | boolean | `true` — жёсткий перенос; `false` — мягкая коррекция |
| `reason` | string? | `state`, `desync`, `horizontal`, `vertical`, `speed`, `fall`, `window` |

## Правила

- Сервер отправляет коррекцию не чаще одного раза в 0.5 с на игрока.
- `hard = true`, если ошибка больше `Config.Network.MaxPositionErrorStuds`.
- `hard = false` — клиент плавно подтягивает root за `CorrectionSmoothSeconds`.
- Жёсткая коррекция обнуляет скорость; мягкая сохраняет.
- После `MovementKickViolations` коррекций за `MovementViolationWindowSeconds`
  сервер кикает игрока. Это защита от упорного чита, а не от единичной рассинхронизации.
- Коррекция — следствие нарушения бюджета, а не штатное обновление позиции.
