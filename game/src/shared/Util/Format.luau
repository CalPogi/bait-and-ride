--!strict
-- Display helpers shared by every screen, so numbers read the same everywhere.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 12480000 -> "12.48M", 950 -> "950", 1500 -> "1.5K"
function Format.short(n: number): string
	local sign = if n < 0 then "-" else ""
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local text
	if i == 1 then
		text = tostring(math.floor(n))
	elseif n >= 100 then
		text = string.format("%d", math.floor(n))
	else
		text = (string.format("%.2f", math.floor(n * 100) / 100):gsub("%.?0+$", ""))
	end
	return sign .. text .. SUFFIXES[i]
end

-- 4412 -> "4,412"
function Format.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- Distance in metres. Short form for labels ("5.5 km"), long form for the cast reveal ("4,412 m").
function Format.distance(m: number, long: boolean?): string
	if long or m < 1000 then
		return Format.commas(m) .. " m"
	end
	return (string.format("%.1f", m / 1000):gsub("%.0$", "")) .. " km"
end

-- Weight in kg: 0.03 kg, 1.1 kg, 182 kg, 12.4K kg
function Format.weight(kg: number): string
	if kg < 1 then
		return (string.format("%.2f", kg):gsub("0$", "")) .. " kg"
	elseif kg < 100 then
		return (string.format("%.1f", kg):gsub("%.0$", "")) .. " kg"
	elseif kg < 10_000 then
		return (string.gsub(tostring(math.floor(kg)), "^(%d)(%d%d%d)$", "%1,%2")) .. " kg"
	end
	return Format.short(kg) .. " kg"
end

-- 125 -> "2:05"
function Format.clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return table.freeze(Format)
