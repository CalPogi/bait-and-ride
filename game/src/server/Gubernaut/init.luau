--!strict
-- Gubernaut: tells your admin panel what happens in this game and does what you press there.
-- Put this folder in ServerScriptService. It runs on the server only and never talks to players' devices.
-- Start it once: require(ServerScriptService.Gubernaut).start(require(path.to.your.Setup))
--
-- Safe by design:
-- * It only makes calls out, over HTTPS, with a secret from Roblox's secrets store. Nothing can call in.
-- * It does an order once. The order's number is written down in your DataStore before it is carried out.
-- * It refuses an order that is for another game, another server, or too old.
-- * Before it changes a save it keeps a copy, and if the copy can't be kept, the save isn't touched.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
local TextService = game:GetService("TextService")

local Queue = require(script.Queue)
local Saves = require(script.Saves)
local Watch = require(script.Watch)

export type Item = Saves.Item
export type Sum = Saves.Sum
export type Setup = {
	url: string, -- your panel's address, https://... Empty: the kit does nothing at all
	secret: string?, -- the secret's name in Roblox (default "Gubernaut")
	words: { [string]: any }, -- what this game has, in its own words
	-- The save, as your game keeps it. nil while it is still loading.
	get: (player: Player) -> any?,
	-- In short, for the panel. Must be quick: it runs every few seconds.
	read: (save: any) -> Sum,
	-- Puts an older save in place of the current one. Keep what was bought with Robux.
	replace: (player: Player, old: any, now: any) -> (),
	-- Saves now and waits for it. true only when it is really saved.
	saveNow: (player: Player) -> boolean,
	message: (player: Player, text: string) -> (),
	give: ((player: Player, items: { Item }, product: string?, receipt: string?) -> { Item })?,
	take: ((player: Player, items: { Item }, receipt: string?) -> ())?,
	-- For games where money also sits in things that can be sold. Says what everything they have is worth (so selling
	-- is no gain), the most this player can make in a minute, and a text that changes when prices change for them.
	worth: ((save: any) -> ({ [string]: number }, { [string]: number }?, string?))?,
	actions: { [string]: (player: Player?, about: any) -> () }?,
	next: (() -> (number?, string?))?, -- the next event: when, and its name
}

local EVERY = 15 -- seconds between calls, unless the panel asks for sooner
local KEEP_EVERY = 300 -- seconds of play between kept moments
local KEEP = 24 -- how many are kept

local Kit = {}
local setup: Setup? = nil
local queue = Queue.new()
local percent: { [string]: number } = {}
local rev = 0
local sentWords = false
local nudge = false
local joinedAt: { [Player]: number } = {}
local stopped = false
local started = false

local function now(): number
	return DateTime.now().UnixTimestamp
end

-- ---------- what your game can call

-- Is this feature on for this player? The same player always gets the same answer for the same percent.
function Kit.feature(player: Player, id: string): boolean
	local p = percent[id]
	if p == nil and setup then
		for _, f in setup.words.features or {} do
			if f.id == id then
				p = f.percent or 0
			end
		end
	end
	return Queue.bucket(player.UserId, id) < (p or 0)
end

-- What someone is doing, in words: "sold a fish". It explains a cheater: "sold a fish 1,400 times".
function Kit.did(player: Player, what: string, times: number?)
	Watch.did(player.UserId, what, times or 1)
end

-- Money your game paid out, for a fish caught or a level done. It is never taken for cheating.
function Kit.earned(player: Player, money: string, amount: number)
	Watch.earned(player.UserId, money, amount)
end

-- A moment worth seeing on the player's page: "Caught a Royal Kraken".
function Kit.moment(player: Player, text: string)
	queue:add("moments", { u = player.UserId, t = now(), text = text })
end

-- A player asks for help, from your own form. Roblox's filter is for what players see, and only you read this.
function Kit.help(player: Player, text: string)
	queue:add("helps", {
		id = HttpService:GenerateGUID(false),
		u = player.UserId,
		t = now(),
		text = string.sub(text, 1, 400),
	})
	nudge = true
end

-- A Robux purchase. Call it when Roblox asks you to hand something out (given = false), and again once it is saved (true).
function Kit.purchase(
	player: Player,
	receipt: string,
	product: string,
	robux: number,
	given: boolean
)
	Watch.calm(player.UserId)
	queue:add("buys", {
		id = receipt,
		u = player.UserId,
		product = product,
		robux = robux,
		t = now(),
		given = given,
	})
end

-- An error your code caught while doing something for this player. Errors nobody caught are found by themselves,
-- but only this one says who was hit.
function Kit.error(player: Player?, message: string, source: string?)
	Watch.error(message, source, if player then player.UserId else nil)
end

-- A kind of problem only your game has. Name it under problems in your words.
function Kit.problem(kind: string, id: string, player: Player?, text: string, about: any?)
	queue:add("troubles", {
		kind = kind,
		id = id,
		u = if player then player.UserId else nil,
		t = now(),
		text = text,
		about = about,
	})
	nudge = true
end

-- ---------- carrying out orders

local orders: DataStore? = nil
-- Orders this server has done, so an answer that got lost on the way can be given again.
local done: { [string]: any } = {}

local function filtered(player: Player, text: string): string
	-- Words typed on a website must go through Roblox's filter before a player sees them.
	local result = TextService:FilterStringAsync(text, player.UserId)
	return result:GetNonChatStringForUserAsync(player.UserId)
end

local function after(s: Setup, player: Player): Sum?
	Watch.calm(player.UserId)
	local save = s.get(player)
	return if save ~= nil then s.read(save) else nil
end

local doing: { [string]: (s: Setup, step: any, player: Player?, userId: number?, name: string) -> any } =
	{}

function doing.ban(_, step, _, userId)
	local seconds = if step["until"] == -1 then -1 else math.max(60, step["until"] - now())
	Players:BanAsync({
		UserIds = { userId :: number },
		ApplyToUniverse = true,
		Duration = seconds,
		DisplayReason = string.sub(step.reason, 1, 400),
		PrivateReason = "From Gubernaut",
		ExcludeAltAccounts = not step.alts,
	} :: any)
	return {}
end
function doing.unban(_, _, _, userId)
	Players:UnbanAsync({ UserIds = { userId :: number }, ApplyToUniverse = true } :: any)
	return {}
end
function doing.rewind(s, step, player, _, name)
	assert(player, "They left the game.")
	Saves.swap(s, player, step.to, name)
	return { after = after(s, player) }
end
function doing.restore(s, step, player, _, name)
	assert(player, "They left the game.")
	Saves.swap(s, player, step.copy, name)
	return { after = after(s, player) }
end
function doing.message(s, step, player)
	assert(player, "They left the game.")
	s.message(player, filtered(player, step.text))
	return {}
end
function doing.give(s, step, player)
	assert(player, "They left the game.")
	assert(s.give, "This game’s setup doesn’t say how to give things.")
	local product = if step.product ~= "" then step.product else nil
	local receipt = if step.receipt ~= "" then step.receipt else nil
	local gave = s.give(player, step.items, product, receipt)
	assert(s.saveNow(player), "It was given, but the save didn’t go through yet.")
	return { gave = gave, after = after(s, player) }
end
function doing.take(s, step, player)
	assert(player, "They left the game.")
	assert(s.take, "This game’s setup doesn’t say how to take things back.")
	s.take(player, step.items, if step.receipt ~= "" then step.receipt else nil)
	assert(s.saveNow(player), "It was taken, but the save didn’t go through yet.")
	return { after = after(s, player) }
end
function doing.act(s, step, player)
	local act = s.actions and s.actions[step.action]
	assert(act, "This game doesn’t know how to do that.")
	act(player, step.about)
	return {}
end

-- true when no server has started this order yet, and from now on it is ours.
local function claim(id: string): (boolean, any)
	local store = orders
	if not store then
		return false,
			{
				err = "This server can’t use DataStores, so it can’t be sure an order is done only once.",
			}
	end
	local mine, before = false, nil
	local ok, err = pcall(function()
		store:UpdateAsync(id, function(old: any)
			mine, before = old == nil, old
			return if old == nil then { job = game.JobId, t = now() } else nil
		end)
	end)
	if not ok then
		return false, { err = `Roblox’s DataStore didn’t answer: {err}` }
	end
	if mine then
		return true, nil
	end
	return false,
		(before :: any).result or {
			err = "Another server started this and never said how it went. Check the player before you do it again.",
		}
end

local function carryOut(s: Setup, order: any): any
	local id: string = order.id
	if done[id] then
		return done[id]
	end
	if order.universe ~= game.GameId or order.job ~= game.JobId then
		return {
			order = id,
			ok = false,
			steps = { { ok = false, err = "That order was for another game or server." } },
		}
	end
	if now() > order["until"] then
		return {
			order = id,
			ok = false,
			steps = { { ok = false, err = "That order came too late, so it wasn’t done." } },
		}
	end
	local player = if order.u then Players:GetPlayerByUserId(order.u) else nil
	local mine, before = claim(id)
	if not mine then
		local r = if before.steps
			then before
			else { order = id, ok = false, steps = { { ok = false, err = before.err } } }
		if before.steps then
			done[id] = r
		end
		return r
	end
	local steps, ok = {}, true
	for i, step in order.steps do
		local act = doing[step["do"]]
		local good, r = pcall(function()
			assert(act, "This kit is too old for that. Update it in Studio.")
			return act(s, step, player, order.u, `{id}-{i - 1}`)
		end)
		if good then
			r.ok = true
		else
			-- Drop "ServerScriptService.Gubernaut:123:" from the front: people read this.
			r = { ok = false, err = (string.gsub(tostring(r), "^[%w%._]+:%d+: ", "")) }
			ok = false
		end
		table.insert(steps, r)
		if not ok then
			break
		end
	end
	local r = { order = id, ok = ok, steps = steps }
	done[id] = r
	pcall(function()
		(orders :: DataStore):UpdateAsync(id, function(old: any)
			old = old or {}
			old.result = r
			return old
		end)
	end)
	return r
end

-- ---------- talking to the panel

local function call(s: Setup, key: Secret): number
	local here = {}
	for _, player in Players:GetPlayers() do
		local save = s.get(player)
		if save ~= nil then
			local on = {}
			for _, f in s.words.features or {} do
				if Kit.feature(player, f.id) then
					table.insert(on, f.id)
				end
			end
			local main = s.words.money and s.words.money[1]
			local sum = s.read(save)
			table.insert(here, {
				player.UserId,
				player.Name,
				if main then math.floor(sum.m[main.id] or 0) else 0,
				on,
			})
		end
	end
	local at, label = nil, nil
	if s.next then
		at, label = s.next()
	end
	local batch = queue:take()
	local body = table.clone(batch)
	body.universe, body.job, body.version, body.rev =
		game.GameId, game.JobId, game.PlaceVersion, rev
	body.here = here
	body.next = if at and label then { at = math.floor(at), label = label } else nil
	if not sentWords then
		body.words = s.words
	end
	local ok, res = pcall(HttpService.RequestAsync, HttpService, {
		Url = s.url .. "/kit/v1/sync",
		Method = "POST",
		Headers = {
			["Content-Type"] = "application/json",
			Authorization = key:AddPrefix("Bearer "),
		} :: any,
		Body = HttpService:JSONEncode(body),
	})
	if not ok or not res.Success then
		queue:putBack(batch) -- nothing is lost, it goes with the next call
		local why = if ok then `{res.StatusCode} {string.sub(res.Body, 1, 200)}` else tostring(res)
		warn(`[Gubernaut] The panel didn’t take the report: {why}`)
		return if ok and (res.StatusCode == 401 or res.StatusCode == 403) then 120 else 30
	end
	sentWords = true
	local answer = HttpService:JSONDecode(res.Body)
	if answer.words then
		sentWords = false
	end
	rev = answer.features.rev
	table.clear(percent)
	for id, p in answer.features.percent do
		percent[id] = p
	end
	for _, order in answer.orders do
		-- One after the other, so two orders never touch one save at the same time.
		queue:add("results", carryOut(s, order))
		nudge = true
	end
	return answer.again or EVERY
end

-- ---------- players

local function onJoined(s: Setup, player: Player)
	while player.Parent and s.get(player) == nil do
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	joinedAt[player] = os.clock()
	local sum = s.read(s.get(player))
	queue:add("joins", { u = player.UserId, name = player.Name, sum = sum })
	Watch.start(player.UserId, sum)
	nudge = true -- something may be waiting for them
	while player.Parent and joinedAt[player] do
		local save = s.get(player)
		if save ~= nil then
			local slot = Saves.keep(player.UserId, save)
			if slot then
				queue:add(
					"points",
					{ u = player.UserId, t = now(), slot = slot, sum = s.read(save) }
				)
				Watch.kept(player.UserId, slot)
			end
		end
		task.wait(KEEP_EVERY)
	end
end
local function onLeft(s: Setup, player: Player)
	local since = joinedAt[player]
	joinedAt[player] = nil
	Watch.stop(player.UserId)
	Saves.forget(player.UserId)
	if since then
		local save = s.get(player)
		queue:add("leaves", {
			u = player.UserId,
			mins = math.floor((os.clock() - since) / 60),
			sum = if save ~= nil then s.read(save) else nil,
		})
	end
end

-- Looks at everyone's money every 5 seconds. Your game's code needs no change for this.
local function watchMoney(s: Setup)
	while not stopped do
		task.wait(5)
		for _, player in Players:GetPlayers() do
			local save = s.get(player)
			if save ~= nil then
				local worth, most, stamp = nil, nil, nil
				if s.worth then
					worth, most, stamp = s.worth(save)
				end
				local found =
					Watch.look(player.UserId, s.read(save), s.words.money or {}, worth, most, stamp)
				if found then
					found.u, found.t = player.UserId, now()
					-- The moment before it happened must not be written over by newer ones.
					found.slot = if found.slot then Saves.pin(player.UserId, found.slot) else nil
					if found.slot then
						local was = found.slot
						queue:add(
							"points",
							{ u = player.UserId, t = found.at, slot = was, sum = found.sum }
						)
					end
					found.at, found.sum = nil, nil
					queue:add("cheats", found)
					nudge = true
				end
			end
		end
	end
end

function Kit.start(s: Setup)
	assert(not started, "[Gubernaut] start was called twice")
	if s.url == "" then
		setup = s -- features still answer with the percent in your words
		return
	end
	assert(RunService:IsServer(), "[Gubernaut] runs on the server only")
	assert(
		string.match(s.url, "^https://")
			or (RunService:IsStudio() and string.match(s.url, "^http://localhost")),
		"[Gubernaut] the address must start with https://"
	)
	started = true
	setup = s
	s.url = string.gsub(s.url, "/+$", "")
	local okKey, key = pcall(HttpService.GetSecret, HttpService, s.secret or "Gubernaut")
	if not okKey then
		warn(
			`[Gubernaut] No secret named "{s.secret or "Gubernaut"}" was found, so the panel gets nothing. The game goes on as usual. ({key})`
		)
		return
	end
	local okStore, store =
		pcall(DataStoreService.GetDataStore, DataStoreService, "Gubernaut", "orders")
	orders = if okStore then store else nil
	Saves.init(KEEP)
	Watch.errors(ScriptContext, function(e)
		queue:add("errors", e)
	end)

	local function joined(player: Player)
		task.spawn(onJoined, s, player)
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		onLeft(s, player)
	end)
	task.spawn(watchMoney, s)
	task.spawn(function()
		while not stopped do
			Watch.flush(queue)
			local good, wait = pcall(call, s, key)
			if not good then
				warn(`[Gubernaut] {wait}`)
				wait = 30
			end
			local till = os.clock() + (wait :: number)
			nudge = nudge and wait == EVERY -- after a failure, wait the whole time
			while os.clock() < till and not stopped do
				task.wait(1)
				if nudge and (wait :: number) <= EVERY then
					nudge = false
					break
				end
			end
		end
	end)
	game:BindToClose(function()
		stopped = true
		Watch.flush(queue)
		pcall(call, s, key) -- who left, and how the last orders went
	end)
end

return Kit
