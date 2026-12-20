--!strict
-- Asset id мешей для моделей из assets/models, по имени модели и части.
-- Нужны, чтобы догружать геометрию в рантайме: живой синк Rojo (rojo serve
-- через плагин) не выставляет MeshPart.MeshContent/MeshId, и без этого модели
-- приходят в Studio пустыми (серые кубы). См. MeshRuntime.luau.

local MeshAssets: { [string]: { [string]: string } } = {
	Kilo141 = {
		kilo141_vm_barrel_std_barrel = "rbxassetid://89010516746834",
		kilo141_vm_barrel_std_v2_frontend = "rbxassetid://121233964113250",
		kilo141_vm_mag_std_mag = "rbxassetid://134454072280126",
		kilo141_vm_receiver_body = "rbxassetid://129346325665204",
		kilo141_vm_receiver_grip = "rbxassetid://131117526125784",
		kilo141_vm_receiver_sights = "rbxassetid://103525654642507",
		kilo141_vm_receiver_stockadapter = "rbxassetid://80713421206785",
		kilo141_vm_stock_std_stock = "rbxassetid://140729651155333",
	},
	FPArms = {
		FPArms = "rbxassetid://99926823947538",
	},
	TestCharacter = {
		Cap = "rbxassetid://105318932419330",
		Balaclava = "rbxassetid://137835766981476",
		Headset = "rbxassetid://106972715806496",
		Glasses = "rbxassetid://92267090064467",
		HeadsetWrap = "rbxassetid://103186957117798",
		GlassLens = "rbxassetid://140196284742608",
		HeadsetBand = "rbxassetid://101773464421932",
		Body = "rbxassetid://89532165319434",
	},
	Karambit = {
		karambit_low = "rbxassetid://85554650311081",
	},
	Stim = {
		inside = "rbxassetid://102273402905625",
		Head = "rbxassetid://126244264263569",
		Body = "rbxassetid://139473279474145",
	},
	ThrowingKnife = {
		["Knife low"] = "rbxassetid://82443129499113",
	},
}

return table.freeze(MeshAssets)
