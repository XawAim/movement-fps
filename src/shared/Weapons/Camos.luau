--!strict
-- Камуфляжи ARX. SurfaceAppearance с этими именами лежат в MeshPart.Camos.
export type Camo = {
	id: string,
	label: string,
	surface: string,
}

local Camos: { Camo } = {
	{ id = "kintsugi", label = "WHITE E · KINTSUGI", surface = "Kintsugi" },
	{ id = "galaxy", label = "COLOR 5 · GALAXY", surface = "Galaxy" },
	{ id = "malachite", label = "COLOR 9 · MALACHITE", surface = "Malachite" },
	{ id = "brass", label = "COLOR 16 · BRASS", surface = "Brass" },
}

return Camos
