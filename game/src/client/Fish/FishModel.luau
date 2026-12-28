--!strict
-- One 3D fish on this client. ReplicatedStorage.FishModels holds the skinned meshes, Shared/Data/FishRigs
-- how each one moves. new() returns nil when a species has no model yet, so callers just show nothing.
--
--   local fish = FishModel.new("clownfish", 0.4) -- sized by its weight
--   fish.model.Parent = workspace
--   fish:step(cframe, gone, pace, bend, t) -- every frame: place it and move its bones
--   fish:destroy()
--
-- cframe is the fish's origin (about its middle), facing -Z. gone: how far it has swum, pace: its speed
-- now, both as a share of cruising (`cruise`, studs a second at this size); FishPose.step explains them.
-- place() only moves it, for fish too far away to pose every frame.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local FishSize = require(ReplicatedStorage.Shared.FishSize)
local FishGlow = require(script.Parent.FishGlow)
local FishPose = require(script.Parent.FishPose)

local FishModel = {}
FishModel.__index = FishModel

type Fields = {
	model: Model,
	part: MeshPart,
	speciesId: string,
	scale: number, -- studs for each unit of the rig
	cruise: number,
	bones: number, -- how many bones step() moves
	pose: FishPose.Pose,
	seat: CFrame, -- from the fish's origin to the part's centre
	look: FishGlow.Glow?,
}
export type FishModel = typeof(setmetatable({} :: Fields, FishModel))

local rigs: { [string]: FishPose.Rig | false } = {}

-- How a species moves and measures, or nil without one.
function FishModel.rig(speciesId: string): FishPose.Rig?
	local known = rigs[speciesId]
	if known == nil then
		local folder = ReplicatedStorage.Shared.Data:FindFirstChild("FishRigs")
		local module = folder and folder:FindFirstChild(speciesId)
		if not (module and module:IsA("ModuleScript")) then
			return nil -- not remembered: it may still be on its way
		end
		known = (require :: any)(module) :: FishPose.Rig
		rigs[speciesId] = known
	end
	return known or nil
end

-- `scale` replaces the size its weight gives, for a tank that has to fit it in. `seed` makes two fish of
-- a kind blink and look about at different moments.
function FishModel.new(speciesId: string, kg: number, scale: number?, seed: number?): FishModel?
	local species = Fish.byId[speciesId]
	local folder = ReplicatedStorage:FindFirstChild("FishModels")
	local source = folder and folder:FindFirstChild(speciesId)
	local rig = FishModel.rig(speciesId)
	if not (species and rig and source and source:IsA("MeshPart")) then
		return nil
	end

	local part = source:Clone()
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	local model = Instance.new("Model")
	model.Name = speciesId
	part.Parent = model
	model.PrimaryPart = part

	-- ScaleTo resizes the mesh and its bones together. The import's own scale is measured, not assumed.
	local size = scale or FishSize.scale(species, rig.box, kg)
	local pose = FishPose.new(part, rig, seed)
	if pose then
		model:ScaleTo(size / pose.scale)
		pose = FishPose.new(part, rig, seed)
	end
	if not pose then
		warn(`[FishModel] the bones of {speciesId} don't fit its rig`)
		model:Destroy()
		return nil
	end

	return setmetatable(
		{
			model = model,
			part = part,
			speciesId = speciesId,
			scale = pose.scale,
			cruise = rig.move.cruise * pose.scale,
			bones = #pose.joints,
			pose = pose,
			seat = pose.origin:Inverse(),
			look = nil,
		} :: Fields,
		FishModel
	)
end

local fetching: { [string]: number } = {} -- when each species was asked for
local fetched: { [string]: boolean } = {}
local TRIES = 4 -- a picture that failed is asked for again after 1, 2 and 4 seconds
local PATIENCE = 20 -- seconds, then a fish shows as it is

-- Starts downloading a species' mesh and picture, and says if it can be shown without being grey or
-- missing: true once they are here, or every try has failed. Never yields, so ask again on a later frame.
function FishModel.fetch(speciesId: string): boolean
	if fetched[speciesId] then
		return true
	end
	local folder = ReplicatedStorage:FindFirstChild("FishModels")
	local source = folder and folder:FindFirstChild(speciesId)
	if not source then
		return true -- nothing to wait for: new() decides
	end
	local since = fetching[speciesId]
	if not since then
		fetching[speciesId] = os.clock()
		task.spawn(function()
			for try = 1, TRIES do
				local failed: string? = nil
				ContentProvider:PreloadAsync(
					{ source },
					function(id: string, status: Enum.AssetFetchStatus)
						if status ~= Enum.AssetFetchStatus.Success then
							failed = `{id} {status.Name}`
						end
					end
				)
				if not failed then
					break
				elseif try == TRIES then
					warn(`[FishModel] {speciesId} did not load: {failed}`)
				else
					task.wait(2 ^ (try - 1))
				end
			end
			fetched[speciesId] = true
		end)
		return fetched[speciesId] == true
	end
	return os.clock() - since > PATIENCE
end

-- Starts fetching every fish of a rarity, so the one that is caught is not grey at first.
function FishModel.preload(rarity: string)
	for id, species in Fish.byId do
		if species.rarity == rarity then
			FishModel.fetch(id)
		end
	end
end

-- Turns the glow of a Legendary or a Mythic on or off. Other fish have none.
function FishModel.glow(self: FishModel, on: boolean)
	local look = self.look
	if on and not look then
		self.look = FishGlow.new(self.part, self.speciesId, self.pose)
	elseif look and not on then
		look:destroy()
		self.look = nil
	end
end

function FishModel.place(self: FishModel, origin: CFrame)
	self.part.CFrame = origin * self.seat
end

function FishModel.step(
	self: FishModel,
	origin: CFrame,
	gone: number,
	pace: number,
	bend: number,
	t: number
)
	self.part.CFrame = origin * self.seat
	FishPose.step(self.pose, t, gone, pace, bend)
	local look = self.look
	if look then
		look:step(t)
	end
end

function FishModel.destroy(self: FishModel)
	self:glow(false)
	self.model:Destroy()
end

return FishModel
