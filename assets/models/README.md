# assets/models

## HoneyBadger

- `honey_badger/HoneyBadger.rbxm` — рабочий viewmodel-ассет (5 MeshParts, текстуры).
- `honey_badger/HoneyBadger_split.glb` + текстуры — исходник.
- Маппится в `ReplicatedStorage.Assets.HoneyBadger`.

## Fennec / Velikan

Исходники Fennec и Velikan вынесены в
`~/Downloads/fennec_assets_archive/` — они не используются в текущей сборке.
Причина: Fennec-модель с руками в Roblox требует ручной Blender-сборки
и не является готовым viewmodel-ассетом.

## BerettaARX

- `beretta_arx/BerettaARX.rbxm` — импортированная viewmodel-модель.
- Части: `Receiver`, `Parts`, `Barrel`, `Stock`, `Magazine`, `RearSight`, `FrontSight`.
- `AimPoint` — невидимый маркер в центре заднего прицела для ADS.
- `MuzzlePoint` — точка среза ствола для вспышки.
- Источник: Sketchfab, авторская модель; использовать по разрешению автора.

## BerettaARX_UV

- `beretta_arx/BerettaARX_UV.rbxm` — версия с world-space UV для камуфляжей.
- В каждом MeshPart есть папка `Camos` с `Kintsugi` и `Galaxy`.
- Основная игра использует её; `BerettaARX.rbxm` оставлен как fallback.
