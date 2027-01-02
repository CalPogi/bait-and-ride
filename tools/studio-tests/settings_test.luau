-- The settings menu's logic without Studio: lune run tools/studio-tests/settings_test.luau (from the repo)
-- Checks the rules in shared/SettingsRules, the server's save and the Setting remote (PlayerData,
-- Inventory), and on the client Controllers/Settings with LowGraphics. What only Studio can show (the
-- page itself, the sound getting quieter, shadows and embers going away) is in the pull request.
local task = require("@lune/task")
local offline = require("./offline")

local function check(name: string, ok: any)
	print((if ok then "ok    " else "FAIL  ") .. name)
	assert(ok, name)
end

local function signal()
	local list = {}
	local s = {}
	function s:Connect(fn)
		local c = { fn = fn }
		table.insert(list, c)
		function c:Disconnect()
			local i = table.find(list, c)
			if i then
				table.remove(list, i)
			end
		end
		return c
	end
	return s, function(...)
		for _, c in table.clone(list) do
			c.fn(...)
		end
	end
end

local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end

-- ---------- the rules ----------
local Rules = offline.load({ typeof = type })("shared/SettingsRules")
local function same(a, b)
	for k, v in a do
		if b[k] ~= v then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local d = Rules.defaults()
check("defaults: full sound, normal graphics, camera shake on", same(d, { music = 1, sounds = 1, lowGraphics = false, shake = true }))
check("defaults are a new table each time", Rules.defaults() ~= Rules.defaults())
local n, v = Rules.check("music", 0.42)
check("a slider keeps steps of 5%", n == "music" and math.abs(v - 0.4) < 1e-9)
n, v = Rules.check("sounds", 7)
check("a slider over 100% is held at 100%", n == "sounds" and v == 1)
n, v = Rules.check("sounds", -3)
check("a slider under 0% is held at 0%", v == 0)
check("NaN is refused", Rules.check("music", 0 / 0) == nil)
check("a word for a slider is refused", Rules.check("music", "loud") == nil)
check("a number for a switch is refused", Rules.check("lowGraphics", 1) == nil)
n, v = Rules.check("lowGraphics", true)
check("a switch takes true or false", n == "lowGraphics" and v == true)
check("an unknown name is refused", Rules.check("fly", true) == nil)
check("a name that is not text is refused", Rules.check(5, true) == nil)
check("no save: the defaults", same(Rules.clean(nil), d))
check("a broken save: the defaults", same(Rules.clean("x"), d))
local mixed = Rules.clean({ music = 0.3, sounds = "x", lowGraphics = true, speed = 9 })
check(
	"a save keeps what is good, fixes what is not, drops what is unknown",
	same(mixed, { music = 0.3, sounds = 1, lowGraphics = true, shake = true })
)
check("an older save without camera shake gets it on", Rules.clean({ music = 0.5, sounds = 0.5, lowGraphics = false }).shake == true)

-- ---------- the server ----------
local added, fireAdded = signal()
local removing, fireRemoving = signal()
local disk: { [string]: any } = {}
local store = {}
function store:UpdateAsync(key, fn)
	local new = fn(copy(disk[key]))
	if new ~= nil then
		disk[key] = copy(new)
	end
	return copy(new)
end
local services: { [string]: any } = {
	ReplicatedStorage = offline.node(""),
	DataStoreService = {
		GetDataStore = function()
			return store
		end,
	},
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			return { ArePaidRandomItemsRestricted = false }
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
	Players = {
		PlayerAdded = added,
		PlayerRemoving = removing,
		GetPlayers = function()
			return {}
		end,
	},
}
local handlers, sent = {}, {}
local pushes = 0
local allow = true
local load = offline.load({
	game = {
		JobId = "test",
		GetService = function(_, name)
			return services[name]
		end,
		BindToClose = function() end,
	},
	workspace = {
		GetServerTimeNow = function()
			return 1_000_000
		end,
		GetAttribute = function()
			return nil
		end,
	},
	task = task,
	Instance = {
		new = function()
			local s, fire = signal()
			return {
				Event = s,
				Fire = function(_, ...)
					fire(...)
				end,
			}
		end,
	},
}, {
	["shared/Remotes"] = setmetatable({}, {
		__index = function(_, k)
			return k
		end,
	}),
	["shared/TankCode"] = {
		ATTRIBUTE = "Tank",
		write = function()
			return ""
		end,
	},
	["server/Net"] = {
		on = function(name, fn)
			handlers[name] = fn
		end,
		fire = function(_, name, ...)
			sent[name] = { ... }
			if name == "Profile" then
				pushes += 1
			end
		end,
		notice = function() end,
	},
	["server/RateLimit"] = {
		allow = function()
			return allow
		end,
	},
	["server/Systems/Fishing"] = {
		Caught = signal(),
		Ramp = signal(),
		phase = function()
			return "Idle"
		end,
	},
	["server/Systems/BaitStock"] = {
		remaining = function()
			return 99
		end,
		take = function() end,
	},
})
local PlayerData = load("server/Systems/PlayerData")
PlayerData.init()
load("server/Systems/Inventory").init()

local function join(id: number)
	local seen = {}
	local player = { UserId = id, Parent = {}, Name = `p{id}` }
	function player:SetAttribute(k, x)
		seen[k] = x
	end
	function player:GetAttribute(k)
		return seen[k]
	end
	fireAdded(player)
	task.wait() -- profile pushes are deferred
	return player, PlayerData.get(player)
end

local me, p = join(1)
check("a new player gets the default settings", same(p.settings, d))
handlers.Setting(me, "music", 0.25)
check("the Setting remote saves a slider", p.settings.music == 0.25)
handlers.Setting(me, "lowGraphics", true)
check("the Setting remote saves a switch", p.settings.lowGraphics == true)
handlers.Setting(me, "music", "loud")
handlers.Setting(me, "music", 0 / 0)
handlers.Setting(me, "shake", 0)
handlers.Setting(me, "coins", 1e9)
handlers.Setting(me, { "music" }, 1)
check("bad names and values change nothing", p.settings.music == 0.25 and p.settings.shake == true and p.settings.coins == nil)
handlers.Setting(me, "sounds", 99)
check("a slider sent over 100% is kept at 100%", p.settings.sounds == 1)
task.wait()
local before = pushes
handlers.Setting(me, "music", 0.25)
task.wait()
check("the same value again is not sent back or saved again", pushes == before)
allow = false
handlers.Setting(me, "music", 0.8)
allow = true
check("too fast: refused", p.settings.music == 0.25)

fireRemoving(me)
check("leaving saves the settings", disk.u_1 and disk.u_1.settings.music == 0.25 and disk.u_1.settings.lowGraphics == true)
me, p = join(1)
check("coming back keeps them", p.settings.music == 0.25 and p.settings.lowGraphics == true)
fireRemoving(me)

disk.u_2 = { coins = 5, settings = { music = "x", sounds = 0.6, lowGraphics = 1, extra = true } }
me, p = join(2)
check("a broken save is fixed on join", same(p.settings, { music = 1, sounds = 0.6, lowGraphics = false, shake = true }))
fireRemoving(me)
disk.u_3 = { coins = 5 }
me, p = join(3)
check("a save from before settings gets the defaults", same(p.settings, d))
fireRemoving(me)

-- ---------- the client ----------
local function fake(class: string, props: { [string]: any }?): any
	local o = props or {}
	o.ClassName = class
	o.Name = o.Name or class
	o.kids = {}
	local isA = {
		ParticleEmitter = { ParticleEmitter = true },
		Fire = { Fire = true },
		PointLight = { PointLight = true, Light = true },
		SpotLight = { SpotLight = true, Light = true },
		BloomEffect = { BloomEffect = true, PostEffect = true },
		SunRaysEffect = { SunRaysEffect = true, PostEffect = true },
		BlurEffect = { BlurEffect = true, PostEffect = true },
		Beam = { Beam = true },
		Folder = { Folder = true },
	}
	function o:IsA(c)
		return (isA[class] or {})[c] == true
	end
	function o:GetChildren()
		return table.clone(o.kids)
	end
	function o:GetDescendants()
		local all = {}
		local function walk(x)
			for _, k in x.kids do
				table.insert(all, k)
				walk(k)
			end
		end
		walk(o)
		return all
	end
	return o
end
local function put(child, parent)
	child.Parent = parent
	table.insert(parent.kids, child)
	return child
end

local lighting = fake("Lighting", { GlobalShadows = true })
local bloom = put(fake("BloomEffect", { Enabled = true }), lighting)
local rays = put(fake("SunRaysEffect", { Enabled = true }), lighting)
local blur = put(fake("BlurEffect", { Enabled = true }), lighting)
local mapAdded, fireMapAdded = signal()
local map = fake("Folder", { Name = "Map", DescendantAdded = mapAdded })
local pit = put(fake("Folder"), map)
local embers = put(fake("ParticleEmitter", { Enabled = true }), pit)
local off = put(fake("ParticleEmitter", { Enabled = false }), pit)
local flame = put(fake("Fire", { Enabled = true }), pit)
local lamp = put(fake("PointLight", { Enabled = true, Shadows = true }), pit)
local falls = put(fake("Beam", { Enabled = true }), pit)
local outside = fake("ParticleEmitter", { Enabled = true, Parent = {} }) -- a ride effect, not in the map

local clientGlobals = {
	game = {
		GetService = function(_, name)
			return if name == "Lighting" then lighting else offline.node("")
		end,
	},
	workspace = {
		FindFirstChild = function(_, name)
			return if name == "Map" then map else nil
		end,
	},
	warn = function() end,
	Instance = {
		new = function()
			local s, fire = signal()
			return {
				Event = s,
				Fire = function(_, ...)
					fire(...)
				end,
			}
		end,
	},
	setmetatable = setmetatable,
}

local Low = offline.load(clientGlobals)("client/LowGraphics")
Low.set(true)
check("low graphics: no sun shadows", lighting.GlobalShadows == false)
check("low graphics: no bloom or sun rays", not bloom.Enabled and not rays.Enabled)
check("low graphics: the menus' blur stays", blur.Enabled == true)
check("low graphics: no embers or fire in the map", not embers.Enabled and not flame.Enabled)
check("low graphics: lamps still shine, without shadows", lamp.Enabled and not lamp.Shadows)
check("low graphics: the waterfall's beam stays", falls.Enabled == true)
check("low graphics: effects outside the map are left to their own code", outside.Enabled == true)
local late = put(fake("ParticleEmitter", { Enabled = true }), pit)
fireMapAdded(late)
check("low graphics: what streams in later is turned off too", late.Enabled == false)
Low.set(true)
Low.set(false)
check(
	"normal graphics: everything back as it was",
	lighting.GlobalShadows and bloom.Enabled and rays.Enabled and embers.Enabled and flame.Enabled and lamp.Shadows and late.Enabled
)
check("normal graphics: what was off stays off", off.Enabled == false)
local after = put(fake("ParticleEmitter", { Enabled = true }), pit)
fireMapAdded(after)
check("normal graphics: no longer watching the map", after.Enabled == true)

-- Controllers/Settings, with the save already there before it starts (the order is not fixed)
local volumes, fired = {}, {}
local profileChanged, fireProfile = signal()
local state = { profile = nil, ProfileChanged = profileChanged }
local smooth, show = { low = false }, { steady = false }
local lowSeen = nil
local function controller(profile)
	state.profile = profile
	table.clear(fired)
	return offline.load(clientGlobals, {
		["shared/Remotes"] = {
			Setting = "Setting",
			get = function()
				return {
					FireServer = function(_, ...)
						table.insert(fired, { ... })
					end,
				}
			end,
		},
		["client/Audio"] = {
			setVolume = function(name, part)
				volumes[name] = part
			end,
		},
		["client/LowGraphics"] = {
			set = function(on)
				lowSeen = on
			end,
		},
		["client/Controllers/Smooth"] = smooth,
		["client/Ride/Show"] = show,
		["client/State"] = state,
	})("client/Controllers/Settings")
end

local S = controller({ settings = { music = 0.2, sounds = 0.5, lowGraphics = true, shake = false } })
local told = {}
S.Changed:Connect(function(name, value)
	told[name] = value
end)
S.start()
check("join: the saved music volume is heard", volumes.Music == 0.2)
check("join: sounds set ambience and effects", volumes.Ambience == 0.5 and volumes.Effects == 0.5)
check("join: low graphics on", smooth.low == true and lowSeen == true)
check("join: no camera shake", show.steady == true)
check("join: the page is told each setting", told.music == 0.2 and told.shake == false)

S = controller(nil)
S.start()
check("before the save comes: the defaults", volumes.Music == 1 and smooth.low == false and lowSeen == false)
fireProfile({ settings = { music = 0.6, sounds = 1, lowGraphics = false, shake = true } })
check("the save that comes later is used", volumes.Music == 0.6)
fireProfile({ settings = { music = 0, sounds = 0, lowGraphics = true, shake = true } })
check("only the first save counts: later profiles don't undo a slider being dragged", volumes.Music == 0.6)

check("dragging a slider: heard at once", S.set("sounds", 0.3, false) and volumes.Effects == 0.3)
check("dragging a slider: nothing sent yet", #fired == 0)
S.set("sounds", 0.35, true)
check("letting go: sent once, with the value", #fired == 1 and fired[1][1] == "sounds" and fired[1][2] == 0.35)
check("a bad value from a page changes nothing and is not sent", S.set("sounds", "max", true) == false and #fired == 1 and S.get("sounds") == 0.35)
check("an unknown name changes nothing", S.set("speed", true, true) == false and #fired == 1)
S.set("lowGraphics", true, true)
check("the switch turns low graphics on at once", smooth.low and lowSeen)
print("all settings checks passed")
