--!strict
-- Токен-бакет для remote-слоя. Чистый Luau, без Roblox API.

export type Bucket = {
	tokens: number,
	lastRefill: number,
}

local RateLimiter = {}

function RateLimiter.new(now: number, burst: number): Bucket
	return {
		tokens = burst,
		lastRefill = now,
	}
end

function RateLimiter.update(bucket: Bucket, now: number, ratePerSecond: number, burst: number): Bucket
	local elapsed = math.max(0, now - bucket.lastRefill)
	local tokens = math.min(burst, bucket.tokens + elapsed * ratePerSecond)
	return {
		tokens = tokens,
		lastRefill = now,
	}
end

function RateLimiter.tryConsume(bucket: Bucket, now: number, ratePerSecond: number, burst: number): (boolean, Bucket)
	local updated = RateLimiter.update(bucket, now, ratePerSecond, burst)
	if updated.tokens < 1 then
		return false, updated
	end
	updated.tokens -= 1
	return true, updated
end

return RateLimiter
