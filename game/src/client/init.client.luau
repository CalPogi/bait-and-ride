--!strict
-- Bait & Ride client entry point.

local Controllers = script:FindFirstChild("Controllers")

local loaded: { [string]: any } = {}
if Controllers then
	for _, child in Controllers:GetChildren() do
		if child:IsA("ModuleScript") then
			loaded[child.Name] = require(child) :: any
		end
	end
end

for _, controller in loaded do
	if typeof(controller.init) == "function" then
		controller.init()
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end

-- Download the painted UI art up front, so screens do not fill in piece by piece on first open.
task.spawn(function()
	local ids = {}
	for _, layer in require(script.Ui.Layers) :: any do
		if not layer.icon then
			table.insert(ids, layer.id)
		end
	end
	game:GetService("ContentProvider"):PreloadAsync(ids)
end)

print("[Bait & Ride] client started")
