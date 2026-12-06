--!strict
local RateLimiter = require("../src/shared/RateLimiter")

return function(Framework)
	Framework.test("rate limiter spends burst then refills", function()
		local bucket = RateLimiter.new(0, 2)
		local ok, updated = RateLimiter.tryConsume(bucket, 0, 20, 2)
		Framework.truthy(ok)
		local ok2, updated2 = RateLimiter.tryConsume(updated, 0, 20, 2)
		Framework.truthy(ok2)
		local ok3, updated3 = RateLimiter.tryConsume(updated2, 0, 20, 2)
		Framework.falsy(ok3)
		local ok4 = RateLimiter.tryConsume(updated3, 0.1, 20, 2)
		Framework.truthy(ok4)
	end)
end
