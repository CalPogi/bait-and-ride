--!strict
--!native
-- Small sums the ride's drawing uses everywhere.

local Num = {}

function Num.clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

function Num.mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- 0 before a, 1 after b, smooth in between.
function Num.ease(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 0 to 1 with a little overshoot, over `over` seconds.
function Num.pop(a: number, over: number?): number
	local u = math.clamp(a / (over or 0.28), 0, 1)
	return if u >= 1 then 1 else 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2
end

-- The same "random" number, 0 to 1, for the same n.
function Num.rand(n: number): number
	local s = math.sin(n * 127.1 + 311.7) * 43758.5453
	return s - math.floor(s)
end

-- A line through points { x, y }, straight in between.
function Num.curve(points: { { number } }, x: number): number
	local i = 1
	while i < #points - 1 and x > points[i + 1][1] do
		i += 1
	end
	local a, b = points[i], points[i + 1]
	return Num.mix(a[2], b[2], Num.clamp01((x - a[1]) / (b[1] - a[1])))
end

-- From a to b in an arc round c, the short way: a camera that walks round someone and never past them.
function Num.orbit(a: Vector3, b: Vector3, c: Vector3, t: number): Vector3
	local p, q = a - c, b - c
	local from = math.atan2(p.X, p.Z)
	local turn = (math.atan2(q.X, q.Z) - from + math.pi) % (2 * math.pi) - math.pi
	local w = from + turn * t
	local far = Num.mix(math.sqrt(p.X ^ 2 + p.Z ^ 2), math.sqrt(q.X ^ 2 + q.Z ^ 2), t)
	return c + Vector3.new(math.sin(w) * far, Num.mix(p.Y, q.Y, t), math.cos(w) * far)
end

return table.freeze(Num)
