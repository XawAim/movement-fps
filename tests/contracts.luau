--!strict
local Contracts = require("../src/shared/Contracts")

local function validMovement()
	return {
		version = Contracts.VERSION,
		sequence = 1,
		tick = 42,
		position = { x = 0, y = 0, z = 0 },
		velocity = { x = 1, y = 0, z = 0 },
		yaw = 0,
		state = "SPRINT",
		grounded = true,
		sliding = false,
		diving = false,
		prone = false,
		crouching = false,
	}
end

return function(Framework)
	Framework.test("movement snapshot accepts valid payload", function()
		local ok, err = Contracts.MovementSnapshot.validate(validMovement())
		Framework.truthy(ok, tostring(err))
	end)

	Framework.test("movement snapshot rejects bad version", function()
		local payload = validMovement()
		payload.version = "0.9.0"
		local ok = Contracts.MovementSnapshot.validate(payload)
		Framework.falsy(ok)
	end)

	Framework.test("movement correction validates", function()
		local payload = {
			version = Contracts.VERSION,
			sequence = 1,
			position = { x = 1, y = 2, z = 3 },
			hard = true,
			reason = "horizontal",
		}
		Framework.truthy(Contracts.MovementCorrection.validate(payload))
		payload.position = { x = 0 / 0, y = 0, z = 0 }
		Framework.falsy(Contracts.MovementCorrection.validate(payload))
	end)

	Framework.test("fire request requires unit direction", function()
		local base = {
			version = Contracts.VERSION,
			sequence = 3,
			clientTime = 1,
			weaponId = "ar_v0",
			origin = { x = 0, y = 0, z = 0 },
			direction = { x = 2, y = 0, z = 0 },
			ads = false,
			crouching = false,
			prone = false,
		}
		Framework.falsy(Contracts.FireRequest.validate(base))
		base.direction = { x = 1, y = 0, z = 0 }
		Framework.truthy(Contracts.FireRequest.validate(base))
	end)

	Framework.test("damage event rejects zero damage", function()
		local payload = {
			version = Contracts.VERSION,
			eventId = "evt-1",
			serverTime = 1,
			attackerUserId = 1,
			victimUserId = 2,
			weaponId = "ar_v0",
			amount = 0,
			hitPart = "Head",
			headshot = true,
			point = { x = 0, y = 0, z = 0 },
		}
		Framework.falsy(Contracts.DamageEvent.validate(payload))
		payload.amount = 36
		Framework.truthy(Contracts.DamageEvent.validate(payload))
	end)

	Framework.test("ammo state validates and rejects negative magazine", function()
		local payload = {
			version = Contracts.VERSION,
			weaponId = "honey_badger",
			magazine = 30,
			reserve = 120,
			reloading = false,
		}
		Framework.truthy(Contracts.AmmoState.validate(payload))
		payload.magazine = -1
		Framework.falsy(Contracts.AmmoState.validate(payload))
	end)

	Framework.test("reload request requires weapon id", function()
		Framework.falsy(Contracts.ReloadRequest.validate({ version = Contracts.VERSION }))
		Framework.truthy(Contracts.ReloadRequest.validate({ version = Contracts.VERSION, weaponId = "honey_badger" }))
	end)

	Framework.test("weapon definition rejects negative rpm", function()
		local payload = {
			version = Contracts.VERSION,
			id = "ar_v0",
			class = "ar",
			damage = 24,
			headshotMultiplier = 1.5,
			rpm = -1,
			magazine = 30,
			reserve = 90,
			reloadTime = 2.4,
			spreadDeg = 1.2,
			rangeStuds = 200,
			movementMultiplier = 0.95,
			pellets = 1,
		}
		Framework.falsy(Contracts.WeaponDefinition.validate(payload))
		payload.rpm = 600
		Framework.truthy(Contracts.WeaponDefinition.validate(payload))
	end)
end
