--!strict
-- Минимальный тестовый раннер для Lune. Без зависимостей.

local Framework = {}

local tests: { { name: string, callback: () -> () } } = {}
local failures: { string } = {}
local assertions = 0

function Framework.test(name: string, callback: () -> ())
	tests[#tests + 1] = { name = name, callback = callback }
end

function Framework.equal(actual: any, expected: any, message: string?)
	assertions += 1
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", message or "equal", tostring(expected), tostring(actual)), 2)
	end
end

function Framework.truthy(value: any, message: string?)
	assertions += 1
	if not value then
		error(message or "expected truthy value", 2)
	end
end

function Framework.falsy(value: any, message: string?)
	assertions += 1
	if value then
		error(message or "expected falsy value", 2)
	end
end

function Framework.near(actual: number, expected: number, epsilon: number, message: string?)
	assertions += 1
	if math.abs(actual - expected) > epsilon then
		error(string.format("%s: expected %.6f ± %.6f, got %.6f", message or "near", expected, epsilon, actual), 2)
	end
end

function Framework.run(): number
	for _, test in tests do
		local ok, err = pcall(test.callback)
		if ok then
			print(string.format("ok   %s", test.name))
		else
			failures[#failures + 1] = string.format("%s: %s", test.name, tostring(err))
			print(string.format("FAIL %s", test.name))
			print("     " .. tostring(err))
		end
	end

	print(string.format("\n%d tests, %d assertions, %d failures", #tests, assertions, #failures))
	if #failures > 0 then
		return 1
	end
	return 0
end

return Framework
