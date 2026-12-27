-- =====================================================================
-- THROW YOUR FRISBEE — ULTRA-LOW-POWER AFK & AUTO-REJOIN (v1.0)
-- Author: 9icon | PC (Windows 11) + Android OLED Safe | Zero-Overhead UI
-- =====================================================================
local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__CsFrisbeeAfkCleanup then
	pcall(ENV.__CsFrisbeeAfkCleanup)
end
if _G ~= ENV and _G.__CsFrisbeeAfkCleanup then
	pcall(_G.__CsFrisbeeAfkCleanup)
	_G.__CsFrisbeeAfkCleanup = nil
end

-- Optional: if you host this script on GitHub and want auto-requeue after server rejoin even without autoexec,
-- put your raw URL here (leave "" if you use autoexec or manual load).
local AUTO_REQUEUE_URL = ""
local DEFAULT_PLACE_ID = 133419349741043

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local SoundService = game:GetService("SoundService")

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

if not game:IsLoaded() then
	pcall(function() game.Loaded:Wait() end)
end

local localPlayer = Players.LocalPlayer
while not localPlayer do
	pcall(function() Players:GetPropertyChangedSignal("LocalPlayer"):Wait() end)
	localPlayer = Players.LocalPlayer
	if not localPlayer then task.wait(0.1) end
end
pcall(function() localPlayer:WaitForChild("PlayerGui", 12) end)

local TARGET_PLACE_ID = (game.PlaceId and game.PlaceId > 0) and game.PlaceId or DEFAULT_PLACE_ID
local GUI_NAME = "CsFrisbeeAfkHud"
local DATA_DIR = "CsFrisbeeAfk"
local CFG_FILE = DATA_DIR .. "/config.json"

-- === CONFIG & STATE ===
local Config = {
	afkFps = 3,              -- 3 FPS default (cycle: 2 / 3 / 5 / 10 / 30)
	renderOff = true,        -- Disable 3D rendering & show pure OLED black overlay
	nightMode = false,       -- Ultra-dim pitch black screen (single tiny corner tap dot)
	stripWorld = true,       -- Strip textures, particles, shadows, lights & mute audio
	autoRejoin = true,       -- Auto-rejoin on kick / 277 / 267 / 279 / server shutdown
	tgEnabled = false,
	tgBotToken = "",
	tgChatId = "",
	tgReportMin = 0,         -- 0 = Off (only disconnect alerts, completely silent at night!)
}

local State = {
	unloaded = false,
	connections = {},
	sessionStart = os.time(),
	rejoinTriggered = false,
	worldStripped = false,
	origMasterVol = nil,
	lastTgReportAt = os.clock(),
	tgPanelOpen = false,
}

local function addConn(c)
	if c then table.insert(State.connections, c) end
	return c
end

-- === CONFIG PERSISTENCE (+ AUTO-INHERIT TELEGRAM TOKEN/CHATID FROM CsRtdPublic IF PRESENT) ===
local function ensureDir(path)
	if not (isfolder and makefolder) then return false end
	local ok, ex = pcall(isfolder, path)
	if ok and not ex then pcall(makefolder, path) end
	return true
end

local function saveConfig()
	if not (writefile and ensureDir(DATA_DIR)) then return false end
	local okE, enc = pcall(function() return HttpService:JSONEncode(Config) end)
	if okE and enc then
		return pcall(writefile, CFG_FILE, enc)
	end
	return false
end

local function tryInheritRtdTelegram()
	if not (listfiles and readfile and isfile) then return end
	local okL, files = pcall(listfiles, "CsRtdPublic/configs")
	if not (okL and type(files) == "table") then return end
	for _, p in ipairs(files) do
		local okR, raw = pcall(readfile, p)
		if okR and type(raw) == "string" and raw ~= "" then
			local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if okD and type(dec) == "table" then
				local d = type(dec.data) == "table" and dec.data or dec
				local tok = tostring(d.tgBotToken or ""):gsub("%s+", "")
				local cid = tostring(d.tgChatId or ""):gsub("%s+", "")
				if tok ~= "" and cid ~= "" then
					Config.tgBotToken = tok
					Config.tgChatId = cid
					Config.tgEnabled = true
					saveConfig()
					return
				end
			end
		end
	end
end

local function loadConfig()
	local loadedOwn = false
	if isfile and readfile then
		local okE, ex = pcall(isfile, CFG_FILE)
		if okE and ex then
			local okR, raw = pcall(readfile, CFG_FILE)
			if okR and type(raw) == "string" and raw ~= "" then
				local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if okD and type(dec) == "table" then
					loadedOwn = true
					for k, v in pairs(dec) do
						if Config[k] ~= nil and type(v) == type(Config[k]) then
							Config[k] = v
						end
					end
				end
			end
		end
	end
	if not loadedOwn then
		tryInheritRtdTelegram()
	end
end
loadConfig()

-- === POWER & MEMORY OPTIMIZER ===
local function applyFpsCap(fps)
	local n = math.clamp(math.floor(tonumber(fps) or 3), 1, 240)
	local fn = setfpscap or fpscap or set_fps_cap
	if type(fn) == "function" then
		pcall(fn, n)
	end
end

local function applyRenderState(disable3d)
	Config.renderOff = disable3d == true
	pcall(function()
		RunService:Set3dRenderingEnabled(not Config.renderOff)
	end)
	if Config.renderOff then
		applyFpsCap(Config.afkFps)
	else
		-- Bump FPS back to 30 when viewing the game so Leaderboard / Discord linking feels smooth
		applyFpsCap(30)
	end
end

local function muteAudio(enableMute)
	pcall(function()
		local ugs = UserSettings():GetService("UserGameSettings")
		if enableMute then
			if State.origMasterVol == nil then State.origMasterVol = ugs.MasterVolume end
			ugs.MasterVolume = 0
		elseif State.origMasterVol ~= nil then
			ugs.MasterVolume = State.origMasterVol
			State.origMasterVol = nil
		end
	end)
	if enableMute then
		pcall(function()
			for _, d in ipairs(SoundService:GetDescendants()) do
				if d:IsA("SoundGroup") or d:IsA("Sound") then
					d.Volume = 0
				end
			end
		end)
	end
end

local function stripWorldForAfk()
	if State.worldStripped or State.unloaded then return end
	State.worldStripped = true
	task.spawn(function()
		-- 1. Lowest engine graphics & zero shadows / post-effects
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 9e9
			Lighting.Brightness = 0
			for _, ch in ipairs(Lighting:GetChildren()) do
				if ch:IsA("PostEffect") or ch:IsA("Atmosphere") or ch:IsA("Clouds") then
					if ch:IsA("PostEffect") then ch.Enabled = false
					else pcall(function() ch:Destroy() end) end
				end
			end
		end)
		pcall(function()
			local t = Workspace.Terrain
			if t then
				t.WaterWaveSize = 0
				t.WaterWaveSpeed = 0
				t.WaterReflectance = 0
				t.WaterTransparency = 0
				pcall(function() sethiddenproperty(t, "Decoration", false) end)
			end
		end)
		muteAudio(true)

		-- 2. Chunked Workspace cleanup (keeps floors & LocalPlayer safe, strips GPU/VRAM waste!)
		local myChar = localPlayer and localPlayer.Character
		local count = 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if State.unloaded then return end
			count = count + 1
			if count % 350 == 0 then task.wait() end
			if not (myChar and d:IsDescendantOf(myChar)) then
				if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire")
					or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Highlight") then
					pcall(function() d.Enabled = false end)
				elseif d:IsA("Light") then
					pcall(function() d.Enabled = false end)
				elseif d:IsA("Decal") or d:IsA("Texture") then
					pcall(function() d.Transparency = 1 end)
				elseif d:IsA("SurfaceAppearance") then
					pcall(function() d:Destroy() end)
				elseif d:IsA("Sound") then
					pcall(function() d.Volume = 0 d:Stop() end)
				elseif d:IsA("BasePart") then
					pcall(function()
						d.CastShadow = false
						d.Reflectance = 0
						if d.Material ~= Enum.Material.Plastic and d.Material ~= Enum.Material.SmoothPlastic then
							d.Material = Enum.Material.SmoothPlastic
						end
					end)
				end
			end
		end
	end)
end

-- === TELEGRAM HELPER (LIGHTWEIGHT, SILENT-SAFE) ===
local function getHttpFn()
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if type(http) == "table" and type(http.request) == "function" then return http.request end
	if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
	if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
	return nil
end

local function sendTelegram(text, isAlert, bypassEnable)
	if not bypassEnable and not Config.tgEnabled then return false, "Off" end
	local tok = tostring(Config.tgBotToken or ""):gsub("%s+", "")
	local cid = tostring(Config.tgChatId or ""):gsub("%s+", "")
	if tok == "" or cid == "" then return false, "No Token/ChatID" end
	local reqFn = getHttpFn()
	if not reqFn then return false, "No HTTP" end
	local body = HttpService:JSONEncode({
		chat_id = cid,
		text = tostring(text or ""),
		disable_notification = (not isAlert),
	})
	local ok, resp = pcall(reqFn, {
		Url = "https://api.telegram.org/bot" .. tok .. "/sendMessage",
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = body,
	})
	if not ok then return false, tostring(resp) end
	local code = type(resp) == "table" and (resp.StatusCode or resp.Status) or 0
	return (code == 200 or code == 0), (code == 200 or code == 0) and "OK" or ("HTTP " .. tostring(code))
end

local function formatDuration(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	return string.format("%dh %02dm", h, m)
end

local function readLivePlaytime()
	if not localPlayer then return "—" end
	local ls = localPlayer:FindFirstChild("leaderstats")
	if ls then
		for _, ch in ipairs(ls:GetChildren()) do
			if ch:IsA("ValueBase") then
				local l = string.lower(ch.Name)
				if l:find("time", 1, true) or l:find("play", 1, true) then
					local v = ch.Value
					if type(v) == "number" then return formatDuration(v) end
					return tostring(v)
				end
			end
		end
	end
	local okA, attrs = pcall(function() return localPlayer:GetAttributes() end)
	if okA and type(attrs) == "table" then
		for k, v in pairs(attrs) do
			local l = string.lower(tostring(k))
			if l:find("playtime", 1, true) or l == "timeplayed" or l == "totaltime" then
				if type(v) == "number" then return formatDuration(v) end
				return tostring(v)
			end
		end
	end
	return "—"
end

local function getRamMb()
	local ok, mb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
	if ok and type(mb) == "number" then return math.floor(mb + 0.5) end
	return 0
end

-- === ANTI-AFK (EVENT + 10-MIN SAFETY HEARTBEAT) ===
local function pulseAntiAfk()
	if State.unloaded or not VirtualUser then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end

addConn(localPlayer.Idled:Connect(function()
	pulseAntiAfk()
end))

-- === AUTO-REJOIN ON KICK / DISCONNECT (IGNORES MANUAL LEAVE!) ===
local function queueSelfOnTeleport()
	if AUTO_REQUEUE_URL == "" then return end
	local qFn = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if type(qFn) == "function" then
		pcall(qFn, string.format('loadstring(game:HttpGet("%s?t=" .. os.time()))()', AUTO_REQUEUE_URL))
	end
end

local function handleDisconnect(errMsg)
	if State.unloaded or State.rejoinTriggered then return end
	local clean = tostring(errMsg or "Disconnected"):gsub("[\r\n]+", " ")
	if string.lower(clean):find("disconnectclientinitiated", 1, true) then return end
	State.rejoinTriggered = true

	local elapsed = formatDuration(os.time() - State.sessionStart)
	if Config.tgEnabled then
		pcall(sendTelegram, string.format("🚨 Frisbee AFK (%s) — ВЫЛЕТ / КИК!\nПричина: %s\n⏱ Сессия: %s | Playtime: %s\n%s",
			localPlayer.Name, clean, elapsed, readLivePlaytime(),
			Config.autoRejoin and "🔄 Пробую Auto-Rejoin..." or "Auto-Rejoin выключен."), true, false)
	end

	if not Config.autoRejoin then return end
	queueSelfOnTeleport()
	task.spawn(function()
		task.wait(4.5)
		for _ = 1, 10 do
			if State.unloaded then break end
			local ok = pcall(function()
				TeleportService:Teleport(TARGET_PLACE_ID, localPlayer)
			end)
			task.wait(ok and 12.0 or 8.0)
		end
	end)
end

pcall(function()
	addConn(GuiService.ErrorMessageChanged:Connect(function()
		if State.unloaded then return end
		local ok, msg = pcall(function() return GuiService:GetErrorMessage() end)
		if ok and type(msg) == "string" and msg ~= "" then
			handleDisconnect(msg)
		end
	end))
end)

task.spawn(function()
	pcall(function()
		local pgPrompt = CoreGui:FindFirstChild("RobloxPromptGui") or CoreGui:WaitForChild("RobloxPromptGui", 10)
		local overlay = pgPrompt and (pgPrompt:FindFirstChild("promptOverlay") or pgPrompt:WaitForChild("promptOverlay", 10))
		if overlay and not State.unloaded then
			addConn(overlay.ChildAdded:Connect(function(ch)
				if State.unloaded or not ch or ch.Name ~= "ErrorPrompt" then return end
				task.delay(0.35, function()
					local txt = "ErrorPrompt"
					for _, d in ipairs(ch:GetDescendants()) do
						if d:IsA("TextLabel") and d.Name == "ErrorMessage" and d.Text ~= "" then
							txt = d.Text
							break
						end
					end
					handleDisconnect(txt)
				end)
			end))
		end
	end)
end)

-- === FEATHERWEIGHT OLED BLACK OVERLAY GUI (PC + ANDROID TOUCH FRIENDLY, ZERO RENDERSTEPPED!) ===
local function attachGui(targetGui)
	local targets = {}
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then table.insert(targets, hui) end
	end
	table.insert(targets, CoreGui)
	local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then table.insert(targets, pg) end
	for _, parent in ipairs(targets) do
		local old = parent:FindFirstChild(GUI_NAME)
		if old and old ~= targetGui then pcall(function() old:Destroy() end) end
		local ok = pcall(function() targetGui.Parent = parent end)
		if ok and targetGui.Parent == parent then return parent end
	end
	return nil
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
attachGui(gui)

-- Pure #000000 OLED Black Backdrop (turns off AMOLED pixels completely -> zero heat!)
local blackBg = Instance.new("Frame")
blackBg.Name = "OledBlack"
blackBg.Size = UDim2.fromScale(1, 1)
blackBg.BackgroundColor3 = Color3.new(0, 0, 0)
blackBg.BorderSizePixel = 0
blackBg.ZIndex = 1
blackBg.Parent = gui

-- Dim status text (barely visible so it never lights up a dark room)
local lblInfo = Instance.new("TextLabel")
lblInfo.Size = UDim2.new(1, -24, 0, 72)
lblInfo.AnchorPoint = Vector2.new(0.5, 0.5)
lblInfo.Position = UDim2.new(0.5, 0, 0.44, 0)
lblInfo.BackgroundTransparency = 1
lblInfo.Font = Enum.Font.Code
lblInfo.TextSize = 15
lblInfo.TextColor3 = Color3.fromRGB(78, 84, 92)
lblInfo.TextWrapped = true
lblInfo.ZIndex = 5
lblInfo.Parent = blackBg

-- Compact dim button bar (works cleanly in both 3D OFF and 3D ON modes!)
local bar = Instance.new("Frame")
bar.Name = "ControlBar"
bar.Size = UDim2.new(1, -16, 0, 36)
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 14)
bar.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
bar.BackgroundTransparency = 0.2
bar.BorderSizePixel = 0
bar.ZIndex = 20
bar.Parent = gui
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 7)
local barMax = Instance.new("UISizeConstraint", bar)
barMax.MaxSize = Vector2.new(470, 36)

local barLayout = Instance.new("UIListLayout", bar)
barLayout.FillDirection = Enum.FillDirection.Horizontal
barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
barLayout.VerticalAlignment = Enum.VerticalAlignment.Center
barLayout.Padding = UDim.new(0, 5)

local function mkBtn(txt, scaleW)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(scaleW, -5, 0, 28)
	b.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(165, 175, 188)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.ZIndex = 21
	b.Parent = bar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local btn3d    = mkBtn("3D: OFF", 0.16)
local btnFps   = mkBtn("FPS: 3",  0.14)
local btnNight = mkBtn("NIGHT",   0.14)
local btnStrip = mkBtn("STRIP",   0.14)
local btnRej   = mkBtn("REJ: ON", 0.16)
local btnTg    = mkBtn("TG",      0.11)
local btnExit  = mkBtn("EXIT",    0.13)

-- Pitch-black Night-Mode wake tap button (invisible corner touch/click target)
local nightWake = Instance.new("TextButton")
nightWake.Name = "NightWake"
nightWake.Size = UDim2.fromOffset(64, 64)
nightWake.AnchorPoint = Vector2.new(1, 0)
nightWake.Position = UDim2.new(1, -6, 0, 6)
nightWake.BackgroundTransparency = 1
nightWake.Text = "•"
nightWake.TextColor3 = Color3.fromRGB(28, 30, 34)
nightWake.Font = Enum.Font.GothamBold
nightWake.TextSize = 18
nightWake.Visible = false
nightWake.ZIndex = 30
nightWake.Parent = gui

-- Inline Mini Telegram Drawer (only visible when TG button is clicked)
local tgBox = Instance.new("Frame")
tgBox.Size = UDim2.fromOffset(330, 178)
tgBox.AnchorPoint = Vector2.new(0.5, 0)
tgBox.Position = UDim2.new(0.5, 0, 0, 56)
tgBox.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
tgBox.BorderSizePixel = 0
tgBox.Visible = false
tgBox.ZIndex = 25
tgBox.Parent = gui
Instance.new("UICorner", tgBox).CornerRadius = UDim.new(0, 8)
local tgStroke = Instance.new("UIStroke", tgBox)
tgStroke.Color = Color3.fromRGB(55, 62, 74)
tgStroke.Thickness = 1

local function mkInput(ph, y, val)
	local tb = Instance.new("TextBox")
	tb.Size = UDim2.new(1, -20, 0, 28)
	tb.Position = UDim2.fromOffset(10, y)
	tb.BackgroundColor3 = Color3.fromRGB(22, 25, 32)
	tb.BorderSizePixel = 0
	tb.Text = tostring(val or "")
	tb.PlaceholderText = ph
	tb.PlaceholderColor3 = Color3.fromRGB(95, 102, 115)
	tb.TextColor3 = Color3.fromRGB(220, 226, 235)
	tb.Font = Enum.Font.Code
	tb.TextSize = 11
	tb.ClearTextOnFocus = false
	tb.TextXAlignment = Enum.TextXAlignment.Left
	tb.ZIndex = 26
	tb.Parent = tgBox
	Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 5)
	return tb
end

local inpTok = mkInput("Bot Token (123456:AAH...)", 10, Config.tgBotToken)
local inpCid = mkInput("Chat ID (123456789)", 44, Config.tgChatId)

local function mkTgBtn(txt, x, y, w)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 28)
	b.Position = UDim2.fromOffset(x, y)
	b.BackgroundColor3 = Color3.fromRGB(32, 38, 48)
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(210, 220, 232)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.ZIndex = 26
	b.Parent = tgBox
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local btnTgEn   = mkTgBtn("TG: OFF", 10, 80, 96)
local btnTgRep  = mkTgBtn("REP: OFF", 114, 80, 100)
local btnTgTest = mkTgBtn("TEST", 222, 80, 98)
local btnTgSave = mkTgBtn("SAVE & CLOSE", 10, 116, 310)

local lblTgStat = Instance.new("TextLabel")
lblTgStat.Size = UDim2.new(1, -20, 0, 20)
lblTgStat.Position = UDim2.fromOffset(10, 150)
lblTgStat.BackgroundTransparency = 1
lblTgStat.Font = Enum.Font.Gotham
lblTgStat.TextSize = 11
lblTgStat.TextColor3 = Color3.fromRGB(130, 170, 200)
lblTgStat.Text = ""
lblTgStat.ZIndex = 26
lblTgStat.Parent = tgBox

local function refreshUi()
	blackBg.Visible = Config.renderOff or Config.nightMode
	lblInfo.Visible = (not Config.nightMode) and Config.renderOff
	bar.Visible = not Config.nightMode
	nightWake.Visible = Config.nightMode
	tgBox.Visible = State.tgPanelOpen and (not Config.nightMode)

	btn3d.Text = Config.renderOff and "3D: OFF" or "3D: ON"
	btn3d.TextColor3 = Config.renderOff and Color3.fromRGB(110, 210, 145) or Color3.fromRGB(235, 195, 105)
	btnFps.Text = "FPS: " .. tostring(Config.afkFps)
	btnRej.Text = Config.autoRejoin and "REJ: ON" or "REJ: OFF"
	btnTg.TextColor3 = Config.tgEnabled and Color3.fromRGB(110, 210, 145) or Color3.fromRGB(165, 175, 188)
	btnTgEn.Text = Config.tgEnabled and "TG: ON" or "TG: OFF"
	btnTgRep.Text = (Config.tgReportMin or 0) > 0 and ("REP: " .. tostring(Config.tgReportMin) .. "m") or "REP: OFF"

	local elapsed = formatDuration(os.time() - State.sessionStart)
	local ram = getRamMb()
	lblInfo.Text = string.format(
		"FRISBEE AFK v1.0  |  %s\nSession: %s  |  Playtime: %s  |  RAM: %d MB\n3D: %s  |  FPS: %d  |  Auto-Rejoin: %s  |  TG: %s",
		localPlayer.Name, elapsed, readLivePlaytime(), ram,
		Config.renderOff and "OFF" or "ON", Config.renderOff and Config.afkFps or 30,
		Config.autoRejoin and "ON" or "OFF", Config.tgEnabled and "ON" or "OFF"
	)
end

-- === BUTTON HANDLERS ===
local FPS_CYCLE = { 2, 3, 5, 10, 30 }
local REP_CYCLE = { 0, 30, 60, 120 }

addConn(btn3d.MouseButton1Click:Connect(function()
	applyRenderState(not Config.renderOff)
	saveConfig()
	refreshUi()
end))

addConn(btnFps.MouseButton1Click:Connect(function()
	local nextFps = FPS_CYCLE[1]
	for i, v in ipairs(FPS_CYCLE) do
		if v == Config.afkFps then
			nextFps = FPS_CYCLE[(i % #FPS_CYCLE) + 1]
			break
		end
	end
	Config.afkFps = nextFps
	if Config.renderOff then applyFpsCap(Config.afkFps) end
	saveConfig()
	refreshUi()
end))

addConn(btnNight.MouseButton1Click:Connect(function()
	Config.nightMode = true
	State.tgPanelOpen = false
	if not Config.renderOff then applyRenderState(true) end
	refreshUi()
end))

addConn(nightWake.MouseButton1Click:Connect(function()
	Config.nightMode = false
	refreshUi()
end))

addConn(btnStrip.MouseButton1Click:Connect(function()
	State.worldStripped = false
	stripWorldForAfk()
	btnStrip.Text = "OK!"
	task.delay(1.2, function() if not State.unloaded then btnStrip.Text = "STRIP" end end)
end))

addConn(btnRej.MouseButton1Click:Connect(function()
	Config.autoRejoin = not Config.autoRejoin
	saveConfig()
	refreshUi()
end))

addConn(btnTg.MouseButton1Click:Connect(function()
	State.tgPanelOpen = not State.tgPanelOpen
	if State.tgPanelOpen then
		inpTok.Text = tostring(Config.tgBotToken or "")
		inpCid.Text = tostring(Config.tgChatId or "")
		lblTgStat.Text = ""
	end
	refreshUi()
end))

addConn(btnTgEn.MouseButton1Click:Connect(function()
	Config.tgEnabled = not Config.tgEnabled
	refreshUi()
end))

addConn(btnTgRep.MouseButton1Click:Connect(function()
	local nextR = REP_CYCLE[1]
	for i, v in ipairs(REP_CYCLE) do
		if v == (Config.tgReportMin or 0) then
			nextR = REP_CYCLE[(i % #REP_CYCLE) + 1]
			break
		end
	end
	Config.tgReportMin = nextR
	refreshUi()
end))

addConn(btnTgTest.MouseButton1Click:Connect(function()
	Config.tgBotToken = tostring(inpTok.Text or ""):gsub("%s+", "")
	Config.tgChatId = tostring(inpCid.Text or ""):gsub("%s+", "")
	lblTgStat.Text = "Sending..."
	task.spawn(function()
		local ok, info = sendTelegram(string.format("🔔 Frisbee AFK (%s) на связи! Сессия: %s | RAM: %d MB",
			localPlayer.Name, formatDuration(os.time() - State.sessionStart), getRamMb()), true, true)
		if not State.unloaded then
			lblTgStat.Text = ok and "Sent OK!" or ("Error: " .. tostring(info))
		end
	end)
end))

addConn(btnTgSave.MouseButton1Click:Connect(function()
	Config.tgBotToken = tostring(inpTok.Text or ""):gsub("%s+", "")
	Config.tgChatId = tostring(inpCid.Text or ""):gsub("%s+", "")
	saveConfig()
	State.tgPanelOpen = false
	refreshUi()
end))

addConn(btnExit.MouseButton1Click:Connect(function()
	if ENV.__CsFrisbeeAfkCleanup then pcall(ENV.__CsFrisbeeAfkCleanup) end
end))

-- === CLEAN UNLOAD ===
ENV.__CsFrisbeeAfkCleanup = function()
	State.unloaded = true
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	applyFpsCap(60)
	muteAudio(false)
	for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
	table.clear(State.connections)
	if gui and gui.Parent then pcall(function() gui:Destroy() end) end
end

-- === STARTUP & ULTRA-LIGHT 5-SECOND HEARTBEAT ===
if Config.stripWorld then stripWorldForAfk() end
applyRenderState(Config.renderOff)
refreshUi()

task.spawn(function()
	local lastAfkPulse = os.clock()
	while not State.unloaded do
		task.wait(5.0)
		if State.unloaded then break end
		local now = os.clock()

		-- Keep AFK alive every 10 minutes even if Idled doesn't fire at 2-3 FPS
		if (now - lastAfkPulse) >= 600 then
			lastAfkPulse = now
			pulseAntiAfk()
		end

		-- Refresh dim status text only when visible (saves CPU in pitch-black Night Mode)
		if lblInfo.Visible then
			refreshUi()
		end

		-- Optional silent periodic Telegram check-in
		if Config.tgEnabled and (Config.tgReportMin or 0) > 0 then
			if (now - State.lastTgReportAt) >= (Config.tgReportMin * 60) then
				State.lastTgReportAt = now
				task.spawn(function()
					sendTelegram(string.format("⏱ Frisbee AFK (%s)\nСессия: %s | Playtime: %s | RAM: %d MB",
						localPlayer.Name, formatDuration(os.time() - State.sessionStart), readLivePlaytime(), getRamMb()), false, false)
				end)
			end
		end
	end
end)

print("[Frisbee AFK v1.0] Running! 3D=" .. tostring(not Config.renderOff) .. " FPS=" .. tostring(Config.afkFps) .. " TG=" .. tostring(Config.tgEnabled))
