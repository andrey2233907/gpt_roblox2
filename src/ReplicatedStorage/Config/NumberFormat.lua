-- NumberFormat: форматирование гигантских чисел (1.25K, 3.4M, 12.5Qa...) и парсинг ввода.
local NumberFormat = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local function log10(n)
	return math.log(n) / math.log(10)
end

-- Округление до 2 знаков с обрезкой вида 2.00 -> 2
local function trim(txt)
	if txt:find("%.", 1, true) then
		txt = txt:gsub("0+$", "")
		txt = txt:gsub("%.$", "")
	end
	return txt
end

function NumberFormat.format(n)
	if n == nil then
		return "0"
	end
	if n ~= n or n == math.huge then
		return "∞"
	end
	n = math.floor(n)
	if n < 0 then
		return "-" .. NumberFormat.format(-n)
	end
	if n < 1000 then
		return tostring(n)
	end
	local tier = math.floor(log10(n) / 3)
	if tier < 1 then
		tier = 1
	end
	if tier >= #SUFFIXES then
		local mant = n / (10 ^ (tier * 3))
		return trim(string.format("%.2f", mant)) .. "e" .. tostring(tier * 3)
	end
	local scaled = n / (10 ^ (tier * 3))
	return trim(string.format("%.2f", scaled)) .. SUFFIXES[tier + 1]
end

-- "123", "1.5K", "2M", "1e6" -> число (или nil)
function NumberFormat.parse(str)
	if type(str) == "number" then
		return str
	end
	if type(str) ~= "string" then
		return nil
	end
	str = str:gsub("%s", ""):upper()
	if str == "" then
		return nil
	end
	local direct = tonumber(str)
	if direct then
		return direct
	end
	local suffixMap = {
		K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15, QI = 1e18,
		SX = 1e21, SP = 1e24, OC = 1e27, NO = 1e30, DC = 1e33,
	}
	local num, suf = str:match("^([%d%.]+)(%a*)$")
	if num and suf ~= "" then
		local mult = suffixMap[suf]
		local value = tonumber(num)
		if mult and value then
			return value * mult
		end
		return nil
	end
	return nil
end

return NumberFormat
