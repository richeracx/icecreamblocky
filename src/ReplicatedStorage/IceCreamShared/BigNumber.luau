local BigNumber = {}

local SUFFIXES = {
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
	"Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg"
}

function BigNumber.Format(n)
	n = tonumber(n) or 0
	if n ~= n then return "0" end
	if n == math.huge then return "INF" end
	if n < 0 then return "-" .. BigNumber.Format(-n) end
	if n < 1000 then
		return tostring(math.floor(n + 0.0001))
	end
	local exp = math.floor(math.log10(n) / 3)
	exp = math.clamp(exp, 1, #SUFFIXES - 1)
	local scaled = n / (10 ^ (exp * 3))
	if scaled >= 100 then
		return string.format("%.0f%s", scaled, SUFFIXES[exp + 1])
	elseif scaled >= 10 then
		return string.format("%.1f%s", scaled, SUFFIXES[exp + 1])
	else
		return string.format("%.2f%s", scaled, SUFFIXES[exp + 1])
	end
end

function BigNumber.Money(n)
	return "$" .. BigNumber.Format(n)
end

return BigNumber
