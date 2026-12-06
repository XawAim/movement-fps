# WeaponDefinition v1

**Статус:** draft v1, требует подписи P1/P2.  
**Производитель:** конфиг оружия (P2).  
**Потребители:** серверный бой, клиентский viewmodel, UI, прогрессия.  
**Код:** `Contracts.WeaponDefinition.validate`.

## Поля

| Поле | Тип | Единицы | Смысл |
|---|---|---|---|
| `version` | string | — | `"1.0.0"` |
| `id` | string | — | стабильный id (`ar_v0`) |
| `class` | string | — | `ar/smg/pistol` |
| `damage` | number > 0 | HP | урон в тело на референсной дистанции |
| `headshotMultiplier` | number > 0 | × | множитель головы |
| `rpm` | number > 0 | выстр./мин | темп |
| `magazine` | integer > 0 | патроны | магазин |
| `reserve` | integer > 0 | патроны | запас |
| `reloadTime` | number > 0 | с | перезарядка с патронами в магазине |
| `reloadTimeEmpty` | number > 0 | с | перезарядка с пустым магазином |
| `adsTime` | number > 0 | с | время вскидки в ADS |
| `sprintToFireTime` | number >= 0 | с | задержка после спринта |
| `bulletSpeed` | number > 0 | м/с | скорость пули |
| `spreadDeg` | number > 0 | градусы | базовый разброс |
| `rangeStuds` | number > 0 | студы | максимальная дистанция |
| `movementMultiplier` | number > 0 | × | множитель скорости с оружием |
| `pellets` | integer > 0 | — | дробь; MVP = 1 |

## Инварианты

- Все числа — гипотезы `[P]`, не финал.
- Сервер использует **свою** копию `WeaponDefinition`; клиентская — только для UI/анимаций.
- Изменение любого числа проходит через `BAL-01`/`BAL-04`, а не через правку в бою.
- Оружие без `WeaponDefinition` не может стрелять.
