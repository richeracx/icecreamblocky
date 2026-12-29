local GameConfig = {}

-- Exact 7-wing Ice Cream progression requested by user!
GameConfig.FLAVORS = {
	{
		index = 1, id = "vanilla", name = "Vanilla Classic", icon = "🍦",
		unlockCost = 0, baseValue = 2, valueUpgradeBaseCost = 15, indexReward = 150,
		scoopColor = Color3.fromRGB(255, 248, 226), glazeColor = Color3.fromRGB(244, 198, 134),
		accentColor = Color3.fromRGB(242, 184, 118), topping = "Caramel Drizzle",
		desc = "Silky classic vanilla bean swirl!"
	},
	{
		index = 2, id = "sprinkles", name = "Sprinkles", icon = "🧁",
		unlockCost = 2000, baseValue = 45, valueUpgradeBaseCost = 400, indexReward = 5000,
		scoopColor = Color3.fromRGB(255, 232, 246), glazeColor = Color3.fromRGB(118, 212, 255),
		accentColor = Color3.fromRGB(244, 114, 182), topping = "Rainbow Confetti",
		desc = "Party cream loaded with crispy rainbow sprinkles!"
	},
	{
		index = 3, id = "smores", name = "S'mores", icon = "🔥",
		unlockCost = 50000, baseValue = 950, valueUpgradeBaseCost = 9000, indexReward = 150000,
		scoopColor = Color3.fromRGB(142, 94, 62), glazeColor = Color3.fromRGB(252, 246, 238),
		accentColor = Color3.fromRGB(196, 122, 62), topping = "Toasted Marshmallow",
		desc = "Campfire cocoa cream with toasted marshmallow fluff!"
	},
	{
		index = 4, id = "double_chocolate", name = "Double Chocolate", icon = "🍫",
		unlockCost = 1500000, baseValue = 22000, valueUpgradeBaseCost = 220000, indexReward = 5000000,
		scoopColor = Color3.fromRGB(84, 48, 32), glazeColor = Color3.fromRGB(58, 32, 20),
		accentColor = Color3.fromRGB(132, 76, 48), topping = "Dark Fudge Chunks",
		desc = "Decadent double-churned Belgian dark chocolate!"
	},
	{
		index = 5, id = "lemon_sorbet", name = "Lemon Sorbet", icon = "🍋",
		unlockCost = 45000000, baseValue = 580000, valueUpgradeBaseCost = 6500000, indexReward = 150000000,
		scoopColor = Color3.fromRGB(255, 240, 108), glazeColor = Color3.fromRGB(168, 244, 212),
		accentColor = Color3.fromRGB(246, 202, 52), topping = "Candied Zest",
		desc = "Zesty sparkling citrus sorbet kissed with fresh mint!"
	},
	{
		index = 6, id = "raspberry_swirl", name = "Raspberry Swirl", icon = "🍓",
		unlockCost = 1500000000, baseValue = 18000000, valueUpgradeBaseCost = 200000000, indexReward = 5000000000,
		scoopColor = Color3.fromRGB(228, 48, 108), glazeColor = Color3.fromRGB(255, 232, 240),
		accentColor = Color3.fromRGB(224, 38, 92), topping = "Berry Ribbon",
		desc = "Velvet vanilla ribboned with tangy wild raspberry!"
	},
	{
		index = 7, id = "void_galaxy", name = "Void / Galaxy", icon = "🌌",
		unlockCost = 75000000000, baseValue = 750000000, valueUpgradeBaseCost = 10000000000, indexReward = 250000000000,
		scoopColor = Color3.fromRGB(88, 28, 158), glazeColor = Color3.fromRGB(56, 224, 255),
		accentColor = Color3.fromRGB(168, 85, 247), topping = "Stardust Pearls",
		desc = "Cosmic nebula gelato infused with shimmering stardust!"
	},
}

-- Per-wing upgrade board stats (exact 2x2 grid from My Cookie Factory!)
GameConfig.WING_UPGRADES = {
	value          = { name = "ICE CREAM VALUE", maxLevel = 35, mult = 1.58, icon = "🍦" },
	stockLimit     = { name = "STOCK LIMIT",     maxLevel = 11, mult = 1.78, baseLimit = 10, step = 2, icon = "📦" }, -- 10 -> 30 max!
	workerSpeed    = { name = "WORKER SPEED",    maxLevel = 9,  mult = 1.85, baseSpeed = 1.0, step = 0.5, icon = "⚡" }, -- 1x -> 5x max!
	restockerSpeed = { name = "RESTOCKER SPEED", maxLevel = 9,  mult = 1.85, baseSpeed = 1.0, step = 0.5, icon = "👟" }, -- 1x -> 5x max!
}

-- Global courtyard Customer Speed sign
GameConfig.CUSTOMER_SPEED = {
	baseCost = 1, mult = 1.72, maxLevel = 19, baseSpeed = 1.0, step = 0.5 -- 1x -> 10x max!
}

-- Rarity Mutations
GameConfig.MUTATIONS = {
	normal  = { name = "Normal",  mult = 1,  chance = 0.905, color = Color3.fromRGB(255, 255, 255) },
	golden  = { name = "Golden",  mult = 5,  chance = 0.08,  color = Color3.fromRGB(255, 212, 48) },
	rainbow = { name = "Rainbow", mult = 25, chance = 0.015, color = Color3.fromRGB(255, 92, 224) },
}

-- Config-driven Monetization Stubs (replace productId / passId with real Roblox IDs when publishing!)
GameConfig.ALLOW_STUDIO_TEST_PURCHASE = true
GameConfig.USE_DATASTORE_IN_STUDIO = false -- Set true if you enable Studio API Services!

GameConfig.GAMEPASSES = {
	{ id = "vip",              passId = 0, name = "VIP",              price = 299, color = Color3.fromRGB(255, 204, 42),  badge = "",   desc = "-VIP Crown Nametag\n-Permanent 3X Cash!" },
	{ id = "steal",            passId = 0, name = "STEAL ICE CREAMS", price = 199, color = Color3.fromRGB(168, 52, 238),  badge = "",   desc = "-Steal ice creams from\nother players' counters!" },
	{ id = "greedy_customers", passId = 0, name = "GREEDY CUSTOMERS", price = 249, color = Color3.fromRGB(58, 192, 248),  badge = "OP", desc = "-Customers buy 3\nice creams at a time!" },
	{ id = "icecream_master",  passId = 0, name = "SCOOP MASTER",     price = 240, color = Color3.fromRGB(238, 148, 48),  badge = "",   desc = "-2x Ice Cream Value\n-2x Golden Chance!" },
	{ id = "speed_master",     passId = 0, name = "SPEED MASTER",     price = 200, color = Color3.fromRGB(48, 168, 224),  badge = "",   desc = "-2x WalkSpeed\n-2x Customer Speed!" },
	{ id = "rebirth_master",   passId = 0, name = "REBIRTH MASTER",   price = 160, color = Color3.fromRGB(232, 68, 152),  badge = "",   desc = "-1.5x Investors\n-1.5x Cash Multi!" },
}

GameConfig.POTIONS = {
	{ id = "cust_15", stat = "customerSpeedBoost", duration = 900,  price = 9,  name = "2X CUSTOMER SPEED", sub = "15 mins", color = Color3.fromRGB(158, 62, 238) },
	{ id = "cust_30", stat = "customerSpeedBoost", duration = 1800, price = 16, name = "2X CUSTOMER SPEED", sub = "30 mins", color = Color3.fromRGB(138, 48, 218) },
	{ id = "cash_15", stat = "cashBoost",          duration = 900,  price = 9,  name = "2X CASH BOOST",     sub = "15 mins", color = Color3.fromRGB(48, 208, 88) },
	{ id = "cash_30", stat = "cashBoost",          duration = 1800, price = 16, name = "2X CASH BOOST",     sub = "30 mins", color = Color3.fromRGB(36, 186, 72) },
}

GameConfig.CASH_BUNDLES = {
	{ id = "cash_5m",  productId = 0, seconds = 300,   price = 16,  name = "CASH - 5 mins",  badge = "",           desc = "5 mins of profit\ninstantly!" },
	{ id = "cash_30m", productId = 0, seconds = 1800,  price = 54,  name = "CASH - 30 mins", badge = "",           desc = "30 mins of profit\ninstantly!" },
	{ id = "cash_3h",  productId = 0, seconds = 10800, price = 120, name = "CASH - 3 hours", badge = "",           desc = "3 hrs of profit\ninstantly!" },
	{ id = "cash_10h", productId = 0, seconds = 36000, price = 290, name = "CASH - 10 hours",badge = "BEST VALUE", desc = "10 hrs of profit\ninstantly!" },
}

GameConfig.STARTER_PACK = {
	productId = 0, price = 49, cash = 2000, goldCones = 10,
	name = "Starter Pack", desc = "$2K + 10 Gold Ice Creams!"
}

GameConfig.REBIRTH_MIN_CASH = 50000 -- Lifetime earned cash needed to start earning Investors!

GameConfig.SFX = {
	cash   = "rbxassetid://111982320099998",
	sale   = "rbxassetid://134810204798705",
	click  = "rbxassetid://121816752096933",
}

function GameConfig.GetFlavor(wingIndex)
	return GameConfig.FLAVORS[wingIndex] or GameConfig.FLAVORS[1]
end

function GameConfig.GetWingUpgradeCost(wingIndex, upgradeId, level)
	local fl = GameConfig.GetFlavor(wingIndex)
	local u = GameConfig.WING_UPGRADES[upgradeId]
	if not u then return 999999 end
	local base = (upgradeId == "value") and fl.valueUpgradeBaseCost or math.max(30, math.floor(fl.valueUpgradeBaseCost * (upgradeId == "stockLimit" and 2.0 or 1.4)))
	return math.floor(base * (u.mult ^ math.max(0, level - 1)))
end

function GameConfig.GetWingUnitValue(wingIndex, valueLevel)
	local fl = GameConfig.GetFlavor(wingIndex)
	return math.floor(fl.baseValue * (1.38 ^ math.max(0, valueLevel - 1)) + 0.5)
end

function GameConfig.GetWingStockLimit(stockLevel)
	return math.min(30, 10 + (stockLevel - 1) * 2)
end

function GameConfig.GetWingSpeed(level)
	return math.min(5.0, 1.0 + (level - 1) * 0.5)
end

function GameConfig.GetCustomerSpeedCost(level)
	return math.floor(GameConfig.CUSTOMER_SPEED.baseCost * (GameConfig.CUSTOMER_SPEED.mult ^ math.max(0, level - 1)))
end

function GameConfig.GetCustomerSpeed(level)
	return math.min(10.0, 1.0 + (level - 1) * 0.5)
end

function GameConfig.CalcPendingInvestors(lifetimeCash, currentInvestors, hasRebirthMaster)
	if lifetimeCash < GameConfig.REBIRTH_MIN_CASH then return 0 end
	local raw = math.floor(((lifetimeCash / GameConfig.REBIRTH_MIN_CASH) ^ 0.58) * 10)
	if hasRebirthMaster then raw = math.floor(raw * 1.5) end
	return math.max(0, raw - (currentInvestors or 0))
end

function GameConfig.GetInvestorMultiplier(investors, hasRebirthMaster)
	local bonus = (investors or 0) * 0.01 -- Each investor gives +1% cash!
	local mult = 1 + bonus
	if hasRebirthMaster then mult = mult * 1.5 end
	return mult
end

return GameConfig
