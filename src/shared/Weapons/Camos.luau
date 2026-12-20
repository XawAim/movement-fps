--!strict
-- Камуфляжи Kilo 141. SurfaceAppearance с этими именами лежат в MeshPart.Camos.
export type Camo = {
	id: string,
	label: string,
	surface: string,
}

local Camos: { Camo } = {
	{ id = "kintsugi", label = "WHITE E · KINTSUGI", surface = "Kintsugi" },
	{ id = "malachite", label = "COLOR 9 · MALACHITE", surface = "Malachite" },
	{ id = "violet", label = "01 · VIOLET", surface = "Violet" },
	{ id = "shards_mono", label = "02 · SHARDS MONO", surface = "ShardsMono" },
	{ id = "gold_black", label = "03 · GOLD BLACK", surface = "GoldBlack" },
	{ id = "red_black", label = "04 · RED BLACK", surface = "RedBlack" },
	{ id = "smoke_violet", label = "05 · SMOKE VIOLET", surface = "SmokeViolet" },
	{ id = "ridge_grey", label = "06 · RIDGE GREY", surface = "RidgeGrey" },
	{ id = "glass", label = "07 · GLASS", surface = "Glass" },
	{ id = "teal_smoke", label = "08 · TEAL SMOKE", surface = "TealSmoke" },
}

return Camos
