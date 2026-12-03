--!strict
-- Global leaderboards: writes each player's stat to an OrderedDataStore and
-- shows the top players on floating boards in the park.
-- All DataStore calls are pcall-wrapped; boards show "offline" on failure.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

type BoardDef = {
	id: string,
	title: string,
	storeName: string,
	stat: string,
	position: Vector3,
}

type Board = {
	def: BoardDef,
	store: OrderedDataStore?,
	rows: { TextLabel },
	status: TextLabel,
	lastWritten: { [number]: number }, -- userId -> value last written
}

local LeaderboardService = {}

local boards: { Board } = {}
local nameCache: { [number]: string } = {}

local function readStat(data: PlayerData.Data?, stat: string): number?
	local value = data and (data :: any)[stat]
	return if typeof(value) == "number" then math.floor(value) else nil
end

local function nameFor(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local player = Players:GetPlayerByUserId(userId)
	local name = player and player.Name
	if not name then
		local ok, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		name = if ok and typeof(result) == "string" then result else "Player"
	end
	nameCache[userId] = name :: string
	return name :: string
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function buildBoard(parent: Instance, def: BoardDef): Board
	local settings = Config.LeaderboardSettings
	local part = Instance.new("Part")
	part.Name = def.id .. "Board"
	part.Anchored = true
	part.CanCollide = false
	part.Size = settings.Size
	part.Position = def.position
	part.Color = Color3.fromRGB(20, 20, 30)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent

	-- Players start south of the boards looking north (-Z), so they see the
	-- part's back (+Z) face.
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui

	local function row(order: number, heightScale: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.LayoutOrder = order
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, heightScale)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = ""
		label.Parent = gui
		return label
	end

	local rowCount = settings.Rows
	local title = row(0, 0.14, Color3.fromRGB(255, 210, 60))
	title.Text = def.title
	local status = row(1, 0.06, Color3.fromRGB(170, 170, 180))
	status.Text = "Loading..."
	local rows: { TextLabel } = {}
	for i = 1, rowCount do
		table.insert(rows, row(1 + i, 0.8 / rowCount, Color3.new(1, 1, 1)))
	end

	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(def.storeName)
	end)
	return {
		def = def,
		store = if ok then store else nil,
		rows = rows,
		status = status,
		lastWritten = {},
	}
end

local function refresh(board: Board)
	local store = board.store
	if not store then
		board.status.Text = "Leaderboard offline"
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, #board.rows):GetCurrentPage()
	end)
	if not ok then
		board.status.Text = "Leaderboard offline"
		return
	end
	board.status.Text = "Updates every minute"
	for i, label in board.rows do
		local entry = (page :: any)[i]
		if entry then
			local userId = tonumber(entry.key)
			local name = if userId then nameFor(userId) else "?"
			label.Text = string.format("%d. %s - %s", i, name, formatNumber(entry.value))
		else
			label.Text = ""
		end
	end
end

local function write(board: Board, userId: number, data: PlayerData.Data?)
	local store = board.store
	local value = readStat(data, board.def.stat)
	if not store or not value or value <= 0 then
		return
	end
	if board.lastWritten[userId] == value then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(tostring(userId), value)
	end)
	if ok then
		board.lastWritten[userId] = value
	else
		warn("[Leaderboard] write failed: " .. tostring(err))
	end
end

function LeaderboardService.start(park: Model)
	for _, def in Config.Leaderboards :: { BoardDef } do
		table.insert(boards, buildBoard(park, def))
	end

	task.spawn(function()
		while true do
			for _, board in boards do
				refresh(board)
			end
			task.wait(Config.LeaderboardSettings.RefreshInterval)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.LeaderboardSettings.WriteInterval)
			for _, player in Players:GetPlayers() do
				for _, board in boards do
					write(board, player.UserId, PlayerData.get(player))
				end
			end
		end
	end)

	PlayerData.leaving:connect(function(player, data)
		for _, board in boards do
			write(board, player.UserId, data)
			board.lastWritten[player.UserId] = nil
		end
	end)
end

return LeaderboardService
