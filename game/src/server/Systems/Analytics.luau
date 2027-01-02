--!strict
-- Quit tracking: tells Roblox's own analytics (free, shown on the Creator Dashboard) how far players get
-- and where they leave. The logic is in server/Analytics/Tracker; this file connects it to the game.
--
-- Roblox takes these events only from live servers, not from Studio. In Studio nothing is sent; set the
-- workspace attribute "AnalyticsDebug" to true to see every event in the Output instead.
-- Analytics must never break the game, so every call is wrapped in pcall.

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Tracker = require(script.Parent.Parent.Analytics.Tracker)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)
local Inventory = require(script.Parent.Inventory)

local LIVE = not RunService:IsStudio()
local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local function debugPrint(...: any)
	if workspace:GetAttribute("AnalyticsDebug") == true then
		print("[Analytics]", ...)
	end
end

local function send(what: string, fn: () -> ())
	if not LIVE then
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		warn(`[Analytics] {what} failed: {err}`)
	end
end

local sink: Tracker.Sink = {
	onboarding = function(player, step, name)
		debugPrint(player.Name, "onboarding", step, name)
		send("onboarding", function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
	end,
	funnel = function(player, funnel, sessionId, step, name)
		debugPrint(player.Name, "funnel", funnel, step, name)
		send("funnel", function()
			AnalyticsService:LogFunnelStepEvent(player, funnel, sessionId, step, name)
		end)
	end,
	custom = function(player, name, value, fields)
		debugPrint(player.Name, "event", name, value, table.concat(fields, " | "))
		local custom: { [string]: string } = {}
		for i, key in FIELD_KEYS do
			if fields[i] then
				custom[key] = fields[i]
			end
		end
		send("event", function()
			AnalyticsService:LogCustomEvent(player, name, value, custom)
		end)
	end,
}

local tracker = Tracker.new({
	sink = sink,
	clock = os.clock,
	guid = function()
		return HttpService:GenerateGUID(false)
	end,
})

-- Keeps the last onboarding step in the save, so it is logged once and goes on in a later session.
local function keep(player: Player, value: number?)
	if value ~= nil then
		PlayerData.update(player, function(profile)
			profile.onboarding = value
		end)
	end
end

local Analytics = {}

function Analytics.init()
	PlayerData.loaded:Connect(function(player: Player, profile)
		keep(player, tracker.joined(player, profile))
	end)
	PlayerData.changed:Connect(function(player: Player)
		local profile = PlayerData.get(player)
		if profile then
			keep(player, tracker.changed(player, profile))
		end
	end)
	Fishing.PhaseChanged:Connect(function(player: Player, phase, data)
		keep(player, tracker.phase(player, phase, data or {}))
	end)
	Inventory.Sold:Connect(function(player: Player)
		keep(player, tracker.sold(player))
	end)
	Players.PlayerRemoving:Connect(function(player)
		tracker.left(player)
	end)
end

return Analytics
