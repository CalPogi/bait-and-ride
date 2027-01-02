--!strict
-- Creates every remote in ReplicatedStorage.Remotes and wraps handlers so a bad payload or a
-- handler error never kills the connection. Validate payload types inside each handler.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gubernaut = require(script.Parent.Gubernaut)

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local events: { [string]: RemoteEvent } = {}
for _, name in Remotes.ALL do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	events[name] = remote
end
folder.Parent = ReplicatedStorage

local Net = {}

function Net.on(name: string, handler: (Player, ...unknown) -> ())
	local remote = events[name]
	assert(remote, "unknown remote " .. name)
	remote.OnServerEvent:Connect(function(player: Player, ...: unknown)
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] {name} from {player.Name} failed: {err}`)
			Gubernaut.error(player, tostring(err))
		end
	end)
end

function Net.fire(player: Player, name: string, ...: any)
	events[name]:FireClient(player, ...)
end

function Net.notice(player: Player, text: string)
	events[Remotes.Notice]:FireClient(player, text)
end

return table.freeze(Net)
