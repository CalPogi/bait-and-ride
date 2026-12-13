--!strict
-- Payload checks for remote handlers. Everything from the client is `unknown` until checked.

local Guard = {}

function Guard.str(v: unknown, maxLen: number): string?
	if typeof(v) == "string" and #v > 0 and #v <= maxLen then
		return v
	end
	return nil
end

function Guard.num(v: unknown, min: number, max: number): number?
	if typeof(v) == "number" and v == v and v >= min and v <= max then
		return v
	end
	return nil
end

function Guard.strList(v: unknown, maxCount: number, maxLen: number): { string }?
	if typeof(v) ~= "table" then
		return nil
	end
	local out: { string } = {}
	for i, item in v :: { [unknown]: unknown } do
		if typeof(i) ~= "number" or #out >= maxCount then
			return nil
		end
		local s = Guard.str(item, maxLen)
		if not s then
			return nil
		end
		table.insert(out, s)
	end
	return out
end

function Guard.oneOf(v: unknown, options: { string }): string?
	if typeof(v) == "string" and table.find(options, v) then
		return v
	end
	return nil
end

return table.freeze(Guard)
