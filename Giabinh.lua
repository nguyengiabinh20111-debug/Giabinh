local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local Terrain = workspace:FindFirstChildOfClass("Terrain")
local LocalPlayer = Players.LocalPlayer

for _, name in ipairs({"HiroseHubLoader", "ActiveHubNotification", "HiroseCrossChatGui", "HiroseEggSpamMenuGui"}) do
	local old = CoreGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
	if LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") then
		local oldP = LocalPlayer.PlayerGui:FindFirstChild(name)
		if oldP then pcall(function() oldP:Destroy() end) end
	end
end

local DISCORD_LINK = "https://discord.gg/uqhEpzXy9q"
local CHAT_SERVERS = {
	"https://hirose.nguyengiabinhp212.workers.dev",        -- [1] Server 1 (p212)
	"https://miyano.nguyengiabinhtest2011.workers.dev",    -- [2] Server 2 (test2011 / miyano)
	"https://hirosemiyano.nguyengiabinh20111.workers.dev", -- [3] Server 3 (20111)
	"https://kion.bn130189.workers.dev",                   -- [4] Server 4 (Kion)
	"https://hi.nguyengiabinhbot2011.workers.dev",         -- [5] Server 5 (Hi)
}
local HUB_BG_ASSET = "rbxassetid://137103584858797"
local CHAT_BG_ASSET = "rbxassetid://115802852640793"
local CHAT_SERVER_TAG = tostring(game.JobId ~= "" and string.sub(game.JobId, 1, 8) or "Global")
local ADMIN_ROBLOX_USERNAME = "djia9243"
local CUSTOM_ICON_ASSET = "rbxassetid://106041745164419"

-- Cau hinh API Egg Tracker (Worker + KV)
local EGG_TRACKER_API_URL = "https://menuspam.binhnguyengia988.workers.dev"
local EGG_TRACKER_API_KEY = "HrsEgg_8xP29LmQ7_5J9asetr8wEfroT2SrKkIwiGRhS2NYc0"
local EGG_TRACKER_AUTO_REFRESH = true
local EGG_TRACKER_REFRESH_INTERVAL = 15

-- Cấu hình ảnh pet & ưu tiên spam lên đầu (chỉnh ảnh tại đây)

-- =====================================================================
-- DANH SACH DAY DU PET / TRUNG THEO TUNG MUC (DIVINE / SECRET / ETERNAL)
-- Ban chi can dien ID anh rbxassetid://... vao tung con khi up len Roblox
-- =====================================================================
local PET_CATALOG = {
	DIVINE = {
		{ name = "Kitsune", icon = "" },
		{ name = "Nightflame", icon = "" },
		{ name = "Obsidian Rex", icon = "" },
		{ name = "ArchAngel", icon = "" },
		{ name = "Prismare", icon = "" },
		{ name = "Doyal Skwwhale", icon = "" },
	},
	SECRET = {
		{ name = "Cosmic Skeleton Boss", icon = "" },
		{ name = "Void Dragon", icon = "" },
		{ name = "Abyssal Leviathan", icon = "" },
	},
	ETERNAL = {
		{ name = "Chrono Sovereign", icon = "" },
		{ name = "Astral Seraph", icon = "" },
		{ name = "Celestial Titan", icon = "" },
	},
}

local function findCatalogEntryByName(rawName)
	local cleaned = string.lower(cleanEggText(tostring(rawName or "")))
	if cleaned == "" then return nil end
	for catKey, list in pairs(PET_CATALOG) do
		for _, entry in ipairs(list) do
			local eName = string.lower(entry.name)
			if cleaned == eName or cleaned:find(eName, 1, true) or eName:find(cleaned, 1, true) then
				return entry, catKey
			end
		end
	end
	return nil, nil
end

local PET_SPAM_ICONS = {
	-- ["Kitsune"] = "rbxassetid://72031699538080",
	-- ["Unicorn"] = "rbxassetid://...",
	-- ["Nightflame"] = "rbxassetid://...",
	-- ["Oni Tiger"] = "rbxassetid://...",
	-- ["Cosmic Skeleton Boss"] = "rbxassetid://...",
}

local function formatSpamTimeHHMM(egg)
	local rawTime = cleanEggText(tostring(egg.appeared_at or egg.spam_time or egg.spamTime or egg.received_at or ""))
	if rawTime ~= "" then
		local hhmm = rawTime:match("(%d%d:%d%d)")
		if hhmm then
			return "Spam lúc: " .. hhmm
		end
		return "Spam lúc: " .. rawTime
	end
	return "Spam lúc: --:--"
end

local function isPetSpamPriority(egg)
	if type(egg) ~= "table" then return false end
	if egg.isSpam == true or egg.is_spam == true or egg.spam == true then
		return true
	end
	local prio = tonumber(egg.priority or egg.spam_priority or 0)
	if prio and prio > 0 then
		return true
	end
	local blob = string.lower(table.concat({
		tostring(egg.egg_name or ""),
		tostring(egg.name or ""),
		tostring(egg.status or ""),
		tostring(egg.raw_text or "")
	}, " "))
	if blob:find("spam", 1, true) or blob:find("sắp xuất hiện", 1, true) or blob:find("sap xuat hien", 1, true) then
		return true
	end
	return false
end

local function parseSpamMinutes(egg)
	local rawTime = cleanEggText(tostring(egg.appeared_at or egg.spam_time or egg.spamTime or ""))
	local h, m = rawTime:match("(%d%d):(%d%d)")
	if h and m then
		return (tonumber(h) or 99) * 60 + (tonumber(m) or 99)
	end
	return 999999
end

local function resolvePetIconAsset(egg, cleanName)
	local directIcon = tostring(egg.icon or egg.image or egg.thumbnail or "")
	if directIcon ~= "" and (directIcon:find("rbxassetid://", 1, true) or directIcon:find("rbxasset://", 1, true) or directIcon:find("http", 1, true)) then
		return directIcon
	end
	local catEntry = findCatalogEntryByName(cleanName)
	if catEntry and catEntry.icon and catEntry.icon ~= "" then
		return catEntry.icon
	end
	if PET_SPAM_ICONS[cleanName] and PET_SPAM_ICONS[cleanName] ~= "" then
		return PET_SPAM_ICONS[cleanName]
	end
	local lowerName = string.lower(cleanName or "")
	for k, v in pairs(PET_SPAM_ICONS) do
		if v ~= "" and lowerName:find(string.lower(k), 1, true) then
			return v
		end
	end
	return ""
end

local SCRIPTS = {
	Chilli = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/tienkhanh1/spicy/main/Chilli.lua"))()',
	Venyx = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/tienkhanh1/Venyx/main/VenyxHub"))()',
	Divine = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/tienkhanh1/Aquavine/main/DivineHub"))()'
}

local SelectedHub = "Chilli"
local reqFunc = (syn and syn.request) or (http and http.request) or request or http_request or http__request

local function safeDecode(raw)
	if type(raw) ~= "string" or raw == "" then return nil end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	return ok and decoded or nil
end

local function safeEncode(tbl)
	local ok, encoded = pcall(function() return HttpService:JSONEncode(tbl) end)
	return ok and encoded or nil
end

local function formatEggTimeTag(str)
	if type(str) ~= "string" or str == "" then return "" end
	local out = str
	out = out:gsub("<t:(%d+):[a-zA-Z]>", function(ts)
		local num = tonumber(ts)
		if num and num > 0 then
			if num > 1e11 then num = math.floor(num / 1000) end
			local ok, dt = pcall(function() return os.date("%H:%M:%S", num) end)
			if ok and type(dt) == "string" and dt ~= "" then
				return dt
			end
		end
		return ""
	end)
	out = out:gsub("t:[%w_%-]+:%d+%>?", "")
	out = out:gsub("^%d+%>", "")
	out = out:gsub("%s+%d+%>", " ")
	out = out:gsub("[<>]", " ")
	return out
end

local function cleanEggText(str)
	if type(str) ~= "string" or str == "" then return "" end
	local out = formatEggTimeTag(str)
	out = out:gsub("\\n", "\n")
	out = out:gsub("\\r", "")
	out = out:gsub("%*%*", "")
	out = out:gsub("`", "")
	out = out:gsub("&gt;", ">")
	out = out:gsub("&lt;", "<")
	out = out:gsub("&amp;", "&")
	out = out:gsub("%s*•%s*", " · ")
	out = out:gsub("[ \t]+", " ")
	out = out:gsub("\n[ \t]+", "\n")
	out = out:gsub("[ \t]+\n", "\n")
	out = out:gsub("\n\n+", "\n")
	return out:match("^%s*(.-)%s*$") or ""
end

local function extractCleanEggName(egg)
	local rawName = cleanEggText(tostring(egg.egg_name or egg.name or ""))
	if rawName ~= "" then
		local afterColon = rawName:match("Egg%s*:%s*(.+)$") or rawName:match("Trứng%s*:%s*(.+)$")
		if afterColon and cleanEggText(afterColon) ~= "" then
			rawName = cleanEggText(afterColon)
		end
		if not rawName:match("^%d+$") then
			return rawName
		end
	end

	local rawBlob = cleanEggText(tostring(egg.raw_text or ""))
	if rawBlob ~= "" then
		local foundEgg = rawBlob:match("(Trứng%s+[^\n·|]+)")
		if foundEgg and cleanEggText(foundEgg) ~= "" then
			return cleanEggText(foundEgg)
		end
		for line in rawBlob:gmatch("[^\n]+") do
			local cleanedLine = cleanEggText(line)
			if cleanedLine ~= "" and not cleanedLine:match("^http") and not cleanedLine:match("^%d+:%d+") then
				return cleanedLine
			end
		end
	end

	return "Trứng chưa rõ tên"
end

local function extractCleanSummaryLines(egg)
	local loc = cleanEggText(tostring(egg.location or ""))
	local money = cleanEggText(tostring(egg.money_per_second or egg.income or ""))
	local speed = cleanEggText(tostring(egg.recommended_speed or ""))
	local timeVal = cleanEggText(tostring(egg.appeared_at or egg.received_at or ""))

	if timeVal ~= "" and timeVal:match("^%d%d%d%d%-%d%d%-%d%dT(%d%d:%d%d:%d%d)") then
		timeVal = timeVal:match("^%d%d%d%d%-%d%d%-%d%dT(%d%d:%d%d:%d%d)")
	end

	local line1Parts = {}
	if loc ~= "" then table.insert(line1Parts, "📍 " .. loc) end
	if money ~= "" and string.lower(money) ~= "null" then table.insert(line1Parts, "💰 " .. money) end
	local line1 = #line1Parts > 0 and table.concat(line1Parts, " · ") or ""

	local line2Parts = {}
	if speed ~= "" then table.insert(line2Parts, "⚡ " .. speed) end
	if timeVal ~= "" then table.insert(line2Parts, "🕒 " .. timeVal) end
	local line2 = #line2Parts > 0 and table.concat(line2Parts, " · ") or ""

	local detailLines = {}
	local rawBlob = cleanEggText(tostring(egg.raw_text or ""))
	if rawBlob ~= "" then
		for line in rawBlob:gmatch("[^\n]+") do
			local cLine = cleanEggText(line)
			if cLine ~= "" and not cLine:match("^http") then
				table.insert(detailLines, cLine)
			end
		end
	end

	return line1, line2, detailLines
end

local ServerFailover = {
	activeIndex = 1,
	cooldownUntil = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 },
	cooldownSeconds = 20,
	lastUtcDay = os.date("!%Y-%m-%d"),
}

local function syncDailyReset()
	local todayUtc = os.date("!%Y-%m-%d")
	if todayUtc ~= ServerFailover.lastUtcDay then
		ServerFailover.lastUtcDay = todayUtc
		ServerFailover.cooldownUntil = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
		ServerFailover.activeIndex = 1
	end
end

local function getCandidateOrder()
	syncDailyReset()
	local nowClock = os.clock()
	local total = #CHAT_SERVERS
	if total == 0 then return {} end

	local startIdx = math.clamp(tonumber(ServerFailover.activeIndex) or 1, 1, total)
	local order = {}
	local deferred = {}

	for offset = 0, total - 1 do
		local idx = ((startIdx - 1 + offset) % total) + 1
		local baseUrl = CHAT_SERVERS[idx]
		if type(baseUrl) == "string" and baseUrl ~= "" then
			local entry = {
				index = idx,
				url = string.gsub(baseUrl, "/+$", ""),
			}
			if nowClock >= (ServerFailover.cooldownUntil[idx] or 0) then
				table.insert(order, entry)
			else
				table.insert(deferred, entry)
			end
		end
	end

	for _, entry in ipairs(deferred) do
		table.insert(order, entry)
	end

	if #order > 0 then
		ServerFailover.activeIndex = order[1].index
	end
	return order
end

local function markServerExhaustedOrError(srvIndex)
	local total = #CHAT_SERVERS
	if total == 0 then return end
	ServerFailover.cooldownUntil[srvIndex] = os.clock() + ServerFailover.cooldownSeconds
	for step = 1, total do
		local nextIdx = ((srvIndex - 1 + step) % total) + 1
		if os.clock() >= (ServerFailover.cooldownUntil[nextIdx] or 0) then
			ServerFailover.activeIndex = nextIdx
			return
		end
	end
	ServerFailover.activeIndex = (srvIndex % total) + 1
end

local function chatHttpRequest(method, path, bodyStr)
	if not reqFunc then
		return false, nil, 0
	end

	local candidates = getCandidateOrder()
	local lastRes, lastCode = nil, 0

	for _, srv in ipairs(candidates) do
		local opts = {
			Url = srv.url .. path,
			Method = method,
		}
		if bodyStr then
			opts.Headers = { ["Content-Type"] = "application/json" }
			opts.Body = bodyStr
		end

		local ok, res = pcall(function()
			return reqFunc(opts)
		end)

		local code = (res and tonumber(res.StatusCode or res.Status or 0)) or 0
		local isHttpOk = ok and type(res) == "table" and (res.Success or (code >= 200 and code < 300))
		local decoded = (isHttpOk and res.Body) and safeDecode(res.Body) or nil

		local exhaustedOrBroken = (not isHttpOk)
			or (code == 429)
			or (code >= 500)
			or (type(decoded) ~= "table")
			or (decoded.ok == false)

		if not exhaustedOrBroken then
			ServerFailover.activeIndex = srv.index
			ServerFailover.cooldownUntil[srv.index] = 0
			return true, res, code
		end

		lastRes = res
		lastCode = code
		markServerExhaustedOrError(srv.index)
	end

	return false, lastRes, lastCode
end

local function ApplyFixLag()
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		if Terrain then
			Terrain.WaterWaveSize = 0
			Terrain.WaterWaveTransparency = 1
			Terrain.WaterReflectance = 0
		end
		local descendants = workspace:GetDescendants()
		for index, v in ipairs(descendants) do
			if v:IsA("BasePart") then
				v.Material = Enum.Material.SmoothPlastic
				v.Reflectance = 0
			elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") then
				v.Enabled = false
			end
			if index % 150 == 0 then task.wait() end
		end
	end)
end

local function MakeDraggable(guiObj)
	local dragging, dragInput, dragStart, startPos
	guiObj.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, guiObj.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	guiObj.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			guiObj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

local function attachGui(gui)
	local ok = pcall(function() gui.Parent = CoreGui end)
	if not ok or not gui.Parent then
		local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then gui.Parent = pg end
	end
end

-- Menu doc ben trai: nut spam dat ngay tren Finder, dong/mo danh sach trung Discord
local EggSpamMenuGui = Instance.new("ScreenGui")
EggSpamMenuGui.Name = "HiroseEggSpamMenuGui"
EggSpamMenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
EggSpamMenuGui.DisplayOrder = 105
EggSpamMenuGui.ResetOnSpawn = false
attachGui(EggSpamMenuGui)

local EggSpamButton = Instance.new("TextButton")
EggSpamButton.Name = "EggSpamToggleBtn"
EggSpamButton.Parent = EggSpamMenuGui
EggSpamButton.Position = UDim2.new(0, 62, 0.412, 0)
EggSpamButton.Size = UDim2.new(0, 128, 0, 32)
EggSpamButton.BackgroundColor3 = Color3.fromRGB(224, 132, 24)
EggSpamButton.BackgroundTransparency = 0.08
EggSpamButton.BorderSizePixel = 0
EggSpamButton.Text = ""
EggSpamButton.AutoButtonColor = false
EggSpamButton.ZIndex = 106
Instance.new("UICorner", EggSpamButton).CornerRadius = UDim.new(0, 9)

local EggSpamBtnGrad = Instance.new("UIGradient", EggSpamButton)
EggSpamBtnGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 178, 52)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 102, 14)),
})
EggSpamBtnGrad.Rotation = 90

local EggSpamBtnStroke = Instance.new("UIStroke", EggSpamButton)
EggSpamBtnStroke.Color = Color3.fromRGB(36, 22, 8)
EggSpamBtnStroke.Thickness = 2

local EggSpamIconCircle = Instance.new("Frame")
EggSpamIconCircle.Parent = EggSpamButton
EggSpamIconCircle.Position = UDim2.new(0, 6, 0.5, -10)
EggSpamIconCircle.Size = UDim2.new(0, 20, 0, 20)
EggSpamIconCircle.BackgroundColor3 = Color3.fromRGB(255, 225, 165)
EggSpamIconCircle.BorderSizePixel = 0
EggSpamIconCircle.ZIndex = 107
Instance.new("UICorner", EggSpamIconCircle).CornerRadius = UDim.new(1, 0)

local EggSpamIconStroke = Instance.new("UIStroke", EggSpamIconCircle)
EggSpamIconStroke.Color = Color3.fromRGB(48, 28, 10)
EggSpamIconStroke.Thickness = 1.5

local EggSpamIconLbl = Instance.new("TextLabel")
EggSpamIconLbl.Parent = EggSpamIconCircle
EggSpamIconLbl.Size = UDim2.new(1, 0, 1, 0)
EggSpamIconLbl.BackgroundTransparency = 1
EggSpamIconLbl.Font = Enum.Font.GothamBold
EggSpamIconLbl.Text = "🥚"
EggSpamIconLbl.TextSize = 12
EggSpamIconLbl.ZIndex = 108

local EggSpamTitleLbl = Instance.new("TextLabel")
EggSpamTitleLbl.Parent = EggSpamButton
EggSpamTitleLbl.Position = UDim2.new(0, 31, 0, 0)
EggSpamTitleLbl.Size = UDim2.new(1, -35, 1, 0)
EggSpamTitleLbl.BackgroundTransparency = 1
EggSpamTitleLbl.Font = Enum.Font.GothamBlack
EggSpamTitleLbl.Text = "spam"
EggSpamTitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
EggSpamTitleLbl.TextStrokeColor3 = Color3.fromRGB(20, 14, 8)
EggSpamTitleLbl.TextStrokeTransparency = 0
EggSpamTitleLbl.TextSize = 14
EggSpamTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
EggSpamTitleLbl.ZIndex = 107

local EggSpamPanel = Instance.new("Frame")
EggSpamPanel.Name = "EggSpamListPanel"
EggSpamPanel.Parent = EggSpamMenuGui
EggSpamPanel.Position = UDim2.new(0, 196, 0.14, 0)
EggSpamPanel.Size = UDim2.new(0, 340, 0, 330)
EggSpamPanel.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
EggSpamPanel.BackgroundTransparency = 0.06
EggSpamPanel.BorderSizePixel = 0
EggSpamPanel.ClipsDescendants = true
EggSpamPanel.Visible = false
EggSpamPanel.ZIndex = 110
Instance.new("UICorner", EggSpamPanel).CornerRadius = UDim.new(0, 12)

local EggSpamPanelStroke = Instance.new("UIStroke", EggSpamPanel)
EggSpamPanelStroke.Color = Color3.fromRGB(245, 158, 42)
EggSpamPanelStroke.Thickness = 1.6
MakeDraggable(EggSpamPanel)

local EggPanelHeader = Instance.new("Frame")
EggPanelHeader.Parent = EggSpamPanel
EggPanelHeader.Size = UDim2.new(1, 0, 0, 32)
EggPanelHeader.BackgroundColor3 = Color3.fromRGB(26, 23, 38)
EggPanelHeader.BackgroundTransparency = 0.08
EggPanelHeader.BorderSizePixel = 0
EggPanelHeader.ZIndex = 111

local EggPanelTitle = Instance.new("TextLabel")
EggPanelTitle.Parent = EggPanelHeader
EggPanelTitle.Position = UDim2.new(0, 8, 0, 0)
EggPanelTitle.Size = UDim2.new(1, -70, 1, 0)
EggPanelTitle.BackgroundTransparency = 1
EggPanelTitle.Font = Enum.Font.GothamBold
EggPanelTitle.Text = "🥚 Danh sách trứng · #spam"
EggPanelTitle.TextColor3 = Color3.fromRGB(255, 214, 122)
EggPanelTitle.TextSize = 11.5
EggPanelTitle.TextXAlignment = Enum.TextXAlignment.Left
EggPanelTitle.ZIndex = 112

local EggRefreshBtn = Instance.new("TextButton")
EggRefreshBtn.Parent = EggPanelHeader
EggRefreshBtn.Position = UDim2.new(1, -58, 0.5, -10)
EggRefreshBtn.Size = UDim2.new(0, 30, 0, 20)
EggRefreshBtn.BackgroundColor3 = Color3.fromRGB(48, 125, 215)
EggRefreshBtn.Font = Enum.Font.GothamBold
EggRefreshBtn.Text = "↻"
EggRefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EggRefreshBtn.TextSize = 12
EggRefreshBtn.ZIndex = 112
Instance.new("UICorner", EggRefreshBtn).CornerRadius = UDim.new(0, 6)

local EggCloseBtn = Instance.new("TextButton")
EggCloseBtn.Parent = EggPanelHeader
EggCloseBtn.Position = UDim2.new(1, -24, 0.5, -10)
EggCloseBtn.Size = UDim2.new(0, 19, 0, 20)
EggCloseBtn.BackgroundColor3 = Color3.fromRGB(190, 52, 70)
EggCloseBtn.Font = Enum.Font.GothamBold
EggCloseBtn.Text = "X"
EggCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EggCloseBtn.TextSize = 10
EggCloseBtn.ZIndex = 112
Instance.new("UICorner", EggCloseBtn).CornerRadius = UDim.new(0, 6)

local EggFilterBar = Instance.new("Frame")
EggFilterBar.Parent = EggSpamPanel
EggFilterBar.Position = UDim2.new(0, 6, 0, 36)
EggFilterBar.Size = UDim2.new(1, -12, 0, 22)
EggFilterBar.BackgroundTransparency = 1
EggFilterBar.ZIndex = 111

local selectedEggFilter = "ALL"
local eggFilterButtons = {}
local filters = {
	{ key = "ALL", label = "Tất cả", pos = UDim2.new(0, 0, 0, 0), size = UDim2.new(0.235, 0, 1, 0) },
	{ key = "DIVINE", label = "Divine", pos = UDim2.new(0.255, 0, 0, 0), size = UDim2.new(0.235, 0, 1, 0) },
	{ key = "SECRET", label = "Secret", pos = UDim2.new(0.51, 0, 0, 0), size = UDim2.new(0.235, 0, 1, 0) },
	{ key = "ETERNAL", label = "Eternal", pos = UDim2.new(0.765, 0, 0, 0), size = UDim2.new(0.235, 0, 1, 0) },
}

-- Chống trùng lớp 3 ở phía UI (lưu khóa trứng đã từng xử lý)
local seenEggKeys = {}
local cachedEggs = {}
local expandedCards = {}
local renderEggList

local function buildClientDedupKey(egg)
	if type(egg) ~= "table" then return "" end
	local msgId = cleanEggText(tostring(egg.source_message_id or egg.id or ""))
	local cat = string.upper(cleanEggText(tostring(egg.category or "")))
	local name = string.lower(extractCleanEggName(egg))
	local loc = string.lower(cleanEggText(tostring(egg.location or "")))
	if msgId ~= "" then
		return msgId .. "|" .. cat .. "|" .. name
	end
	return cat .. "|" .. name .. "|" .. loc
end

local function mergeUniqueEggs(incomingList)
	local nextList = {}
	local matchedCatalogNames = {}

	-- 1. Nap du lieu tu API / #spam (danh dau uu tien spam / dang hoat dong)
	if type(incomingList) == "table" then
		local batchSeen = {}
		for _, rawEgg in ipairs(incomingList) do
			if type(rawEgg) == "table" then
				local key = buildClientDedupKey(rawEgg)
				if key ~= "" and not batchSeen[key] then
					batchSeen[key] = true
					seenEggKeys[key] = true
					local copyEgg = {}
					for k, v in pairs(rawEgg) do copyEgg[k] = v end
					copyEgg.isSpam = true
					copyEgg.priority = tonumber(copyEgg.priority) or 100
					table.insert(nextList, copyEgg)

					local eName = string.lower(extractCleanEggName(copyEgg))
					local eCat = string.upper(cleanEggText(tostring(copyEgg.category or "")))
					local catEntry = findCatalogEntryByName(eName)
					if catEntry then
						matchedCatalogNames[eCat .. "|" .. string.lower(catEntry.name)] = true
					end
				end
			end
		end
	end

	-- 2. Bo sung day du cac con co trong PET_CATALOG theo DIVINE / SECRET / ETERNAL
	for catKey, entries in pairs(PET_CATALOG) do
		for idx, entry in ipairs(entries) do
			local markKey = string.upper(catKey) .. "|" .. string.lower(entry.name)
			if not matchedCatalogNames[markKey] then
				table.insert(nextList, {
					id = 100000 + idx,
					category = string.upper(catKey),
					egg_name = entry.name,
					icon = entry.icon or "",
					appeared_at = "--:--",
					location = "Chưa có đợt spam",
					money_per_second = "",
					isSpam = false,
					priority = 0,
					raw_text = string.upper(catKey) .. " · " .. entry.name,
				})
			end
		end
	end

	cachedEggs = nextList
end

local function updateEggFilterVisuals()
	for key, btn in pairs(eggFilterButtons) do
		local active = (key == selectedEggFilter)
		btn.BackgroundColor3 = active and Color3.fromRGB(235, 132, 26) or Color3.fromRGB(34, 38, 52)
		btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(205, 215, 235)
	end
end

for _, f in ipairs(filters) do
	local b = Instance.new("TextButton")
	b.Parent = EggFilterBar
	b.Position = f.pos
	b.Size = f.size
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.Text = f.label
	b.TextSize = 9
	b.ZIndex = 112
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	eggFilterButtons[f.key] = b
	b.MouseButton1Click:Connect(function()
		selectedEggFilter = f.key
		updateEggFilterVisuals()
		if renderEggList then mergeUniqueEggs({})
renderEggList() end
	end)
end
updateEggFilterVisuals()

local EggStatusLbl = Instance.new("TextLabel")
EggStatusLbl.Parent = EggSpamPanel
EggStatusLbl.Position = UDim2.new(0, 8, 0, 60)
EggStatusLbl.Size = UDim2.new(1, -16, 0, 15)
EggStatusLbl.BackgroundTransparency = 1
EggStatusLbl.Font = Enum.Font.GothamMedium
EggStatusLbl.Text = "Chưa có dữ liệu trứng từ Discord"
EggStatusLbl.TextColor3 = Color3.fromRGB(165, 185, 215)
EggStatusLbl.TextSize = 9
EggStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
EggStatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
EggStatusLbl.ZIndex = 112

local EggScroll = Instance.new("ScrollingFrame")
EggScroll.Parent = EggSpamPanel
EggScroll.Position = UDim2.new(0, 6, 0, 78)
EggScroll.Size = UDim2.new(1, -12, 1, -84)
EggScroll.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
EggScroll.BackgroundTransparency = 0.25
EggScroll.BorderSizePixel = 0
EggScroll.ScrollBarThickness = 3
EggScroll.CanvasSize = UDim2.new(0, 0, 2, 0)
EggScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
EggScroll.Active = true
EggScroll.ScrollingEnabled = true
EggScroll.ZIndex = 112

local EggLayout = Instance.new("UIListLayout")
EggLayout.Parent = EggScroll
EggLayout.SortOrder = Enum.SortOrder.LayoutOrder
EggLayout.Padding = UDim.new(0, 6)

local function categoryBadgeColor(cat)
	local u = string.upper(cleanEggText(tostring(cat or "")))
	if u == "ETERNAL" then return Color3.fromRGB(185, 70, 255) end
	if u == "DIVINE" then return Color3.fromRGB(255, 185, 35) end
	if u == "SECRET" then return Color3.fromRGB(45, 200, 165) end
	return Color3.fromRGB(95, 130, 220)
end

renderEggList = function()
	for _, child in ipairs(EggScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	local filtered = {}
	for _, item in ipairs(cachedEggs) do
		local cat = string.upper(cleanEggText(tostring(item.category or "")))
		if selectedEggFilter == "ALL" or cat == selectedEggFilter then
			table.insert(filtered, item)
		end
	end

	table.sort(filtered, function(a, b)
		local spamA = isPetSpamPriority(a)
		local spamB = isPetSpamPriority(b)
		if spamA ~= spamB then
			return spamA
		end
		local minA = parseSpamMinutes(a)
		local minB = parseSpamMinutes(b)
		if minA ~= minB then
			return minA < minB
		end
		local idA = tonumber(a.id) or 0
		local idB = tonumber(b.id) or 0
		return idA > idB
	end)

	if #filtered == 0 then
		local emptyCard = Instance.new("Frame")
		emptyCard.Parent = EggScroll
		emptyCard.Size = UDim2.new(1, 0, 0, 48)
		emptyCard.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
		emptyCard.BackgroundTransparency = 0.15
		emptyCard.BorderSizePixel = 0
		emptyCard.ZIndex = 113
		Instance.new("UICorner", emptyCard).CornerRadius = UDim.new(0, 8)

		local emptyTxt = Instance.new("TextLabel")
		emptyTxt.Parent = emptyCard
		emptyTxt.Size = UDim2.new(1, -12, 1, 0)
		emptyTxt.Position = UDim2.new(0, 6, 0, 0)
		emptyTxt.BackgroundTransparency = 1
		emptyTxt.Font = Enum.Font.GothamMedium
		emptyTxt.Text = "Chưa có trứng nào trong mục " .. selectedEggFilter .. "."
		emptyTxt.TextColor3 = Color3.fromRGB(190, 200, 220)
		emptyTxt.TextSize = 9.5
		emptyTxt.TextWrapped = true
		emptyTxt.ZIndex = 114
		return
	end

	for idx, egg in ipairs(filtered) do
		local cardKey = buildClientDedupKey(egg)
		if cardKey == "" then cardKey = "row_" .. tostring(idx) end
		local isExpanded = expandedCards[cardKey] == true

		local cleanCat = string.upper(cleanEggText(tostring(egg.category or "EGG")))
		local cleanName = extractCleanEggName(egg)
		local isSpam = isPetSpamPriority(egg)
		local spamTimeStr = formatSpamTimeHHMM(egg)
		local petIconAsset = resolvePetIconAsset(egg, cleanName)
		local line1, _, detailLines = extractCleanSummaryLines(egg)

		local hasExtraLines = (#detailLines > 1)
		local baseHeight = 68
		if line1 ~= "" then baseHeight += 13 end
		if isExpanded and #detailLines > 0 then
			baseHeight += (#detailLines * 13) + 10
		end

		local card = Instance.new("Frame")
		card.Parent = EggScroll
		card.LayoutOrder = idx
		card.Size = UDim2.new(1, 0, 0, baseHeight)
		card.BackgroundColor3 = isSpam and Color3.fromRGB(48, 38, 22) or Color3.fromRGB(23, 27, 40)
		card.BackgroundTransparency = 0.1
		card.BorderSizePixel = 0
		card.ZIndex = 113
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

		local cardStroke = Instance.new("UIStroke", card)
		cardStroke.Color = isSpam and Color3.fromRGB(250, 204, 21) or categoryBadgeColor(cleanCat)
		cardStroke.Transparency = isSpam and 0.25 or 0.65
		cardStroke.Thickness = isSpam and 1.3 or 1

		local petThumbBox = Instance.new("Frame")
		petThumbBox.Parent = card
		petThumbBox.Position = UDim2.new(0, 6, 0, 6)
		petThumbBox.Size = UDim2.new(0, 36, 0, 36)
		petThumbBox.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
		petThumbBox.BorderSizePixel = 0
		petThumbBox.ZIndex = 114
		Instance.new("UICorner", petThumbBox).CornerRadius = UDim.new(0, 7)
		local thumbStroke = Instance.new("UIStroke", petThumbBox)
		thumbStroke.Color = categoryBadgeColor(cleanCat)
		thumbStroke.Transparency = 0.45
		thumbStroke.Thickness = 1

		local petThumbImg = Instance.new("ImageLabel")
		petThumbImg.Parent = petThumbBox
		petThumbImg.Size = UDim2.new(1, -4, 1, -4)
		petThumbImg.Position = UDim2.new(0, 2, 0, 2)
		petThumbImg.BackgroundTransparency = 1
		petThumbImg.ScaleType = Enum.ScaleType.Fit
		petThumbImg.Image = petIconAsset
		petThumbImg.ZIndex = 115

		if petIconAsset == "" then
			local fallbackChar = Instance.new("TextLabel")
			fallbackChar.Parent = petThumbBox
			fallbackChar.Size = UDim2.new(1, 0, 1, 0)
			fallbackChar.BackgroundTransparency = 1
			fallbackChar.Font = Enum.Font.GothamBold
			fallbackChar.Text = string.sub(cleanName, 1, 1)
			fallbackChar.TextColor3 = categoryBadgeColor(cleanCat)
			fallbackChar.TextSize = 13
			fallbackChar.ZIndex = 115
		end

		local badge = Instance.new("TextLabel")
		badge.Parent = card
		badge.Position = UDim2.new(0, 47, 0, 6)
		badge.Size = UDim2.new(0, 48, 0, 14)
		badge.BackgroundColor3 = categoryBadgeColor(cleanCat)
		badge.Font = Enum.Font.GothamBold
		badge.Text = isSpam and ("🔥 " .. cleanCat) or cleanCat
		badge.TextColor3 = Color3.fromRGB(18, 18, 24)
		badge.TextSize = 8
		badge.ZIndex = 114
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 4)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Parent = card
		nameLbl.Position = UDim2.new(0, 99, 0, 5)
		nameLbl.Size = UDim2.new(1, -144, 0, 16)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.Text = (isSpam and "[SPAM] " or "") .. cleanName
		nameLbl.TextColor3 = isSpam and Color3.fromRGB(255, 226, 120) or Color3.fromRGB(255, 234, 170)
		nameLbl.TextSize = 9.5
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.ZIndex = 114

		local copyEggBtn = Instance.new("TextButton")
		copyEggBtn.Parent = card
		copyEggBtn.Position = UDim2.new(1, -42, 0, 5)
		copyEggBtn.Size = UDim2.new(0, 36, 0, 16)
		copyEggBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 74)
		copyEggBtn.Font = Enum.Font.GothamBold
		copyEggBtn.Text = "Chép"
		copyEggBtn.TextColor3 = Color3.fromRGB(235, 242, 255)
		copyEggBtn.TextSize = 8.5
		copyEggBtn.ZIndex = 115
		Instance.new("UICorner", copyEggBtn).CornerRadius = UDim.new(0, 4)

		local meta2 = Instance.new("TextLabel")
		meta2.Parent = card
		meta2.Position = UDim2.new(0, 47, 0, 22)
		meta2.Size = UDim2.new(1, -54, 0, 14)
		meta2.BackgroundTransparency = 1
		meta2.Font = Enum.Font.GothamBold
		meta2.Text = spamTimeStr
		meta2.TextColor3 = isSpam and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(150, 220, 190)
		meta2.TextSize = 9
		meta2.TextXAlignment = Enum.TextXAlignment.Left
		meta2.TextTruncate = Enum.TextTruncate.AtEnd
		meta2.ZIndex = 114

		local nextY = 38
		if line1 ~= "" then
			local meta1 = Instance.new("TextLabel")
			meta1.Parent = card
			meta1.Position = UDim2.new(0, 47, 0, nextY)
			meta1.Size = UDim2.new(1, -54, 0, 13)
			meta1.BackgroundTransparency = 1
			meta1.Font = Enum.Font.GothamMedium
			meta1.Text = line1
			meta1.TextColor3 = Color3.fromRGB(220, 230, 248)
			meta1.TextSize = 8.5
			meta1.TextXAlignment = Enum.TextXAlignment.Left
			meta1.TextTruncate = Enum.TextTruncate.AtEnd
			meta1.ZIndex = 114
			nextY += 13
		end

		local detailText = table.concat(detailLines, "\n")
		if detailText == "" then
			detailText = cleanCat .. " · " .. cleanName .. (line1 ~= "" and ("\n" .. line1) or "") .. (line2 ~= "" and ("\n" .. line2) or "")
		end

		if isExpanded then
			local detailBox = Instance.new("TextLabel")
			detailBox.Parent = card
			detailBox.Position = UDim2.new(0, 7, 0, nextY + 2)
			detailBox.Size = UDim2.new(1, -14, 0, (#detailLines * 13) + 6)
			detailBox.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
			detailBox.BackgroundTransparency = 0.25
			detailBox.Font = Enum.Font.Gotham
			detailBox.Text = detailText
			detailBox.TextColor3 = Color3.fromRGB(205, 215, 235)
			detailBox.TextSize = 8.5
			detailBox.TextWrapped = true
			detailBox.TextXAlignment = Enum.TextXAlignment.Left
			detailBox.TextYAlignment = Enum.TextYAlignment.Top
			detailBox.ZIndex = 114
			Instance.new("UICorner", detailBox).CornerRadius = UDim.new(0, 5)
		end

		local toggleDetailBtn = Instance.new("TextButton")
		toggleDetailBtn.Parent = card
		toggleDetailBtn.Position = UDim2.new(0, 7, 1, -18)
		toggleDetailBtn.Size = UDim2.new(1, -14, 0, 14)
		toggleDetailBtn.BackgroundTransparency = 1
		toggleDetailBtn.Font = Enum.Font.GothamBold
		toggleDetailBtn.Text = isExpanded and "▲ Thu gọn chi tiết" or (hasExtraLines and ("▼ Xem chi tiết (" .. tostring(#detailLines) .. " dòng)") or "▼ Xem chi tiết")
		toggleDetailBtn.TextColor3 = Color3.fromRGB(255, 200, 115)
		toggleDetailBtn.TextSize = 8.5
		toggleDetailBtn.TextXAlignment = Enum.TextXAlignment.Left
		toggleDetailBtn.ZIndex = 115

		toggleDetailBtn.MouseButton1Click:Connect(function()
			expandedCards[cardKey] = not expandedCards[cardKey]
			renderEggList()
		end)

		copyEggBtn.MouseButton1Click:Connect(function()
			if setclipboard then
				pcall(setclipboard, detailText)
			end
			copyEggBtn.Text = "✓"
			task.wait(1)
			if copyEggBtn and copyEggBtn.Parent then
				copyEggBtn.Text = "Chép"
			end
		end)
	end

	task.defer(function()
		if EggLayout and EggScroll then
			local totalH = EggLayout.AbsoluteContentSize.Y + 12
			if totalH > 200 then
				EggScroll.CanvasSize = UDim2.new(0, 0, 0, totalH)
			end
		end
	end)
end

local isFetchingEggs = false
local function fetchEggSpamList()
	if isFetchingEggs then return end
	if not reqFunc or EGG_TRACKER_API_URL == "" then
		EggStatusLbl.Text = "Chờ cấu hình API hoặc dữ liệu từ #spam"
		renderEggList()
		return
	end

	isFetchingEggs = true
	EggStatusLbl.Text = "Đang tải danh sách trứng..."
	task.spawn(function()
		local baseUrl = string.gsub(EGG_TRACKER_API_URL, "/+$", "")
		local endpoint = baseUrl .. "/api/history?limit=30"
		if selectedEggFilter ~= "ALL" then
			endpoint = baseUrl .. "/api/history?category=" .. selectedEggFilter .. "&limit=30"
		end
		if EGG_TRACKER_API_KEY ~= "" then
			endpoint = endpoint .. "&key=" .. EGG_TRACKER_API_KEY
		end

		local headers = {}
		if EGG_TRACKER_API_KEY ~= "" then
			headers["Authorization"] = "Bearer " .. EGG_TRACKER_API_KEY
		end

		local ok, res = pcall(function()
			return reqFunc({
				Url = endpoint,
				Method = "GET",
				Headers = headers,
			})
		end)

		isFetchingEggs = false
		if ok and type(res) == "table" and res.Body then
			local decoded = safeDecode(res.Body)
			if type(decoded) == "table" and decoded.ok and type(decoded.eggs) == "table" then
				mergeUniqueEggs(decoded.eggs)
				EggStatusLbl.Text = "Cập nhật lúc " .. os.date("%H:%M:%S") .. " · " .. tostring(#cachedEggs) .. " trứng" .. (#cachedEggs > 0 and " · Kéo xuống xem" or "")
				renderEggList()
				return
			end
		end
		EggStatusLbl.Text = "Không lấy được dữ liệu API · Hiển thị danh sách hiện có"
		renderEggList()
	end)
end

EggSpamButton.MouseButton1Click:Connect(function()
	local nextState = not EggSpamPanel.Visible
	EggSpamPanel.Visible = nextState
	if nextState then
		fetchEggSpamList()
	end
end)

EggCloseBtn.MouseButton1Click:Connect(function()
	EggSpamPanel.Visible = false
end)

EggRefreshBtn.MouseButton1Click:Connect(function()
	fetchEggSpamList()
end)

task.spawn(function()
	while EggSpamMenuGui and EggSpamMenuGui.Parent do
		task.wait(EGG_TRACKER_REFRESH_INTERVAL)
		if EGG_TRACKER_AUTO_REFRESH and EggSpamPanel.Visible then
			fetchEggSpamList()
		end
	end
end)

renderEggList()

-- Giao dien chinh Hirose Hub Loader
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HiroseHubLoader"
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.ResetOnSpawn = false
attachGui(ScreenGui)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.Size = UDim2.new(0, 300, 0, 390)
MainFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

local BgImage = Instance.new("ImageLabel")
BgImage.Parent = MainFrame
BgImage.Size = UDim2.new(1, 0, 1, 0)
BgImage.BackgroundTransparency = 1
BgImage.Image = HUB_BG_ASSET
BgImage.ScaleType = Enum.ScaleType.Stretch
BgImage.ZIndex = 0
Instance.new("UICorner", BgImage).CornerRadius = UDim.new(0, 14)
MakeDraggable(MainFrame)

local TopBar = Instance.new("Frame")
TopBar.Parent = MainFrame
TopBar.Size = UDim2.new(1, 0, 0, 32)
TopBar.BackgroundTransparency = 1
TopBar.ZIndex = 2

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Parent = TopBar
TitleLabel.Position = UDim2.new(0, 8, 0, 0)
TitleLabel.Size = UDim2.new(0, 210, 1, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.Text = "🌶️ CHILLI & VENYX & DIVINE"
TitleLabel.TextColor3 = Color3.fromRGB(255, 210, 130)
TitleLabel.TextStrokeTransparency = 0.25
TitleLabel.TextSize = 12
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.ZIndex = 2

local VersionBadge = Instance.new("TextLabel")
VersionBadge.Parent = TopBar
VersionBadge.Position = UDim2.new(1, -78, 0.5, -8)
VersionBadge.Size = UDim2.new(0, 42, 0, 16)
VersionBadge.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
VersionBadge.BackgroundTransparency = 0.2
VersionBadge.Font = Enum.Font.GothamBold
VersionBadge.Text = "V14.0"
VersionBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
VersionBadge.TextSize = 9
VersionBadge.ZIndex = 2
Instance.new("UICorner", VersionBadge).CornerRadius = UDim.new(1, 0)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Parent = TopBar
CloseBtn.Position = UDim2.new(1, -28, 0.5, -9)
CloseBtn.Size = UDim2.new(0, 18, 0, 18)
CloseBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
CloseBtn.BackgroundTransparency = 0.55
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 9
CloseBtn.ZIndex = 2
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 5)
CloseBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end)

local ProfileCard = Instance.new("Frame")
ProfileCard.Parent = MainFrame
ProfileCard.Position = UDim2.new(0, 8, 0, 34)
ProfileCard.Size = UDim2.new(1, -16, 0, 52)
ProfileCard.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
ProfileCard.BackgroundTransparency = 0.68
ProfileCard.ZIndex = 2
Instance.new("UICorner", ProfileCard).CornerRadius = UDim.new(0, 10)

local IconBox = Instance.new("TextLabel")
IconBox.Parent = ProfileCard
IconBox.Position = UDim2.new(0, 8, 0.5, -14)
IconBox.Size = UDim2.new(0, 28, 0, 28)
IconBox.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
IconBox.BackgroundTransparency = 0.35
IconBox.Text = "🌶️"
IconBox.TextSize = 16
IconBox.ZIndex = 2
Instance.new("UICorner", IconBox).CornerRadius = UDim.new(0, 8)

local AuthorLabel = Instance.new("TextLabel")
AuthorLabel.Parent = ProfileCard
AuthorLabel.Position = UDim2.new(0, 42, 0, 3)
AuthorLabel.Size = UDim2.new(1, -50, 0, 16)
AuthorLabel.BackgroundTransparency = 1
AuthorLabel.Font = Enum.Font.GothamBold
AuthorLabel.Text = "Tác giả: Miyano"
AuthorLabel.TextColor3 = Color3.fromRGB(255, 210, 130)
AuthorLabel.TextStrokeTransparency = 0.2
AuthorLabel.TextSize = 12.5
AuthorLabel.TextXAlignment = Enum.TextXAlignment.Left
AuthorLabel.ZIndex = 2

local NameLabel = Instance.new("TextLabel")
NameLabel.Parent = ProfileCard
NameLabel.Position = UDim2.new(0, 42, 0, 19)
NameLabel.Size = UDim2.new(1, -50, 0, 13)
NameLabel.BackgroundTransparency = 1
NameLabel.Font = Enum.Font.GothamBold
NameLabel.Text = "Chilli & Venyx & Divine V14 Max"
NameLabel.TextColor3 = Color3.fromRGB(255, 235, 190)
NameLabel.TextStrokeTransparency = 0.25
NameLabel.TextSize = 10
NameLabel.TextXAlignment = Enum.TextXAlignment.Left
NameLabel.ZIndex = 2

local SubLabel = Instance.new("TextLabel")
SubLabel.Parent = ProfileCard
SubLabel.Position = UDim2.new(0, 42, 0, 32)
SubLabel.Size = UDim2.new(1, -50, 0, 12)
SubLabel.BackgroundTransparency = 1
SubLabel.Font = Enum.Font.Gotham
SubLabel.Text = "● Sẵn sàng (Chilli VIP)"
SubLabel.TextColor3 = Color3.fromRGB(115, 255, 175)
SubLabel.TextStrokeTransparency = 0.25
SubLabel.TextSize = 9
SubLabel.TextXAlignment = Enum.TextXAlignment.Left
SubLabel.ZIndex = 2

local function makeInfoCard(posY, height)
	local f = Instance.new("Frame")
	f.Parent = MainFrame
	f.Position = UDim2.new(0, 8, 0, posY)
	f.Size = UDim2.new(1, -16, 0, height)
	f.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	f.BackgroundTransparency = 0.68
	f.ZIndex = 2
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	return f
end

local function makeCardLabel(parent, pos, size, font, text, color, textSize)
	local l = Instance.new("TextLabel")
	l.Parent = parent
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Font = font
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.25
	l.TextSize = textSize
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 2
	return l
end

local ChatIntroCard = makeInfoCard(90, 42)
makeCardLabel(ChatIntroCard, UDim2.new(0, 8, 0, 4), UDim2.new(0, 175, 0, 17), Enum.Font.GothamBold, "🌐 CHAT TOÀN SERVER", Color3.fromRGB(255, 210, 130), 12)
makeCardLabel(ChatIntroCard, UDim2.new(0, 8, 0, 23), UDim2.new(0, 185, 0, 15), Enum.Font.Gotham, "Chat xuyên server + avatar người chơi", Color3.fromRGB(235, 240, 255), 9)

local ChatIntroBadge = Instance.new("TextLabel")
ChatIntroBadge.Parent = ChatIntroCard
ChatIntroBadge.Position = UDim2.new(1, -94, 0.5, -11)
ChatIntroBadge.Size = UDim2.new(0, 86, 0, 22)
ChatIntroBadge.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
ChatIntroBadge.BackgroundTransparency = 0.2
ChatIntroBadge.Font = Enum.Font.GothamBold
ChatIntroBadge.Text = "💬 TÍNH NĂNG MỚI"
ChatIntroBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
ChatIntroBadge.TextSize = 8.5
ChatIntroBadge.ZIndex = 2
Instance.new("UICorner", ChatIntroBadge).CornerRadius = UDim.new(1, 0)

local FrozenCard = makeInfoCard(136, 42)
makeCardLabel(FrozenCard, UDim2.new(0, 8, 0, 4), UDim2.new(0, 175, 0, 17), Enum.Font.GothamBold, "❄️ Frozen Awakening", Color3.fromRGB(155, 220, 255), 12)
makeCardLabel(FrozenCard, UDim2.new(0, 8, 0, 23), UDim2.new(0, 185, 0, 15), Enum.Font.Gotham, "Sự kiện đặc biệt V14", Color3.fromRGB(235, 240, 255), 9)

local FrozenBadge = Instance.new("TextLabel")
FrozenBadge.Parent = FrozenCard
FrozenBadge.Position = UDim2.new(1, -94, 0.5, -11)
FrozenBadge.Size = UDim2.new(0, 86, 0, 22)
FrozenBadge.BackgroundColor3 = Color3.fromRGB(35, 95, 145)
FrozenBadge.BackgroundTransparency = 0.25
FrozenBadge.Font = Enum.Font.GothamBold
FrozenBadge.Text = "❄️ EVENT V14"
FrozenBadge.TextColor3 = Color3.fromRGB(205, 240, 255)
FrozenBadge.TextSize = 9
FrozenBadge.ZIndex = 2
Instance.new("UICorner", FrozenBadge).CornerRadius = UDim.new(1, 0)

makeCardLabel(MainFrame, UDim2.new(0, 10, 0, 184), UDim2.new(0, 90, 0, 16), Enum.Font.GothamBold, "🎮 CHỌN HUB", Color3.fromRGB(255, 210, 130), 10)

local HubContainer = Instance.new("Frame")
HubContainer.Parent = MainFrame
HubContainer.Position = UDim2.new(0, 8, 0, 204)
HubContainer.Size = UDim2.new(1, -16, 0, 72)
HubContainer.BackgroundTransparency = 1
HubContainer.ZIndex = 2

local function CreateHubCard(name, pos, size, icon, title)
	local Card = Instance.new("TextButton")
	Card.Name = name
	Card.Parent = HubContainer
	Card.Position = pos
	Card.Size = size
	Card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	Card.BackgroundTransparency = 0.68
	Card.Text = ""
	Card.AutoButtonColor = false
	Card.ZIndex = 2
	Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 10)

	local Title = Instance.new("TextLabel")
	Title.Parent = Card
	Title.Position = UDim2.new(0, 3, 0, 4)
	Title.Size = UDim2.new(1, -6, 0, 18)
	Title.BackgroundTransparency = 1
	Title.Font = Enum.Font.GothamBold
	Title.Text = icon .. " " .. title
	Title.TextColor3 = Color3.fromRGB(255, 255, 255)
	Title.TextStrokeTransparency = 0.25
	Title.TextSize = 11
	Title.TextXAlignment = Enum.TextXAlignment.Center
	Title.ZIndex = 2

	local HubNumber = Instance.new("TextLabel")
	HubNumber.Name = "HubNumber"
	HubNumber.Parent = Card
	HubNumber.Position = UDim2.new(0, 4, 0, 24)
	HubNumber.Size = UDim2.new(1, -8, 0, 14)
	HubNumber.BackgroundTransparency = 1
	HubNumber.Font = Enum.Font.GothamMedium
	HubNumber.Text = name == "ChilliCard" and "Hub 1" or (name == "VenyxCard" and "Hub 2" or "Hub 3")
	HubNumber.TextColor3 = Color3.fromRGB(220, 230, 245)
	HubNumber.TextStrokeTransparency = 0.35
	HubNumber.TextSize = 10
	HubNumber.TextXAlignment = Enum.TextXAlignment.Center
	HubNumber.ZIndex = 2

	local StatusPill = Instance.new("TextLabel")
	StatusPill.Name = "StatusPill"
	StatusPill.Parent = Card
	StatusPill.Position = UDim2.new(0, 6, 1, -22)
	StatusPill.Size = UDim2.new(1, -12, 0, 16)
	StatusPill.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
	StatusPill.BackgroundTransparency = 0.25
	StatusPill.Font = Enum.Font.GothamBold
	StatusPill.Text = "Chọn"
	StatusPill.TextColor3 = Color3.fromRGB(235, 240, 255)
	StatusPill.TextSize = 8
	StatusPill.ZIndex = 2
	Instance.new("UICorner", StatusPill).CornerRadius = UDim.new(0, 6)
	return Card
end

local ChilliCard = CreateHubCard("ChilliCard", UDim2.new(0, 0, 0, 0), UDim2.new(0.32, 0, 1, 0), "🔥", "Chilli")
local VenyxCard = CreateHubCard("VenyxCard", UDim2.new(0.34, 0, 0, 0), UDim2.new(0.32, 0, 1, 0), "⚡", "Venyx")
local DivineCard = CreateHubCard("DivineCard", UDim2.new(0.68, 0, 0, 0), UDim2.new(0.32, 0, 1, 0), "💎", "Divine")

local function UpdateHubSelection()
	local map = {
		Chilli = {ChilliCard, Color3.fromRGB(45, 22, 12), Color3.fromRGB(255, 105, 35), "Chilli Hub V14 Max", "● Sẵn sàng (Chilli VIP)"},
		Venyx = {VenyxCard, Color3.fromRGB(22, 24, 52), Color3.fromRGB(110, 100, 255), "Venyx Hub V14 Max", "● Sẵn sàng (Venyx Hub 2)"},
		Divine = {DivineCard, Color3.fromRGB(14, 38, 52), Color3.fromRGB(50, 160, 220), "Divine Hub V14 Max", "● Sẵn sàng (Aquavine Divine)"}
	}
	for _, card in ipairs({ChilliCard, VenyxCard, DivineCard}) do
		card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		card.BackgroundTransparency = 0.68
		card.StatusPill.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
		card.StatusPill.BackgroundTransparency = 0.25
		card.StatusPill.TextColor3 = Color3.fromRGB(235, 240, 255)
		card.StatusPill.Text = "Chọn"
	end
	local cfg = map[SelectedHub] or map.Chilli
	cfg[1].BackgroundColor3 = cfg[2]
	cfg[1].BackgroundTransparency = 0.55
	cfg[1].StatusPill.BackgroundColor3 = cfg[3]
	cfg[1].StatusPill.BackgroundTransparency = 0.15
	cfg[1].StatusPill.TextColor3 = Color3.fromRGB(255, 255, 255)
	cfg[1].StatusPill.Text = "✓ CHỌN"
	NameLabel.Text, SubLabel.Text = cfg[4], cfg[5]
end

ChilliCard.MouseButton1Click:Connect(function() SelectedHub = "Chilli" UpdateHubSelection() end)
VenyxCard.MouseButton1Click:Connect(function() SelectedHub = "Venyx" UpdateHubSelection() end)
DivineCard.MouseButton1Click:Connect(function() SelectedHub = "Divine" UpdateHubSelection() end)
UpdateHubSelection()

local DiscordCard = makeInfoCard(282, 32)
makeCardLabel(DiscordCard, UDim2.new(0, 8, 0, 3), UDim2.new(0, 150, 0, 13), Enum.Font.GothamBold, "💬 DISCORD", Color3.fromRGB(170, 195, 255), 9)
makeCardLabel(DiscordCard, UDim2.new(0, 8, 0, 16), UDim2.new(0, 170, 0, 13), Enum.Font.Gotham, DISCORD_LINK, Color3.fromRGB(235, 240, 255), 9)

local CopyBtn = Instance.new("TextButton")
CopyBtn.Parent = DiscordCard
CopyBtn.Position = UDim2.new(1, -70, 0.5, -9)
CopyBtn.Size = UDim2.new(0, 62, 0, 18)
CopyBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
CopyBtn.BackgroundTransparency = 0.2
CopyBtn.Font = Enum.Font.GothamBold
CopyBtn.Text = "📋 SAO CHÉP"
CopyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CopyBtn.TextSize = 8
CopyBtn.ZIndex = 2
Instance.new("UICorner", CopyBtn).CornerRadius = UDim.new(0, 6)

CopyBtn.MouseButton1Click:Connect(function()
	if setclipboard then pcall(setclipboard, DISCORD_LINK) end
	CopyBtn.Text = "✓ CHÉP"
	task.wait(1.5)
	CopyBtn.Text = "📋 SAO CHÉP"
end)

local WishContainer = makeInfoCard(318, 20)
WishContainer.UICorner.CornerRadius = UDim.new(0, 8)
local WishLabel = makeCardLabel(WishContainer, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Enum.Font.GothamBold, "✨ CHÚC BẠN CHƠI GAME VUI VẺ 👉👈", Color3.fromRGB(255, 210, 130), 9)
WishLabel.TextXAlignment = Enum.TextXAlignment.Center
WishLabel.ZIndex = 3

local ChatGui = Instance.new("ScreenGui")
ChatGui.Name = "HiroseCrossChatGui"
ChatGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ChatGui.DisplayOrder = 100
ChatGui.ResetOnSpawn = false
attachGui(ChatGui)

local ChatPill = Instance.new("ImageButton")
ChatPill.Name = "ChatPill"
ChatPill.Parent = ChatGui
ChatPill.Position = UDim2.new(0, 14, 0.58, 0)
ChatPill.Size = UDim2.new(0, 52, 0, 52)
ChatPill.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
ChatPill.BackgroundTransparency = 0.1
ChatPill.Image = CUSTOM_ICON_ASSET
ChatPill.ScaleType = Enum.ScaleType.Crop
ChatPill.ZIndex = 100
Instance.new("UICorner", ChatPill).CornerRadius = UDim.new(1, 0)
MakeDraggable(ChatPill)

local ChatBox = Instance.new("Frame")
ChatBox.Name = "ChatBox"
ChatBox.Parent = ChatGui
ChatBox.Position = UDim2.new(0, 10, 0.04, 0)
ChatBox.Size = UDim2.new(0, 250, 0, 390)
ChatBox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
ChatBox.BackgroundTransparency = 0.28
ChatBox.BorderSizePixel = 0
ChatBox.ClipsDescendants = true
ChatBox.Visible = false
ChatBox.ZIndex = 9
Instance.new("UICorner", ChatBox).CornerRadius = UDim.new(0, 12)
MakeDraggable(ChatBox)

local ChatBg = Instance.new("ImageLabel")
ChatBg.Name = "ChatBg"
ChatBg.Parent = ChatBox
ChatBg.Size = UDim2.new(1, 0, 1, 0)
ChatBg.Visible = false
ChatBg.Image = ""
ChatBg.BackgroundTransparency = 1
ChatBg.ZIndex = 9

local AuthorAfterIcon = Instance.new("ImageLabel")
AuthorAfterIcon.Parent = ChatBox
AuthorAfterIcon.Position = UDim2.new(0, 5, 0, 1)
AuthorAfterIcon.Size = UDim2.new(0, 26, 0, 26)
AuthorAfterIcon.BackgroundTransparency = 1
AuthorAfterIcon.Image = CUSTOM_ICON_ASSET
AuthorAfterIcon.ScaleType = Enum.ScaleType.Crop
AuthorAfterIcon.ZIndex = 11
Instance.new("UICorner", AuthorAfterIcon).CornerRadius = UDim.new(1, 0)

local ChatAuthorLabel = makeCardLabel(ChatBox, UDim2.new(0, 35, 0, 4), UDim2.new(1, -63, 0, 18), Enum.Font.GothamBold, "Tác giả: Miyano", Color3.fromRGB(255, 210, 130), 12)
ChatAuthorLabel.ZIndex = 11

local ChatDiscordSub = makeCardLabel(ChatBox, UDim2.new(0, 35, 0, 22), UDim2.new(1, -125, 0, 13), Enum.Font.GothamMedium, DISCORD_LINK, Color3.fromRGB(170, 195, 255), 8.5)
ChatDiscordSub.ZIndex = 11

local OnlineToggleBtn = Instance.new("TextButton")
OnlineToggleBtn.Parent = ChatBox
OnlineToggleBtn.Position = UDim2.new(1, -92, 0, 21)
OnlineToggleBtn.Size = UDim2.new(0, 64, 0, 14)
OnlineToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 48, 32)
OnlineToggleBtn.BackgroundTransparency = 0.35
OnlineToggleBtn.Font = Enum.Font.GothamBold
OnlineToggleBtn.Text = "● 1 online ▾"
OnlineToggleBtn.TextColor3 = Color3.fromRGB(115, 255, 175)
OnlineToggleBtn.TextSize = 8.5
OnlineToggleBtn.ZIndex = 11
Instance.new("UICorner", OnlineToggleBtn).CornerRadius = UDim.new(1, 0)

local HideChatBtn = Instance.new("TextButton")
HideChatBtn.Parent = ChatBox
HideChatBtn.Position = UDim2.new(1, -24, 0, 5)
HideChatBtn.Size = UDim2.new(0, 18, 0, 18)
HideChatBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
HideChatBtn.BackgroundTransparency = 0.55
HideChatBtn.Font = Enum.Font.GothamBold
HideChatBtn.Text = "−"
HideChatBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideChatBtn.TextSize = 12
HideChatBtn.ZIndex = 11
Instance.new("UICorner", HideChatBtn).CornerRadius = UDim.new(0, 5)

local PinnedInfo = Instance.new("TextLabel")
PinnedInfo.Name = "HirosePinnedInfo"
PinnedInfo.Parent = ChatBox
PinnedInfo.Position = UDim2.new(0, 7, 0, 38)
PinnedInfo.Size = UDim2.new(1, -14, 0, 42)
PinnedInfo.BackgroundColor3 = Color3.fromRGB(35, 27, 48)
PinnedInfo.BackgroundTransparency = 0.12
PinnedInfo.BorderSizePixel = 0
PinnedInfo.Font = Enum.Font.GothamBold
PinnedInfo.Text = "📌 Script Hirose x Miyano đều NoKey"
PinnedInfo.TextColor3 = Color3.fromRGB(255, 220, 160)
PinnedInfo.TextSize = 12
PinnedInfo.TextWrapped = true
PinnedInfo.TextXAlignment = Enum.TextXAlignment.Left
PinnedInfo.ZIndex = 12
Instance.new("UICorner", PinnedInfo).CornerRadius = UDim.new(0, 7)
local PinnedStroke = Instance.new("UIStroke", PinnedInfo)
PinnedStroke.Color = Color3.fromRGB(255, 150, 75)
PinnedStroke.Thickness = 1

local MsgScroll = Instance.new("ScrollingFrame")
MsgScroll.Parent = ChatBox
MsgScroll.Position = UDim2.new(0, 6, 0, 84)
MsgScroll.Size = UDim2.new(1, -12, 1, -118)
MsgScroll.BackgroundTransparency = 1
MsgScroll.BorderSizePixel = 0
MsgScroll.ScrollBarThickness = 3
MsgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
MsgScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
MsgScroll.Visible = false
MsgScroll.ZIndex = 10

local MsgLayout = Instance.new("UIListLayout")
MsgLayout.Parent = MsgScroll
MsgLayout.SortOrder = Enum.SortOrder.LayoutOrder
MsgLayout.Padding = UDim.new(0, 6)

local MsgPad = Instance.new("UIPadding")
MsgPad.Parent = MsgScroll
MsgPad.PaddingTop, MsgPad.PaddingBottom, MsgPad.PaddingLeft, MsgPad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 4)

local LockedChatNotice = makeCardLabel(ChatBox, UDim2.new(0, 12, 0.42, 0), UDim2.new(1, -24, 0, 36), Enum.Font.GothamBold, "🔒 Chưa có tin nhắn mới.\nKhi có người nhắn, tin nhắn sẽ hiện!", Color3.fromRGB(255, 225, 150), 10)
LockedChatNotice.TextXAlignment = Enum.TextXAlignment.Center
LockedChatNotice.TextWrapped = true
LockedChatNotice.ZIndex = 11

local OnlinePanel = Instance.new("Frame")
OnlinePanel.Parent = ChatBox
OnlinePanel.Position = UDim2.new(0, 6, 0, 38)
OnlinePanel.Size = UDim2.new(1, -12, 1, -44)
OnlinePanel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
OnlinePanel.BackgroundTransparency = 0.14
OnlinePanel.BorderSizePixel = 0
OnlinePanel.Visible = false
OnlinePanel.ZIndex = 14
Instance.new("UICorner", OnlinePanel).CornerRadius = UDim.new(0, 8)

local BackFromOnlineBtn = Instance.new("TextButton")
BackFromOnlineBtn.Parent = OnlinePanel
BackFromOnlineBtn.Position = UDim2.new(0, 6, 0, 4)
BackFromOnlineBtn.Size = UDim2.new(0, 62, 0, 18)
BackFromOnlineBtn.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
BackFromOnlineBtn.BackgroundTransparency = 0.2
BackFromOnlineBtn.Font = Enum.Font.GothamBold
BackFromOnlineBtn.Text = "< Quay lại"
BackFromOnlineBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
BackFromOnlineBtn.TextSize = 8.5
BackFromOnlineBtn.ZIndex = 15
Instance.new("UICorner", BackFromOnlineBtn).CornerRadius = UDim.new(0, 6)

local OnlineListTitle = makeCardLabel(OnlinePanel, UDim2.new(0, 74, 0, 4), UDim2.new(1, -80, 0, 18), Enum.Font.GothamBold, "Đang bật script · 1", Color3.fromRGB(115, 255, 175), 9.5)
OnlineListTitle.TextXAlignment = Enum.TextXAlignment.Right
OnlineListTitle.ZIndex = 15

local OnlineScroll = Instance.new("ScrollingFrame")
OnlineScroll.Parent = OnlinePanel
OnlineScroll.Position = UDim2.new(0, 5, 0, 26)
OnlineScroll.Size = UDim2.new(1, -10, 1, -30)
OnlineScroll.BackgroundTransparency = 1
OnlineScroll.BorderSizePixel = 0
OnlineScroll.ScrollBarThickness = 3
OnlineScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
OnlineScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
OnlineScroll.ZIndex = 15

local OnlineLayout = Instance.new("UIListLayout")
OnlineLayout.Parent = OnlineScroll
OnlineLayout.SortOrder = Enum.SortOrder.LayoutOrder
OnlineLayout.Padding = UDim.new(0, 4)

local avatarCache, userIdCache, activeScriptUsers = {}, {}, {}
local hasSeenFirstMessage = false
local lastOnlineCheckClock = 0
local isCheckingOnline = false

local function unlockChatStream()
	if not hasSeenFirstMessage then
		hasSeenFirstMessage = true
		LockedChatNotice.Visible = false
		MsgScroll.Visible = true
	end
end

local function resolveUserId(username, userId)
	local idNum = tonumber(userId)
	if idNum and idNum > 0 then return idNum end
	local uname = tostring(username or "")
	if uname == "" or uname == "Player" or uname == "Hệ thống" or uname == "Hirose x Miyano" then return nil end
	if userIdCache[uname] then return userIdCache[uname] end
	local plr = Players:FindFirstChild(uname)
	if plr and plr.UserId > 0 then userIdCache[uname] = plr.UserId return plr.UserId end
	local ok, fetchedId = pcall(function() return Players:GetUserIdFromNameAsync(uname) end)
	if ok and tonumber(fetchedId) and tonumber(fetchedId) > 0 then
		userIdCache[uname] = tonumber(fetchedId)
		return tonumber(fetchedId)
	end
	return nil
end

local function applyAvatarAsync(avatarImg, username, userId)
	task.spawn(function()
		local idNum = resolveUserId(username, userId)
		if not idNum then return end
		if avatarCache[idNum] then
			if avatarImg and avatarImg.Parent then avatarImg.Image = avatarCache[idNum] end
			return
		end
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(idNum, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and type(url) == "string" and url ~= "" then
			avatarCache[idNum] = url
			if avatarImg and avatarImg.Parent then avatarImg.Image = url end
		end
	end)
end

local function sendRemoteFriendRequest(targetUser, targetId)
	local resolvedId = resolveUserId(targetUser, targetId)
	if not resolvedId or resolvedId <= 0 then return end

	local targetPlr = Players:GetPlayerByUserId(resolvedId)
	if targetPlr and LocalPlayer then
		local ok = pcall(function()
			StarterGui:SetCore("PromptSendFriendRequest", targetPlr)
		end)
		if not ok then
			pcall(function() LocalPlayer:RequestFriendship(targetPlr) end)
		end
		return
	end

	local profileUrl = "https://www.roblox.com/users/" .. tostring(resolvedId) .. "/profile"
	if setclipboard then
		pcall(setclipboard, profileUrl)
	end
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Không thể gửi trực tiếp",
			Text = "Người chơi ở server khác. Đã sao chép hồ sơ Roblox để bạn gửi lời mời thật.",
			Duration = 4
		})
	end)
end

local ActionSheet = Instance.new("Frame")
ActionSheet.Parent = ChatBox
ActionSheet.Position = UDim2.new(0, 6, 0.41, 0)
ActionSheet.Size = UDim2.new(1, -12, 0, 92)
ActionSheet.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
ActionSheet.BackgroundTransparency = 0.06
ActionSheet.BorderSizePixel = 0
ActionSheet.Visible = false
ActionSheet.ZIndex = 19
Instance.new("UICorner", ActionSheet).CornerRadius = UDim.new(0, 12)
local sheetStroke = Instance.new("UIStroke", ActionSheet)
sheetStroke.Color = Color3.fromRGB(255, 130, 60)
sheetStroke.Thickness = 1.2

local selectedMsgTarget = nil
local ChatInput
local function setReplyMode(target)
	if not target or not ChatInput then return end
	ChatInput.Text = "@" .. tostring(target.user) .. " "
	ChatInput:CaptureFocus()
end

local function makeSheetBtn(parent, pos, size, bg, text)
	local b = Instance.new("TextButton")
	b.Parent = parent
	b.Position, b.Size, b.BackgroundColor3 = pos, size, bg
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.TextSize = 8.5
	b.ZIndex = 20
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

makeSheetBtn(ActionSheet, UDim2.new(0, 5, 0, 6), UDim2.new(0.32, -4, 0, 26), Color3.fromRGB(42, 45, 58), "📋 Chép").MouseButton1Click:Connect(function()
	if selectedMsgTarget and setclipboard then pcall(setclipboard, tostring(selectedMsgTarget.text or "")) end
	ActionSheet.Visible = false
end)
makeSheetBtn(ActionSheet, UDim2.new(0.34, 0, 0, 6), UDim2.new(0.32, -4, 0, 26), Color3.fromRGB(235, 110, 45), "↩ Trả lời").MouseButton1Click:Connect(function()
	if selectedMsgTarget then setReplyMode(selectedMsgTarget) end
	ActionSheet.Visible = false
end)
makeSheetBtn(ActionSheet, UDim2.new(0.68, 0, 0, 6), UDim2.new(0.32, -5, 0, 26), Color3.fromRGB(36, 150, 92), "🤝 Kết bạn").MouseButton1Click:Connect(function()
	if selectedMsgTarget then
		sendRemoteFriendRequest(selectedMsgTarget.user, selectedMsgTarget.userId)
	end
	ActionSheet.Visible = false
end)

local ReactionDock = Instance.new("Frame")
ReactionDock.Parent = ActionSheet
ReactionDock.Position = UDim2.new(0, 5, 0, 40)
ReactionDock.Size = UDim2.new(1, -31, 0, 42)
ReactionDock.BackgroundColor3 = Color3.fromRGB(34, 24, 48)
ReactionDock.BackgroundTransparency = 0.08
ReactionDock.ZIndex = 20
Instance.new("UICorner", ReactionDock).CornerRadius = UDim.new(1, 0)

local EmojiScroll = Instance.new("ScrollingFrame")
EmojiScroll.Parent = ReactionDock
EmojiScroll.Position = UDim2.new(0, 4, 0, 2)
EmojiScroll.Size = UDim2.new(1, -8, 1, -4)
EmojiScroll.BackgroundTransparency = 1
EmojiScroll.BorderSizePixel = 0
EmojiScroll.ScrollBarThickness = 2
EmojiScroll.ScrollingDirection = Enum.ScrollingDirection.X
EmojiScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
EmojiScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
EmojiScroll.Active = true
EmojiScroll.ZIndex = 21

local EmojiLayout = Instance.new("UIListLayout")
EmojiLayout.Parent = EmojiScroll
EmojiLayout.FillDirection = Enum.FillDirection.Horizontal
EmojiLayout.VerticalAlignment = Enum.VerticalAlignment.Center
EmojiLayout.Padding = UDim.new(0, 5)

local swipeDragging, swipeStartX, swipeStartCanvasX = false, 0, 0
EmojiScroll.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		swipeDragging = true
		swipeStartX = input.Position.X
		swipeStartCanvasX = EmojiScroll.CanvasPosition.X
	end
end)
EmojiScroll.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		swipeDragging = false
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if swipeDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local deltaX = input.Position.X - swipeStartX
		local maxX = math.max(0, EmojiScroll.AbsoluteCanvasSize.X - EmojiScroll.AbsoluteWindowSize.X)
		local nextX = math.clamp(swipeStartCanvasX - deltaX * 1.25, 0, maxX)
		EmojiScroll.CanvasPosition = Vector2.new(nextX, 0)
	end
end)

local emojis = {"❤️", "😂", "😮", "😢", "👍", "🔥", "🥰", "😭", "😡", "🎉", "💯", "✨", "🤡", "🤝", "💔", "🤩"}
for i, em in ipairs(emojis) do
	local eb = Instance.new("TextButton")
	eb.Parent = EmojiScroll
	eb.LayoutOrder = i
	eb.Size = UDim2.new(0, 28, 0, 28)
	eb.BackgroundColor3 = Color3.fromRGB(52, 36, 72)
	eb.BackgroundTransparency = 0.15
	eb.Font = Enum.Font.GothamBold
	eb.Text = em
	eb.TextColor3 = Color3.fromRGB(255, 255, 255)
	eb.TextSize = 13.5
	eb.ZIndex = 22
	Instance.new("UICorner", eb).CornerRadius = UDim.new(1, 0)
	eb.MouseButton1Click:Connect(function()
		if selectedMsgTarget and selectedMsgTarget.reactLabel then
			selectedMsgTarget.reactLabel.Text = em
			selectedMsgTarget.reactLabel.Visible = true
		end
		ActionSheet.Visible = false
	end)
end

local closeDockBtn = Instance.new("TextButton")
closeDockBtn.Parent = ActionSheet
closeDockBtn.Position = UDim2.new(1, -24, 0, 48)
closeDockBtn.Size = UDim2.new(0, 19, 0, 26)
closeDockBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 75)
closeDockBtn.Font = Enum.Font.GothamBold
closeDockBtn.Text = "X"
closeDockBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeDockBtn.TextSize = 9
closeDockBtn.ZIndex = 21
Instance.new("UICorner", closeDockBtn).CornerRadius = UDim.new(0, 6)
closeDockBtn.MouseButton1Click:Connect(function() ActionSheet.Visible = false end)

local function rebuildOnlineList()
	for _, child in ipairs(OnlineScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	local count = 0
	for _, info in pairs(activeScriptUsers) do
		count += 1
		local item = Instance.new("Frame")
		item.Parent = OnlineScroll
		item.LayoutOrder = count
		item.Size = UDim2.new(1, 0, 0, 34)
		item.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
		item.BackgroundTransparency = 0.25
		item.BorderSizePixel = 0
		item.ZIndex = 16
		Instance.new("UICorner", item).CornerRadius = UDim.new(0, 7)

		local av = Instance.new("ImageButton")
		av.Parent = item
		av.Position = UDim2.new(0, 5, 0.5, -12)
		av.Size = UDim2.new(0, 24, 0, 24)
		av.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		av.BackgroundTransparency = 0.5
		av.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
		av.ScaleType = Enum.ScaleType.Crop
		av.ZIndex = 17
		Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
		applyAvatarAsync(av, info.realName, info.userId)
		av.MouseButton1Click:Connect(function() sendRemoteFriendRequest(info.realName, info.userId) end)

		local editedLbl = makeCardLabel(item, UDim2.new(0, 34, 0, 3), UDim2.new(1, -40, 0, 14), Enum.Font.GothamBold, tostring(info.editedName or info.realName), Color3.fromRGB(255, 255, 255), 10.5)
		editedLbl.ZIndex = 17

		local rawLbl = makeCardLabel(item, UDim2.new(0, 34, 0, 17), UDim2.new(1, -40, 0, 13), Enum.Font.Gotham, "@" .. tostring(info.realName), Color3.fromRGB(185, 200, 225), 8.5)
		rawLbl.ZIndex = 17
	end
	local finalCount = math.max(1, count)
	OnlineToggleBtn.Text = "● " .. tostring(finalCount) .. " online ▾"
	OnlineListTitle.Text = "Đang bật script · " .. tostring(finalCount)
end

local function applyOnlineListFromServer(listData)
	if type(listData) ~= "table" then return end
	local myUser = (LocalPlayer and LocalPlayer.Name) or "Player"
	local myDisplay = (LocalPlayer and LocalPlayer.DisplayName) or myUser
	local myId = (LocalPlayer and LocalPlayer.UserId) or 0
	local fresh = { [myUser] = { realName = myUser, editedName = myDisplay, userId = myId } }
	for _, u in ipairs(listData) do
		if type(u) == "table" then
			local rName = tostring(u.user or u.username or u.realName or "")
			if rName ~= "" and rName ~= "Player" and rName ~= "Hệ thống" then
				fresh[rName] = {
					realName = rName,
					editedName = tostring(u.displayName or u.editedName or u.nick or rName),
					userId = tonumber(u.userId) or 0,
				}
			end
		elseif type(u) == "string" and u ~= "" and u ~= "Player" then
			fresh[u] = { realName = u, editedName = u, userId = 0 }
		end
	end
	activeScriptUsers = fresh
	rebuildOnlineList()
end

local function refreshOnlineNowOnClick()
	if not reqFunc or isCheckingOnline then return end
	local nowClock = os.clock()
	if (nowClock - lastOnlineCheckClock) < 3 then return end
	isCheckingOnline = true
	lastOnlineCheckClock = nowClock
	OnlineListTitle.Text = "Đang kiểm tra online..."
	task.spawn(function()
		local ok, res = chatHttpRequest("GET", "/online", nil)
		isCheckingOnline = false
		if ok and res and res.Body then
			local decoded = safeDecode(res.Body)
			if type(decoded) == "table" and decoded.ok and type(decoded.users) == "table" then
				applyOnlineListFromServer(decoded.users)
				return
			end
		end
		rebuildOnlineList()
	end)
end

local function registerScriptUser(realName, editedName, userId)
	local rName = tostring(realName or "")
	if rName == "" or rName == "Player" or rName == "Hệ thống" or rName == "Hirose x Miyano" then return end
	local eName = tostring(editedName or "")
	if eName == "" then
		local plr = Players:FindFirstChild(rName)
		eName = (plr and plr.DisplayName) or rName
	end
	activeScriptUsers[rName] = { realName = rName, editedName = eName, userId = tonumber(userId) or 0 }
	rebuildOnlineList()
end

OnlineToggleBtn.MouseButton1Click:Connect(function()
	local nextVisible = not OnlinePanel.Visible
	OnlinePanel.Visible = nextVisible
	rebuildOnlineList()
	if nextVisible then
		refreshOnlineNowOnClick()
	end
end)
BackFromOnlineBtn.MouseButton1Click:Connect(function() OnlinePanel.Visible = false end)

local function formatLockedTime(ts)
	local num = tonumber(ts)
	if num and num > 0 then
		if num > 1e11 then num = math.floor(num / 1000) end
		local ok, dt = pcall(function() return os.date("%H:%M", num) end)
		if ok and type(dt) == "string" and #dt == 5 then return dt end
	end
	local okNow, nowStr = pcall(function() return os.date("%H:%M") end)
	return (okNow and nowStr) or "23:58"
end

local msgOrder = 0
local function appendChatLine(username, text, userId, timestamp, customColor, shouldUnlock, autoCopyText)
	if shouldUnlock then
		unlockChatStream()
	end
	msgOrder += 1
	local safeUser = tostring(username or "Player")
	local safeText = tostring(text or "")
	local safeId = tonumber(userId) or 0
	local myName = (LocalPlayer and LocalPlayer.Name) or ""
	local isSelf = (myName ~= "" and safeUser == myName)
	local isAdmin = (safeUser == ADMIN_ROBLOX_USERNAME)
	local lockedTime = formatLockedTime(timestamp)

	local row = Instance.new("Frame")
	row.Name = "MsgRow_" .. tostring(msgOrder)
	row.Parent = MsgScroll
	row.LayoutOrder = msgOrder
	row.Size = UDim2.new(1, 0, 0, 42)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.ZIndex = 10

	local avatarImg = Instance.new("ImageButton")
	avatarImg.Parent = row
	avatarImg.Size = UDim2.new(0, 26, 0, 26)
	avatarImg.Position = isSelf and UDim2.new(1, -28, 0, 2) or UDim2.new(0, 2, 0, 2)
	avatarImg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	avatarImg.BackgroundTransparency = 0.45
	avatarImg.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
	avatarImg.ScaleType = Enum.ScaleType.Crop
	avatarImg.ZIndex = 12
	Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
	applyAvatarAsync(avatarImg, safeUser, safeId)
	avatarImg.MouseButton1Click:Connect(function()
		sendRemoteFriendRequest(safeUser, safeId)
	end)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Parent = row
	nameLbl.Position = isSelf and UDim2.new(0, 4, 0, 0) or UDim2.new(0, 32, 0, 0)
	nameLbl.Size = UDim2.new(1, -36, 0, 14)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextStrokeTransparency = 0.25
	nameLbl.TextSize = 10
	nameLbl.TextXAlignment = isSelf and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	nameLbl.ZIndex = 11

	if isAdmin then
		nameLbl.RichText = true
		nameLbl.Text = '<font color="#FFD746">' .. safeUser .. '</font> <font color="#FF3737">[ADMIN]</font> · ' .. lockedTime
		nameLbl.TextColor3 = Color3.fromRGB(220, 225, 240)
	else
		nameLbl.Text = safeUser .. " · " .. lockedTime
		nameLbl.TextColor3 = customColor or (isSelf and Color3.fromRGB(255, 210, 125) or Color3.fromRGB(165, 225, 255))
	end

	local msgStack = Instance.new("Frame")
	msgStack.Parent = row
	msgStack.AnchorPoint = isSelf and Vector2.new(1, 0) or Vector2.new(0, 0)
	msgStack.Position = isSelf and UDim2.new(1, -32, 0, 15) or UDim2.new(0, 32, 0, 15)
	msgStack.Size = UDim2.new(0, 0, 0, 0)
	msgStack.AutomaticSize = Enum.AutomaticSize.XY
	msgStack.BackgroundTransparency = 1
	msgStack.ZIndex = 11

	local stackLayout = Instance.new("UIListLayout")
	stackLayout.Parent = msgStack
	stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stackLayout.HorizontalAlignment = isSelf and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
	stackLayout.Padding = UDim.new(0, 3)

	local bubble = Instance.new("TextButton")
	bubble.Parent = msgStack
	bubble.LayoutOrder = 1
	bubble.Size = UDim2.new(0, 0, 0, 22)
	bubble.AutomaticSize = Enum.AutomaticSize.XY
	bubble.BackgroundColor3 = isSelf and Color3.fromRGB(28, 48, 68) or Color3.fromRGB(30, 32, 40)
	bubble.BackgroundTransparency = 0.12
	bubble.BorderSizePixel = 0
	bubble.Text = safeText
	bubble.Font = Enum.Font.GothamMedium
	bubble.TextColor3 = Color3.fromRGB(255, 255, 255)
	bubble.TextStrokeTransparency = 0.25
	bubble.TextSize = 11.5
	bubble.TextWrapped = true
	bubble.TextXAlignment = isSelf and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	bubble.ZIndex = 11
	Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 9)
	local bubbleStroke = Instance.new("UIStroke")
	bubbleStroke.Parent = bubble
	bubbleStroke.Color = isSelf and Color3.fromRGB(90, 155, 210) or Color3.fromRGB(105, 112, 130)
	bubbleStroke.Transparency = 0.55
	bubbleStroke.Thickness = 1

	local sizeLimit = Instance.new("UISizeConstraint", bubble)
	sizeLimit.MaxSize = Vector2.new(165, 180)
	sizeLimit.MinSize = Vector2.new(26, 22)

	local bPad = Instance.new("UIPadding")
	bPad.Parent = bubble
	bPad.PaddingTop, bPad.PaddingBottom, bPad.PaddingLeft, bPad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 7), UDim.new(0, 7)

	local reactBadge = Instance.new("TextLabel")
	reactBadge.Parent = msgStack
	reactBadge.LayoutOrder = 2
	reactBadge.Size = UDim2.new(0, 24, 0, 16)
	reactBadge.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
	reactBadge.BackgroundTransparency = 0.2
	reactBadge.Font = Enum.Font.GothamBold
	reactBadge.Text = ""
	reactBadge.TextSize = 11
	reactBadge.Visible = false
	reactBadge.ZIndex = 13
	Instance.new("UICorner", reactBadge).CornerRadius = UDim.new(1, 0)

	local rPad = Instance.new("UIPadding")
	rPad.Parent = row
	rPad.PaddingBottom = UDim.new(0, 4)

	bubble.MouseButton1Click:Connect(function()
		if autoCopyText and setclipboard then
			pcall(setclipboard, autoCopyText)
			bubble.Text = "✓ Đã chép: " .. autoCopyText
			task.wait(1.2)
			if bubble and bubble.Parent then bubble.Text = safeText end
			return
		end
		selectedMsgTarget = { user = safeUser, text = safeText, userId = safeId, reactLabel = reactBadge }
		ActionSheet.Visible = true
	end)

	task.defer(function()
		MsgScroll.CanvasPosition = Vector2.new(0, math.max(0, MsgScroll.AbsoluteCanvasSize.Y - MsgScroll.AbsoluteWindowSize.Y))
	end)
end

ChatInput = Instance.new("TextBox")
ChatInput.Parent = ChatBox
ChatInput.Position = UDim2.new(0, 6, 1, -27)
ChatInput.Size = UDim2.new(1, -78, 0, 22)
ChatInput.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
ChatInput.BackgroundTransparency = 0.22
ChatInput.Font = Enum.Font.Gotham
ChatInput.PlaceholderText = "Nhập tin nhắn..."
ChatInput.PlaceholderColor3 = Color3.fromRGB(220, 225, 240)
ChatInput.Text = ""
ChatInput.TextColor3 = Color3.fromRGB(255, 255, 255)
ChatInput.TextSize = 10.5
ChatInput.ClearTextOnFocus = false
ChatInput.ZIndex = 11
Instance.new("UICorner", ChatInput).CornerRadius = UDim.new(0, 6)

local QuickEmojiBtn = Instance.new("TextButton")
QuickEmojiBtn.Name = "QuickEmojiBtn"
QuickEmojiBtn.Parent = ChatBox
QuickEmojiBtn.Position = UDim2.new(1, -69, 1, -27)
QuickEmojiBtn.Size = UDim2.new(0, 22, 0, 22)
QuickEmojiBtn.BackgroundColor3 = Color3.fromRGB(48, 36, 72)
QuickEmojiBtn.BackgroundTransparency = 0.15
QuickEmojiBtn.Font = Enum.Font.GothamBold
QuickEmojiBtn.Text = "😀"
QuickEmojiBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickEmojiBtn.TextSize = 12
QuickEmojiBtn.ZIndex = 11
Instance.new("UICorner", QuickEmojiBtn).CornerRadius = UDim.new(0, 6)

local SendChatBtn = Instance.new("TextButton")
SendChatBtn.Parent = ChatBox
SendChatBtn.Position = UDim2.new(1, -44, 1, -27)
SendChatBtn.Size = UDim2.new(0, 38, 0, 22)
SendChatBtn.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
SendChatBtn.BackgroundTransparency = 0.12
SendChatBtn.Font = Enum.Font.GothamBold
SendChatBtn.Text = "GỬI"
SendChatBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SendChatBtn.TextSize = 10
SendChatBtn.ZIndex = 11
Instance.new("UICorner", SendChatBtn).CornerRadius = UDim.new(0, 6)

local QuickEmojiPicker = Instance.new("Frame")
QuickEmojiPicker.Name = "QuickEmojiPicker"
QuickEmojiPicker.Parent = ChatBox
QuickEmojiPicker.Position = UDim2.new(0, 6, 1, -138)
QuickEmojiPicker.Size = UDim2.new(1, -12, 0, 106)
QuickEmojiPicker.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
QuickEmojiPicker.BackgroundTransparency = 0.06
QuickEmojiPicker.BorderSizePixel = 0
QuickEmojiPicker.ClipsDescendants = true
QuickEmojiPicker.Visible = false
QuickEmojiPicker.ZIndex = 22
Instance.new("UICorner", QuickEmojiPicker).CornerRadius = UDim.new(0, 10)
local quickPickerStroke = Instance.new("UIStroke", QuickEmojiPicker)
quickPickerStroke.Color = Color3.fromRGB(255, 130, 60)
quickPickerStroke.Thickness = 1.2

local QuickEmojiHeader = Instance.new("Frame")
QuickEmojiHeader.Parent = QuickEmojiPicker
QuickEmojiHeader.Size = UDim2.new(1, 0, 0, 22)
QuickEmojiHeader.BackgroundColor3 = Color3.fromRGB(30, 24, 44)
QuickEmojiHeader.BackgroundTransparency = 0.15
QuickEmojiHeader.BorderSizePixel = 0
QuickEmojiHeader.ZIndex = 23

local QuickEmojiTitle = makeCardLabel(QuickEmojiHeader, UDim2.new(0, 8, 0, 0), UDim2.new(1, -54, 1, 0), Enum.Font.GothamBold, "😀 Icon (Kéo ngang/dọc · Bấm gửi)", Color3.fromRGB(255, 210, 130), 8.5)
QuickEmojiTitle.ZIndex = 24

local CloseQuickPickerBtn = Instance.new("TextButton")
CloseQuickPickerBtn.Parent = QuickEmojiHeader
CloseQuickPickerBtn.Position = UDim2.new(1, -22, 0.5, -8)
CloseQuickPickerBtn.Size = UDim2.new(0, 16, 0, 16)
CloseQuickPickerBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 75)
CloseQuickPickerBtn.Font = Enum.Font.GothamBold
CloseQuickPickerBtn.Text = "X"
CloseQuickPickerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseQuickPickerBtn.TextSize = 8.5
CloseQuickPickerBtn.ZIndex = 24
Instance.new("UICorner", CloseQuickPickerBtn).CornerRadius = UDim.new(0, 4)
CloseQuickPickerBtn.MouseButton1Click:Connect(function()
	QuickEmojiPicker.Visible = false
end)

local QuickEmojiScroll = Instance.new("ScrollingFrame")
QuickEmojiScroll.Name = "QuickEmojiScroll"
QuickEmojiScroll.Parent = QuickEmojiPicker
QuickEmojiScroll.Position = UDim2.new(0, 5, 0, 25)
QuickEmojiScroll.Size = UDim2.new(1, -10, 1, -29)
QuickEmojiScroll.BackgroundTransparency = 1
QuickEmojiScroll.BorderSizePixel = 0
QuickEmojiScroll.ScrollBarThickness = 2.5
QuickEmojiScroll.ScrollingDirection = Enum.ScrollingDirection.XY
QuickEmojiScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
QuickEmojiScroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
QuickEmojiScroll.Active = true
QuickEmojiScroll.ZIndex = 23

local QuickEmojiGrid = Instance.new("UIGridLayout")
QuickEmojiGrid.Parent = QuickEmojiScroll
QuickEmojiGrid.CellSize = UDim2.new(0, 32, 0, 32)
QuickEmojiGrid.CellPadding = UDim2.new(0, 4, 0, 4)
QuickEmojiGrid.FillDirection = Enum.FillDirection.Horizontal
QuickEmojiGrid.FillDirectionMaxCells = 10
QuickEmojiGrid.SortOrder = Enum.SortOrder.LayoutOrder

local qSwipeDragging, qSwipeStartPos, qSwipeStartCanvas = false, Vector2.new(), Vector2.new()
QuickEmojiScroll.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		qSwipeDragging = true
		qSwipeStartPos = input.Position
		qSwipeStartCanvas = QuickEmojiScroll.CanvasPosition
	end
end)
QuickEmojiScroll.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		qSwipeDragging = false
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if qSwipeDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - qSwipeStartPos
		local maxX = math.max(0, QuickEmojiScroll.AbsoluteCanvasSize.X - QuickEmojiScroll.AbsoluteWindowSize.X)
		local maxY = math.max(0, QuickEmojiScroll.AbsoluteCanvasSize.Y - QuickEmojiScroll.AbsoluteWindowSize.Y)
		local nextX = math.clamp(qSwipeStartCanvas.X - delta.X * 1.25, 0, maxX)
		local nextY = math.clamp(qSwipeStartCanvas.Y - delta.Y * 1.25, 0, maxY)
		QuickEmojiScroll.CanvasPosition = Vector2.new(nextX, nextY)
	end
end)

local lastMsgId = 0
local clearCycleSignal = 0
local seededInitialHistory = false
local forceFetchNow = false
local isSending = false

local function sendChatPayload(rawText)
	if isSending or not reqFunc then return end
	local cleanText = tostring(rawText or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if cleanText == "" then return end
	if #cleanText > 200 then cleanText = string.sub(cleanText, 1, 200) end
	isSending = true
	SendChatBtn.Text = "..."
	unlockChatStream()
	local nowTs = os.time()
	local senderName = (LocalPlayer and LocalPlayer.Name) or "Player"
	local senderDisplayName = (LocalPlayer and LocalPlayer.DisplayName) or senderName
	local senderUserId = (LocalPlayer and LocalPlayer.UserId) or 0
	local payload = safeEncode({
		user = senderName,
		displayName = senderDisplayName,
		userId = senderUserId,
		text = cleanText,
		time = nowTs,
		server = CHAT_SERVER_TAG
	})
	task.spawn(function()
		local ok, res = chatHttpRequest("POST", "/send", payload)
		isSending = false
		SendChatBtn.Text = "GỬI"
		if not (ok and res and (res.StatusCode == 200 or res.Success)) then
			warn("Gui tin nhan that bai; hay thu lai sau.")
		else
			forceFetchNow = true
		end
	end)
end

local quickIcons20 = {
	"😂", "🔥", "❤️", "👍", "😭", "😎", "🤩", "😡", "🤡", "💯",
	"✨", "🎉", "💔", "🥰", "😮", "😢", "🤝", "🚀", "👑", "🥶"
}

for idx, iconChar in ipairs(quickIcons20) do
	local iconBtn = Instance.new("TextButton")
	iconBtn.Name = "QuickIcon_" .. tostring(idx)
	iconBtn.Parent = QuickEmojiScroll
	iconBtn.LayoutOrder = idx
	iconBtn.BackgroundColor3 = Color3.fromRGB(46, 34, 68)
	iconBtn.BackgroundTransparency = 0.12
	iconBtn.Font = Enum.Font.GothamBold
	iconBtn.Text = iconChar
	iconBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	iconBtn.TextSize = 15
	iconBtn.ZIndex = 24
	Instance.new("UICorner", iconBtn).CornerRadius = UDim.new(0, 7)

	iconBtn.MouseButton1Click:Connect(function()
		QuickEmojiPicker.Visible = false
		sendChatPayload(iconChar)
	end)
end

QuickEmojiBtn.MouseButton1Click:Connect(function()
	ActionSheet.Visible = false
	OnlinePanel.Visible = false
	QuickEmojiPicker.Visible = not QuickEmojiPicker.Visible
end)

local function fetchChatMessagesOnce()
	if not reqFunc then return end
	local seenClearAtStart = clearCycleSignal
	local path = "/messages" .. (lastMsgId > 0 and ("?after=" .. tostring(lastMsgId)) or "")
	local ok, res = chatHttpRequest("GET", path, nil)
	if ok and res and (res.StatusCode == 200 or res.Success) then
		local data = safeDecode(res.Body)
		if type(data) == "table" and data.ok then
			if type(data.messages) == "table" then
				for _, m in ipairs(data.messages) do
					local mid = tonumber(m.id) or 0
					if mid > lastMsgId then
						lastMsgId = mid
						local msgUser = tostring(m.user or m.displayName or "Player")
						local msgText = tostring(m.text or "")
						local isSystemMessage = (msgUser == "Hệ thống" or msgUser == "SYSTEM")
						if seededInitialHistory and seenClearAtStart == clearCycleSignal and not isSystemMessage then
							appendChatLine(msgUser, msgText, m.userId, m.time or m.timestamp or m.createdAt, nil, true)
						end
					end
				end
				seededInitialHistory = true
			end
		end
	end
end

local function clearLocalChatMessages()
	clearCycleSignal += 1
	for _, child in ipairs(MsgScroll:GetChildren()) do
		if child ~= MsgLayout and child ~= MsgPad then
			child:Destroy()
		end
	end
	hasSeenFirstMessage = false
	MsgScroll.Visible = false
	LockedChatNotice.Visible = true
	MsgScroll.CanvasPosition = Vector2.new(0, 0)
end

task.spawn(function()
	while ChatGui and ChatGui.Parent do
		task.wait(1800)
		if ChatGui and ChatGui.Parent then
			clearLocalChatMessages()
		end
	end
end)

local function openChatBox()
	ChatBox.Visible = true
	ChatPill.Visible = false
	forceFetchNow = true
end
local function closeChatBox()
	ChatBox.Visible = false
	OnlinePanel.Visible, ActionSheet.Visible, QuickEmojiPicker.Visible = false, false, false
	ChatPill.Visible = true
end

ChatPill.Activated:Connect(openChatBox)
HideChatBtn.Activated:Connect(closeChatBox)

local function sendCrossChat()
	local rawText = ChatInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if rawText == "" then return end
	ChatInput.Text = ""
	sendChatPayload(rawText)
end

SendChatBtn.MouseButton1Click:Connect(sendCrossChat)
ChatInput.FocusLost:Connect(function(enterPressed) if enterPressed then sendCrossChat() end end)

task.spawn(function()
	if not reqFunc then return end
	local myUser = (LocalPlayer and LocalPlayer.Name) or "Player"
	local myDisplay = (LocalPlayer and LocalPlayer.DisplayName) or myUser
	local myId = (LocalPlayer and LocalPlayer.UserId) or 0
	registerScriptUser(myUser, myDisplay, myId)

	task.spawn(function()
		while ChatGui and ChatGui.Parent do
			pcall(function()
				local okPing, r = chatHttpRequest("POST", "/ping", safeEncode({ user = myUser, displayName = myDisplay, userId = myId, server = CHAT_SERVER_TAG }))
				if okPing and r and r.Body then
					local pData = safeDecode(r.Body)
					if type(pData) == "table" and type(pData.users or pData.activeUsers) == "table" then
						applyOnlineListFromServer(pData.users or pData.activeUsers)
					end
				end
			end)
			task.wait(45)
		end
	end)

	while ChatGui and ChatGui.Parent do
		if ChatBox.Visible or forceFetchNow then
			forceFetchNow = false
			fetchChatMessagesOnce()
			task.wait(1.5)
		else
			task.wait(2)
		end
	end
end)

local RunBtn = Instance.new("TextButton")
RunBtn.Parent = MainFrame
RunBtn.Position = UDim2.new(0, 8, 0, 342)
RunBtn.Size = UDim2.new(1, -16, 0, 24)
RunBtn.BackgroundColor3 = Color3.fromRGB(255, 105, 35)
RunBtn.Font = Enum.Font.GothamBold
RunBtn.Text = "🚀 CHẠY SCRIPT"
RunBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RunBtn.TextSize = 10
RunBtn.ZIndex = 2
Instance.new("UICorner", RunBtn).CornerRadius = UDim.new(1, 0)

RunBtn.MouseButton1Click:Connect(function()
	RunBtn.Text = "⏳ ĐANG TẢI & FIX LAG..."
	task.spawn(ApplyFixLag)

	local hubTitleText = SelectedHub == "Chilli" and "Chilli Hub V14 Max" or (SelectedHub == "Venyx" and "Venyx Hub V14 Max" or "Divine Hub V14 Max")
	local ActiveGui = Instance.new("ScreenGui")
	ActiveGui.Name = "ActiveHubNotification"
	ActiveGui.ResetOnSpawn = false
	attachGui(ActiveGui)

	local NotifFrame = Instance.new("Frame")
	NotifFrame.Parent = ActiveGui
	NotifFrame.AnchorPoint = Vector2.new(0.5, 0)
	NotifFrame.Position = UDim2.new(0.5, 0, 0, 12)
	NotifFrame.Size = UDim2.new(0, 250, 0, 76)
	NotifFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
	NotifFrame.BackgroundTransparency = 0.2
	Instance.new("UICorner", NotifFrame).CornerRadius = UDim.new(1, 0)
	local IslandGradient = Instance.new("UIGradient", NotifFrame)
	IslandGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 29, 48)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(15, 18, 31)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 20, 48))
	})
	IslandGradient.Rotation = 18

	local RainbowStroke = Instance.new("UIStroke", NotifFrame)
	RainbowStroke.Thickness = 2.5
	task.spawn(function()
		local hue = 0
		while RainbowStroke and RainbowStroke.Parent do
			hue = (hue + 0.01) % 1
			RainbowStroke.Color = Color3.fromHSV(hue, 1, 1)
			task.wait(0.04)
		end
	end)
	MakeDraggable(NotifFrame)

	local IconContainer = Instance.new("Frame", NotifFrame)
	IconContainer.Position = UDim2.new(0, 7, 0.5, -19)
	IconContainer.Size = UDim2.new(0, 38, 0, 38)
	IconContainer.BackgroundTransparency = 1
	local IconImage = Instance.new("ImageLabel", IconContainer)
	IconImage.Size = UDim2.new(1, 0, 1, 0)
	IconImage.BackgroundTransparency = 1
	IconImage.Image = CUSTOM_ICON_ASSET
	IconImage.ScaleType = Enum.ScaleType.Crop
	Instance.new("UICorner", IconImage).CornerRadius = UDim.new(1, 0)

	local NotifTitle = Instance.new("TextLabel", NotifFrame)
	NotifTitle.Position = UDim2.new(0, 52, 0, 4)
	NotifTitle.Size = UDim2.new(1, -89, 0, 16)
	NotifTitle.BackgroundTransparency = 1
	NotifTitle.Font = Enum.Font.GothamBold
	NotifTitle.Text = hubTitleText
	NotifTitle.TextColor3 = Color3.fromRGB(255, 190, 120)
	NotifTitle.TextSize = 9
	NotifTitle.TextXAlignment = Enum.TextXAlignment.Left

	local NotifSub = Instance.new("TextLabel", NotifFrame)
	NotifSub.Position = UDim2.new(0, 52, 0, 21)
	NotifSub.Size = UDim2.new(1, -89, 0, 14)
	NotifSub.BackgroundTransparency = 1
	NotifSub.Font = Enum.Font.GothamBold
	NotifSub.Text = "Tác giả: Miyano"
	NotifSub.TextColor3 = Color3.fromRGB(170, 195, 255)
	NotifSub.TextSize = 9
	NotifSub.TextXAlignment = Enum.TextXAlignment.Left

	local NotifDetail = Instance.new("TextLabel", NotifFrame)
	NotifDetail.Position = UDim2.new(0, 52, 0, 36)
	NotifDetail.Size = UDim2.new(1, -89, 0, 12)
	NotifDetail.BackgroundTransparency = 1
	NotifDetail.Font = Enum.Font.GothamMedium
	NotifDetail.Text = "discord.gg/uqhEpzXy9q"
	NotifDetail.TextColor3 = Color3.fromRGB(160, 170, 255)
	NotifDetail.TextSize = 8
	NotifDetail.TextXAlignment = Enum.TextXAlignment.Left

	local FpsLabel = Instance.new("TextLabel", NotifFrame)
	FpsLabel.Name = "LiveFPS"
	FpsLabel.Position = UDim2.new(0, 52, 0, 53)
	FpsLabel.Size = UDim2.new(1, -89, 0, 12)
	FpsLabel.BackgroundTransparency = 1
	FpsLabel.Font = Enum.Font.GothamBold
	FpsLabel.Text = "FPS: --"
	FpsLabel.TextColor3 = Color3.fromRGB(110, 235, 150)
	FpsLabel.TextSize = 8
	FpsLabel.TextXAlignment = Enum.TextXAlignment.Left
	local fpsRunService = game:GetService("RunService")
	local fpsFrames, fpsElapsed = 0, 0
	fpsRunService.RenderStepped:Connect(function(dt)
		fpsFrames = fpsFrames + 1
		fpsElapsed = fpsElapsed + dt
		if fpsElapsed >= 0.5 then
			local measuredFPS = math.floor(fpsFrames / fpsElapsed + 0.5)
			if FpsLabel and FpsLabel.Parent then FpsLabel.Text = "FPS: " .. tostring(measuredFPS) end
			fpsFrames, fpsElapsed = 0, 0
		end
	end)

	local ClickBtn = Instance.new("TextButton", NotifFrame)
	ClickBtn.Position = UDim2.new(0, 52, 0, 0)
	ClickBtn.Size = UDim2.new(1, -89, 1, 0)
	ClickBtn.BackgroundTransparency = 1
	ClickBtn.Text = ""
	ClickBtn.MouseButton1Click:Connect(function()
		if setclipboard then pcall(setclipboard, DISCORD_LINK) end
		NotifTitle.Text = "✓ ĐÃ SAO CHÉP LINK!"
		task.wait(1.5)
		NotifTitle.Text = hubTitleText
	end)

	local MinimizeText = Instance.new("TextLabel", NotifFrame)
	MinimizeText.Position = UDim2.new(0, 12, 0, 0)
	MinimizeText.Size = UDim2.new(1, -44, 1, 0)
	MinimizeText.BackgroundTransparency = 1
	MinimizeText.Font = Enum.Font.GothamBold
	MinimizeText.Text = hubTitleText
	MinimizeText.TextColor3 = Color3.fromRGB(255, 120, 120)
	MinimizeText.TextSize = 9
	MinimizeText.TextXAlignment = Enum.TextXAlignment.Left
	MinimizeText.Visible = false

	local ToggleBtn = Instance.new("TextButton", NotifFrame)
	ToggleBtn.Position = UDim2.new(1, -32, 0.5, -14)
	ToggleBtn.Size = UDim2.new(0, 26, 0, 26)
	ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
	ToggleBtn.Font = Enum.Font.GothamBold
	ToggleBtn.Text = "▲"
	ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ToggleBtn.TextSize = 11
	Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)

	local isMinimized = false
	ToggleBtn.MouseButton1Click:Connect(function()
		isMinimized = not isMinimized
		if isMinimized then
			ToggleBtn.Text = "▼"
			TweenService:Create(NotifFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 160, 0, 32)}):Play()
			NotifTitle.Visible, NotifSub.Visible, NotifDetail.Visible, FpsLabel.Visible, IconContainer.Visible, MinimizeText.Visible = false, false, false, false, false, true
		else
			ToggleBtn.Text = "▲"
			TweenService:Create(NotifFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 250, 0, 76)}):Play()
			MinimizeText.Visible = false
			task.wait(0.1)
			NotifTitle.Visible, NotifSub.Visible, NotifDetail.Visible, FpsLabel.Visible, IconContainer.Visible = true, true, true, true, true
		end
	end)

	local hubForTeleport = SelectedHub
	local hubTitles = {
		Chilli = "Chilli Hub V14 Max",
		Venyx = "Venyx Hub V14 Max",
		Divine = "Divine Hub V14 Max"
	}
	local restoreTitle = hubTitles[hubForTeleport] or hubTitles.Chilli
	local restoreBody = string.format([=[
		local function restoreOriginalIsland()
			local Players = game:GetService("Players")
			local CoreGui = game:GetService("CoreGui")
			local UserInputService = game:GetService("UserInputService")
			local TweenService = game:GetService("TweenService")
			local player = Players.LocalPlayer
			local old = CoreGui:FindFirstChild("ActiveHubNotification")
			if old then old:Destroy() end
			local gui = Instance.new("ScreenGui")
			gui.Name = "ActiveHubNotification"
			gui.ResetOnSpawn = false
			local attached = pcall(function() gui.Parent = CoreGui end)
			if not attached or not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end

			local NotifFrame = Instance.new("Frame")
			NotifFrame.Parent = gui
			NotifFrame.AnchorPoint = Vector2.new(0.5, 0)
			NotifFrame.Position = UDim2.new(0.5, 0, 0, 12)
			NotifFrame.Size = UDim2.new(0, 250, 0, 76)
			NotifFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
			NotifFrame.BackgroundTransparency = 0.2
			Instance.new("UICorner", NotifFrame).CornerRadius = UDim.new(1, 0)
			local IslandGradient = Instance.new("UIGradient", NotifFrame)
			IslandGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 29, 48)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(15, 18, 31)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 20, 48))
			})
			IslandGradient.Rotation = 18

			local RainbowStroke = Instance.new("UIStroke", NotifFrame)
			RainbowStroke.Thickness = 2.5
			task.spawn(function()
				local hue = 0
				while RainbowStroke and RainbowStroke.Parent do
					hue = (hue + 0.01) %% 1
					RainbowStroke.Color = Color3.fromHSV(hue, 1, 1)
					task.wait(0.04)
				end
			end)

			local dragging, dragInput, dragStart, startPos
			NotifFrame.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true; dragStart = input.Position; startPos = NotifFrame.Position
					input.Changed:Connect(function()
						if input.UserInputState == Enum.UserInputState.End then dragging = false end
					end)
				end
			end)
			NotifFrame.InputChanged:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and input == dragInput then
					local delta = input.Position - dragStart
					NotifFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
				end
			end)

			local IconContainer = Instance.new("Frame", NotifFrame)
			IconContainer.Position = UDim2.new(0, 7, 0.5, -19)
			IconContainer.Size = UDim2.new(0, 38, 0, 38)
			IconContainer.BackgroundTransparency = 1
			local IconImage = Instance.new("ImageLabel", IconContainer)
			IconImage.Size = UDim2.new(1, 0, 1, 0)
			IconImage.BackgroundTransparency = 1
			IconImage.Image = CUSTOM_ICON_ASSET
			IconImage.ScaleType = Enum.ScaleType.Crop
			Instance.new("UICorner", IconImage).CornerRadius = UDim.new(1, 0)

			local NotifTitle = Instance.new("TextLabel", NotifFrame)
			NotifTitle.Position = UDim2.new(0, 52, 0, 4)
			NotifTitle.Size = UDim2.new(1, -89, 0, 16)
			NotifTitle.BackgroundTransparency = 1
			NotifTitle.Font = Enum.Font.GothamBold
			NotifTitle.Text = "%s"
			NotifTitle.TextColor3 = Color3.fromRGB(255, 190, 120)
			NotifTitle.TextSize = 9
			NotifTitle.TextXAlignment = Enum.TextXAlignment.Left

			local NotifSub = Instance.new("TextLabel", NotifFrame)
			NotifSub.Position = UDim2.new(0, 52, 0, 21)
			NotifSub.Size = UDim2.new(1, -89, 0, 14)
			NotifSub.BackgroundTransparency = 1
			NotifSub.Font = Enum.Font.GothamBold
			NotifSub.Text = "Tác giả: Miyano"
			NotifSub.TextColor3 = Color3.fromRGB(170, 195, 255)
			NotifSub.TextSize = 9
			NotifSub.TextXAlignment = Enum.TextXAlignment.Left

			local NotifDetail = Instance.new("TextLabel", NotifFrame)
			NotifDetail.Position = UDim2.new(0, 52, 0, 36)
			NotifDetail.Size = UDim2.new(1, -89, 0, 12)
			NotifDetail.BackgroundTransparency = 1
			NotifDetail.Font = Enum.Font.GothamMedium
			NotifDetail.Text = "discord.gg/uqhEpzXy9q"
			NotifDetail.TextColor3 = Color3.fromRGB(160, 170, 255)
			NotifDetail.TextSize = 8
			NotifDetail.TextXAlignment = Enum.TextXAlignment.Left

			local FpsLabel = Instance.new("TextLabel", NotifFrame)
			FpsLabel.Name = "LiveFPS"
			FpsLabel.Position = UDim2.new(0, 52, 0, 53)
			FpsLabel.Size = UDim2.new(1, -89, 0, 12)
			FpsLabel.BackgroundTransparency = 1
			FpsLabel.Font = Enum.Font.GothamBold
			FpsLabel.Text = "FPS: --"
			FpsLabel.TextColor3 = Color3.fromRGB(110, 235, 150)
			FpsLabel.TextSize = 8
			FpsLabel.TextXAlignment = Enum.TextXAlignment.Left
			local fpsRunService = game:GetService("RunService")
			local fpsFrames, fpsElapsed = 0, 0
			fpsRunService.RenderStepped:Connect(function(dt)
				fpsFrames = fpsFrames + 1
				fpsElapsed = fpsElapsed + dt
				if fpsElapsed >= 0.5 then
					local measuredFPS = math.floor(fpsFrames / fpsElapsed + 0.5)
					if FpsLabel and FpsLabel.Parent then FpsLabel.Text = "FPS: " .. tostring(measuredFPS) end
					fpsFrames, fpsElapsed = 0, 0
				end
			end)

			local ClickBtn = Instance.new("TextButton", NotifFrame)
			ClickBtn.Position = UDim2.new(0, 52, 0, 0)
			ClickBtn.Size = UDim2.new(1, -89, 1, 0)
			ClickBtn.BackgroundTransparency = 1
			ClickBtn.Text = ""
			ClickBtn.MouseButton1Click:Connect(function()
				if setclipboard then pcall(setclipboard, "discord.gg/uqhEpzXy9q") end
				NotifTitle.Text = "✓ ĐÃ SAO CHÉP LINK!"
				task.wait(1.5)
				NotifTitle.Text = "%s"
			end)

			local MinimizeText = Instance.new("TextLabel", NotifFrame)
			MinimizeText.Position = UDim2.new(0, 12, 0, 0)
			MinimizeText.Size = UDim2.new(1, -44, 1, 0)
			MinimizeText.BackgroundTransparency = 1
			MinimizeText.Font = Enum.Font.GothamBold
			MinimizeText.Text = "%s"
			MinimizeText.TextColor3 = Color3.fromRGB(255, 120, 120)
			MinimizeText.TextSize = 9
			MinimizeText.TextXAlignment = Enum.TextXAlignment.Left
			MinimizeText.Visible = false

			local ToggleBtn = Instance.new("TextButton", NotifFrame)
			ToggleBtn.Position = UDim2.new(1, -32, 0.5, -14)
			ToggleBtn.Size = UDim2.new(0, 26, 0, 26)
			ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
			ToggleBtn.Font = Enum.Font.GothamBold
			ToggleBtn.Text = "▲"
			ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			ToggleBtn.TextSize = 11
			Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)
			local isMinimized = false
			ToggleBtn.MouseButton1Click:Connect(function()
				isMinimized = not isMinimized
				if isMinimized then
					ToggleBtn.Text = "▼"
					TweenService:Create(NotifFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 160, 0, 32)}):Play()
					NotifTitle.Visible, NotifSub.Visible, NotifDetail.Visible, FpsLabel.Visible, IconContainer.Visible, MinimizeText.Visible = false, false, false, false, false, true
				else
					ToggleBtn.Text = "▲"
					TweenService:Create(NotifFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 250, 0, 76)}):Play()
					MinimizeText.Visible = false
					task.wait(0.1)
					NotifTitle.Visible, NotifSub.Visible, NotifDetail.Visible, FpsLabel.Visible, IconContainer.Visible = true, true, true, true, true
				end
			end)
		end
		pcall(restoreOriginalIsland)
	]=], restoreTitle, restoreTitle, restoreTitle)

	local escapedRestoreBody = restoreBody:gsub("%%", "%%%%")
	local restoreTemplate = 'local restoreCode = %q\n' ..
		'local queueTeleport = (queue_on_teleport) or (queueonteleport)\n' ..
		'local player = game:GetService("Players").LocalPlayer\n' ..
		'local queued = false\n' ..
		'if type(queueTeleport) == "function" and player then player.OnTeleport:Connect(function(state) if not queued and (state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress) then queued = true; pcall(queueTeleport, restoreCode) end end) end\n' ..
		escapedRestoreBody
	local restoreCode = restoreTemplate:format(restoreTemplate)

	local queueTeleport = (queue_on_teleport) or (queueonteleport)
	local teleportQueued = false
	if type(queueTeleport) == "function" and LocalPlayer then
		LocalPlayer.OnTeleport:Connect(function(teleportState)
			if teleportQueued then return end
			local started = teleportState == Enum.TeleportState.Started
				or teleportState == Enum.TeleportState.InProgress
			if started then
				teleportQueued = true
				local queued, queueErr = pcall(queueTeleport, restoreCode)
				if not queued then
					warn("Khong the xep hang khoi phuc thanh noi: " .. tostring(queueErr))
					teleportQueued = false
				end
			end
		end)
	else
		warn("Executor khong cung cap queue_on_teleport; thanh noi khong the tu khoi phuc sau Teleport.")
	end

	local targetCode = SCRIPTS[SelectedHub]
	local selectedName = SelectedHub
	task.spawn(function()
		local ok, loadErr = pcall(function()
			assert(type(loadstring) == "function", "Executor khong ho tro loadstring")
			local func, compileErr = loadstring(targetCode)
			assert(type(func) == "function", tostring(compileErr or "Khong bien dich duoc script"))
			func()
		end)
		if not ok then
			warn("Loi khi tai " .. tostring(selectedName) .. ": " .. tostring(loadErr))
			pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = "Hirose Hub",
					Text = "Khong the tai " .. tostring(selectedName) .. ". Kiem tra mang/executor.",
					Duration = 5
				})
			end)
		end
	end)

	task.wait(0.5)
	ScreenGui:Destroy()
end)
