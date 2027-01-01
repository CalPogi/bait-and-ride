--!strict
-- World input for the core loop. The cast text at the bottom of the HUD is the control on touch; on desktop the player can also hold the left mouse anywhere on the world.
--   R → reel in. The ride has its own controls (Controllers/Ride).
-- Studio-only dev keys: G sell Common + Uncommon, P place best fish, C collect tank, B next rod.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.Parent.State)
local Actions = require(script.Parent.Parent.Actions)

local FishingInput = {}

local function devKey(key: Enum.KeyCode)
	local p = State.profile
	if not p then
		return
	end
	if key == Enum.KeyCode.G then
		Actions.send(Remotes.SellFilter, {
			rarities = { "Common", "Uncommon" },
			sizes = { "Small", "Normal", "Big", "Huge", "Colossal" },
			keepBest = true,
		})
	elseif key == Enum.KeyCode.C then
		Actions.send(Remotes.CollectTank)
	elseif key == Enum.KeyCode.P and #p.bag > 0 then
		local best = p.bag[1]
		for _, item in p.bag do
			if Economy.tankIncome(p, item) > Economy.tankIncome(p, best) then
				best = item
			end
		end
		Actions.send(Remotes.PlaceFish, best.uid)
	elseif key == Enum.KeyCode.B then
		for _, rod in Gear.rods do
			if not p.ownedRods[rod.id] then
				if p.coins >= rod.price then
					Actions.send(Remotes.Buy, "rod", rod.id)
					task.delay(0.3, Actions.send, Remotes.Equip, "rod", rod.id)
				end
				return
			end
		end
	end
end

function FishingInput.start()
	State.listen()
	local dev = RunService:IsStudio()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		-- a bite is short, so on touch a tap anywhere hooks the fish
		if
			t == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonR2
			or (t == Enum.UserInputType.Touch and State.phase == "Bite")
		then
			Actions.press()
		elseif input.KeyCode == Enum.KeyCode.R then
			Actions.reel()
		elseif dev then
			devKey(input.KeyCode)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if
			t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonR2
		then
			Actions.release()
		end
	end)
end

return FishingInput
