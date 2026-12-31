-- =====================================================================
-- REVERSE TOWER DEFENSE — CHRISTMAS GIFTS & SNOWBALLS HELPER (v1.0.0)
-- Author: 9icon | WindUI | PC Only (Zero-Lag Event-Driven Build)
-- =====================================================================
local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__CsRtdXmasCleanup then
	pcall(ENV.__CsRtdXmasCleanup)
end
if _G ~= ENV and _G.__CsRtdXmasCleanup then
	pcall(_G.__CsRtdXmasCleanup)
	_G.__CsRtdXmasCleanup = nil
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local StarterGui = game:GetService("StarterGui")

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

local GUI_NAME = "CsRtdXmasHud"
local ANCHOR_FOLDER_NAME = "__CsRtdXmasAnchors"
local PUBLIC_DIR = "CsRtdXmas"
local DUMP_FILE = "rtd_xmas_dump.txt"
local LAYOUT_FILE = PUBLIC_DIR .. "/_layout.json"
local LANG_FILE = PUBLIC_DIR .. "/_lang.txt"
local CONTACT_PLATFORM = "Telegram"
local CONTACT_URL = "https://t.me/mi_sonik"

if not game:IsLoaded() then
	pcall(function() game.Loaded:Wait() end)
end

local localPlayer = Players.LocalPlayer
while not localPlayer do
	pcall(function() Players:GetPropertyChangedSignal("LocalPlayer"):Wait() end)
	localPlayer = Players.LocalPlayer
	if not localPlayer then task.wait(0.1) end
end
pcall(function() localPlayer:WaitForChild("PlayerGui", 15) end)

-- === CONSTANTS ===
local COLOR_NAMES = { "Gold", "Yellow", "Orange", "Red", "Lime", "Green", "Cyan", "Blue", "Purple", "Pink", "White" }
local COLOR_MAP = {
	Gold   = Color3.fromRGB(255, 205, 64),
	Yellow = Color3.fromRGB(255, 240, 80),
	Orange = Color3.fromRGB(255, 145, 48),
	Red    = Color3.fromRGB(255, 64, 72),
	Lime   = Color3.fromRGB(130, 255, 90),
	Green  = Color3.fromRGB(58, 220, 128),
	Cyan   = Color3.fromRGB(70, 225, 255),
	Blue   = Color3.fromRGB(95, 145, 255),
	Purple = Color3.fromRGB(190, 105, 255),
	Pink   = Color3.fromRGB(255, 105, 210),
	White  = Color3.fromRGB(245, 248, 255),
}
local ESP_STYLES = { "Highlight+Tag", "Highlight", "Tag", "Dot+Tag", "Dot" }
local MOVE_MODES = { "Safe Fly (Tween)", "Instant TP", "Remote Only (No TP)" }

-- === LOCALIZATION (RU / EN / UK) ===
local function detectInitialLang()
	if isfile and readfile then
		local okE, ex = pcall(isfile, LANG_FILE)
		if okE and ex then
			local okR, saved = pcall(readfile, LANG_FILE)
			if okR and type(saved) == "string" then
				local c = saved:gsub("%s+", "")
				if c == "en" or c == "ru" or c == "uk" then return c end
			end
		end
	end
	local loc = ""
	pcall(function()
		if localPlayer and type(localPlayer.LocaleId) == "string" and localPlayer.LocaleId ~= "" then
			loc = string.lower(localPlayer.LocaleId)
		elseif LocalizationService and type(LocalizationService.RobloxLocaleId) == "string" then
			loc = string.lower(LocalizationService.RobloxLocaleId)
		end
	end)
	local prefix = loc:sub(1, 2)
	if prefix == "uk" or prefix == "ua" then return "uk"
	elseif prefix == "ru" then return "ru" end
	return "ru"
end
local CurrentLang = detectInitialLang()

local LangData = {
	ru = {
		tab_gifts = "Подарки и ТП",
		tab_esp = "ESP и HUD",
		tab_info = "Инфо и Дамп",
		tab_settings = "Настройки",

		sec_tp = "Телепорт и сбор подарков",
		sec_auto = "Авто-фарм подарков (лобби)",
		sec_esp = "Подсветка подарков (ESP)",
		sec_hud = "Плавающее окно (HUD)",
		sec_info_live = "Сводка по ивенту из модулей",
		sec_dump = "Полный дамп наград и объектов",
		sec_set = "Интерфейс и утилиты",

		opt_move_mode = "Способ перемещения",
		opt_fly_speed = "Скорость Safe Fly (st/s)",
		opt_sel_gift = "Выбрать подарок из списка",
		btn_refresh = "Обновить список подарков",
		btn_tp_near = "ТП к ближайшему подарку",
		btn_tp_static = "ТП к статичному (MerchantIsland и др.)",
		btn_tp_sel = "ТП к выбранному подарку",
		btn_open_near = "Открыть ближайший (OpenChristmasGift)",
		btn_collect_all = "Собрать ВСЕ активные подарки",
		btn_test_remote = "Тест: открыть удалённо (без ТП)",

		opt_auto_collect = "Авто-сбор новых подарков (AFK)",
		opt_auto_static = "Также собирать статичные подарки",
		opt_return_back = "Возвращаться обратно после сбора",
		opt_open_delay = "Пауза после подлёта перед открытием (с)",

		opt_esp_on = "Включить ESP подарков",
		opt_esp_style = "Стиль ESP",
		opt_esp_dist = "Показывать дистанцию",
		opt_esp_tracer = "Линия до ближайшего подарка",
		opt_col_rand = "Цвет рандомных подарков",
		opt_col_stat = "Цвет статичных подарков",
		opt_show_opened = "Показывать уже открытые статичные",

		opt_hud_on = "Показывать окно HUD",
		opt_hud_compact = "Компактный HUD",
		opt_hud_reset = "Сбросить позицию HUD",

		btn_dump = "Сделать полный дамп (rtd_xmas_dump.txt)",
		opt_lang = "Язык",
		opt_theme = "Тема",
		opt_menukey = "Клавиша меню",
		opt_console = "Открыть консоль Roblox",
		opt_unload = "Выгрузить скрипт",

		lbl_snowballs = "СНЕЖКИ",
		lbl_waiting = "ЖДУТ (РАНТ.)",
		lbl_static = "СТАТИЧНЫЕ",
		lbl_nearest = "БЛИЖАЙШИЙ",
		lbl_none = "нет подарков",
		lbl_open = "открыто",
		lbl_new_gift = "Появился подарок!",
		msg_loaded = "RTD Christmas v1.0.0 загружен! Меню: ",
		msg_no_gifts = "Активных подарков сейчас нет",
		msg_dump_ok = "Полный дамп сохранён в workspace/rtd_xmas_dump.txt и скопирован!",
		msg_busy = "Уже идёт сбор подарков...",
		dir_n = "прямо", dir_ne = "спереди-справа", dir_e = "справа", dir_se = "сзади-справа",
		dir_s = "сзади", dir_sw = "сзади-слева", dir_w = "слева", dir_nw = "спереди-слева",
	},
	en = {
		tab_gifts = "Gifts & TP",
		tab_esp = "ESP & HUD",
		tab_info = "Info & Dump",
		tab_settings = "Settings",

		sec_tp = "Teleport & Gift Collect",
		sec_auto = "Auto-Farm Gifts (Lobby AFK)",
		sec_esp = "Gift ESP",
		sec_hud = "Floating HUD",
		sec_info_live = "Live Module Summary",
		sec_dump = "Full Rewards & Objects Dump",
		sec_set = "Appearance & Tools",

		opt_move_mode = "Movement Method",
		opt_fly_speed = "Safe Fly Speed (st/s)",
		opt_sel_gift = "Select Gift",
		btn_refresh = "Refresh Gift List",
		btn_tp_near = "TP to Nearest Gift",
		btn_tp_static = "TP to Static Gift (MerchantIsland, etc.)",
		btn_tp_sel = "TP to Selected Gift",
		btn_open_near = "Open Nearest (OpenChristmasGift)",
		btn_collect_all = "Collect ALL Active Gifts",
		btn_test_remote = "Test: Remote Open (No TP)",

		opt_auto_collect = "Auto-Collect New Gifts (AFK)",
		opt_auto_static = "Include Static Gifts",
		opt_return_back = "Return to Start Position",
		opt_open_delay = "Delay Before Opening (sec)",

		opt_esp_on = "Enable Gift ESP",
		opt_esp_style = "ESP Style",
		opt_esp_dist = "Show Distance",
		opt_esp_tracer = "Line to Nearest Gift",
		opt_col_rand = "Random Gift Color",
		opt_col_stat = "Static Gift Color",
		opt_show_opened = "Show Opened Static Gifts",

		opt_hud_on = "Show Floating HUD",
		opt_hud_compact = "Compact HUD",
		opt_hud_reset = "Reset HUD Position",

		btn_dump = "Run Full Dump (rtd_xmas_dump.txt)",
		opt_lang = "Language",
		opt_theme = "Theme",
		opt_menukey = "Menu Keybind",
		opt_console = "Open Roblox DevConsole",
		opt_unload = "Unload Script",

		lbl_snowballs = "SNOWBALLS",
		lbl_waiting = "WAITING",
		lbl_static = "STATIC",
		lbl_nearest = "NEAREST",
		lbl_none = "no gifts",
		lbl_open = "opened",
		lbl_new_gift = "New gift spawned!",
		msg_loaded = "RTD Christmas v1.0.0 loaded! Menu: ",
		msg_no_gifts = "No active gifts right now",
		msg_dump_ok = "Full dump saved to workspace/rtd_xmas_dump.txt & copied!",
		msg_busy = "Already collecting gifts...",
		dir_n = "ahead", dir_ne = "front-right", dir_e = "right", dir_se = "back-right",
		dir_s = "behind", dir_sw = "back-left", dir_w = "left", dir_nw = "front-left",
	},
	uk = {
		tab_gifts = "Подарунки і ТП",
		tab_esp = "ESP і HUD",
		tab_info = "Інфо і Дамп",
		tab_settings = "Налаштування",

		sec_tp = "Телепорт і збір подарунків",
		sec_auto = "Авто-фарм подарунків (лобі)",
		sec_esp = "Підсвітка подарунків (ESP)",
		sec_hud = "Плаваюче вікно (HUD)",
		sec_info_live = "Зведення з модулів івенту",
		sec_dump = "Повний дамп нагород і об'єктів",
		sec_set = "Інтерфейс та утиліти",

		opt_move_mode = "Спосіб переміщення",
		opt_fly_speed = "Швидкість Safe Fly (st/s)",
		opt_sel_gift = "Обрати подарунок зі списку",
		btn_refresh = "Оновити список подарунків",
		btn_tp_near = "ТП до найближчого подарунка",
		btn_tp_static = "ТП до статичного (MerchantIsland тощо)",
		btn_tp_sel = "ТП до обраного подарунка",
		btn_open_near = "Відкрити найближчий (OpenChristmasGift)",
		btn_collect_all = "Зібрати ВСІ активні подарунки",
		btn_test_remote = "Тест: відкрити віддалено (без ТП)",

		opt_auto_collect = "Авто-збір нових подарунків (AFK)",
		opt_auto_static = "Також збирати статичні подарунки",
		opt_return_back = "Повертатися назад після збору",
		opt_open_delay = "Пауза перед відкриттям (с)",

		opt_esp_on = "Увімкнути ESP подарунків",
		opt_esp_style = "Стиль ESP",
		opt_esp_dist = "Показувати дистанцію",
		opt_esp_tracer = "Лінія до найближчого подарунка",
		opt_col_rand = "Колір рандомних подарунків",
		opt_col_stat = "Колір статичних подарунків",
		opt_show_opened = "Показувати вже відкриті статичні",

		opt_hud_on = "Показувати вікно HUD",
		opt_hud_compact = "Компактний HUD",
		opt_hud_reset = "Скинути позицію HUD",

		btn_dump = "Зробити повний дамп (rtd_xmas_dump.txt)",
		opt_lang = "Мова",
		opt_theme = "Тема",
		opt_menukey = "Клавіша меню",
		opt_console = "Відкрити консоль Roblox",
		opt_unload = "Вивантажити скрипт",

		lbl_snowballs = "СНІЖКИ",
		lbl_waiting = "ЧЕКАЮТЬ",
		lbl_static = "СТАТИЧНІ",
		lbl_nearest = "НАЙБЛИЖЧИЙ",
		lbl_none = "немає подарунків",
		lbl_open = "відкрито",
		lbl_new_gift = "З'явився подарунок!",
		msg_loaded = "RTD Christmas v1.0.0 завантажено! Меню: ",
		msg_no_gifts = "Активних подарунків зараз немає",
		msg_dump_ok = "Повний дамп збережено у workspace/rtd_xmas_dump.txt і скопійовано!",
		msg_busy = "Уже йде збір подарунків...",
		dir_n = "прямо", dir_ne = "спереду-справа", dir_e = "справа", dir_se = "ззаду-справа",
		dir_s = "ззаду", dir_sw = "ззаду-зліва", dir_w = "зліва", dir_nw = "спереду-зліва",
	},
}

local function T(key)
	local pack = LangData[CurrentLang] or LangData.ru
	return pack[key] or LangData.en[key] or key
end

-- === CONFIG ===
local Config = {
	espEnabled = true,
	espStyle = "Highlight+Tag",
	espShowDist = true,
	espTracer = true,
	espRandColor = "Gold",
	espStatColor = "Cyan",
	espShowOpened = false,

	moveMode = "Safe Fly (Tween)",
	flySpeed = 65,
	openDelay = 0.35,
	autoCollect = false,
	autoIncludeStatic = false,
	returnAfterCollect = true,

	hudEnabled = true,
	hudCompact = false,

	uiTheme = "Dark",
	menuKey = Enum.KeyCode.RightShift,
}

-- === STATE ===
local State = {
	unloaded = false,
	connections = {},
	espEntries = {},        -- [key] = { key, anchor, hl, bb, dot, lbl, lastStyle, lastText, lastCol }
	activeGifts = {},       -- array of { key, id, kind="random"|"static", pos=Vector3, obj=Instance?, opened=bool, dist=number, label=string }
	nearestGift = nil,
	tracerLine = nil,
	tracerConn = nil,
	isCollecting = false,
	lastHudText = "",
	startSnowballs = tonumber(localPlayer:GetAttribute("Snowballs")) or 0,
	openedCountSession = 0,
	lastWaitingCount = -1,
	giftMod = nil,
	snowMod = nil,
	openRemote = nil,
	selectedGiftKey = nil,
	dropdownRef = nil,
	summaryPara = nil,
	lastMenuToggleAt = 0,
	lastWindCbAt = 0,
	syncGuardUntil = 0,
}

local function addConn(c)
	if c then table.insert(State.connections, c) end
	return c
end

local function ensureDir()
	if not (isfolder and makefolder) then return false end
	local ok, ex = pcall(isfolder, PUBLIC_DIR)
	if ok and not ex then pcall(makefolder, PUBLIC_DIR) end
	return true
end

local function attachGuiSafely(gui, name)
	local targetName = name or gui.Name
	local targets = {}
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then table.insert(targets, hui) end
	end
	table.insert(targets, CoreGui)
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then table.insert(targets, pg) end
	for _, parent in ipairs(targets) do
		local old = parent:FindFirstChild(targetName)
		if old and old ~= gui then pcall(function() old:Destroy() end) end
		local ok = pcall(function() gui.Parent = parent end)
		if ok and gui.Parent == parent then return parent end
	end
	return nil
end

-- === LOAD RTD GAME MODULES SAFELY ===
local function loadGameModules()
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	if mods then
		local gm = mods:FindFirstChild("ChristmasGiftsInfo")
		if gm and gm:IsA("ModuleScript") then
			local ok, res = pcall(require, gm)
			if ok and type(res) == "table" then State.giftMod = res end
		end
		local sm = mods:FindFirstChild("SnowballsInfo")
		if sm and sm:IsA("ModuleScript") then
			local ok, res = pcall(require, sm)
			if ok and type(res) == "table" then State.snowMod = res end
		end
	end
	local evs = ReplicatedStorage:FindFirstChild("Events")
	if evs then
		local og = evs:FindFirstChild("OpenChristmasGift")
		if og and og:IsA("RemoteFunction") then State.openRemote = og end
	end
end
loadGameModules()

local function getGiftCfg()
	return State.giftMod and type(State.giftMod.Config) == "table" and State.giftMod.Config or nil
end

-- === ANTI-AFK ===
addConn(localPlayer.Idled:Connect(function()
	if State.unloaded or not VirtualUser then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end))

-- === POSITION & DIRECTION HELPERS ===
local function getMyCharParts()
	local c = localPlayer and localPlayer.Character
	if not c then return nil, nil, nil end
	local hrp = c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart
	local hum = c:FindFirstChildOfClass("Humanoid")
	return c, hrp, hum
end

local function getMyPos()
	local _, hrp = getMyCharParts()
	if hrp then return hrp.Position end
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end

local function resolvePart(obj)
	if not (obj and obj.Parent) then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function getObjPos(obj)
	if not (obj and obj.Parent) then return nil end
	local p = resolvePart(obj)
	if p then return p.Position end
	if obj:IsA("Model") then
		local ok, cf = pcall(function() return obj:GetPivot() end)
		if ok and typeof(cf) == "CFrame" then return cf.Position end
	end
	return nil
end

local function parseVec3String(s)
	if type(s) ~= "string" then return nil end
	local x, y, z = s:match("^%s*([%-%.%d]+)%s*,%s*([%-%.%d]+)%s*,%s*([%-%.%d]+)%s*$")
	if x and y and z then
		local nx, ny, nz = tonumber(x), tonumber(y), tonumber(z)
		if nx and ny and nz then return Vector3.new(nx, ny, nz) end
	end
	return nil
end

local function getRelDir(targetPos)
	local cam = Workspace.CurrentCamera
	if not cam then return "?", "" end
	local myPos = getMyPos()
	local delta = Vector3.new(targetPos.X - myPos.X, 0, targetPos.Z - myPos.Z)
	if delta.Magnitude < 2 then return "•", "0m" end
	local look = cam.CFrame.LookVector
	local flatFwd = Vector3.new(look.X, 0, look.Z)
	if flatFwd.Magnitude < 0.01 then flatFwd = Vector3.new(0, 0, -1) else flatFwd = flatFwd.Unit end
	local flatRight = Vector3.new(-flatFwd.Z, 0, flatFwd.X)
	local u = delta.Unit
	local ang = math.deg(math.atan2(u:Dot(flatRight), u:Dot(flatFwd)))
	if math.abs(ang) <= 22.5 then return "↑", T("dir_n")
	elseif ang > 22.5 and ang <= 67.5 then return "↗", T("dir_ne")
	elseif ang > 67.5 and ang <= 112.5 then return "→", T("dir_e")
	elseif ang > 112.5 and ang <= 157.5 then return "↘", T("dir_se")
	elseif ang > 157.5 or ang < -157.5 then return "↓", T("dir_s")
	elseif ang >= -157.5 and ang < -112.5 then return "↙", T("dir_sw")
	elseif ang >= -112.5 and ang < -67.5 then return "←", T("dir_w")
	else return "↖", T("dir_nw") end
end

-- === DEEP TABLE SERIALIZER FOR FULL DUMP ===
local function dumpValue(val, depth, maxDepth, seen)
	depth = depth or 0
	maxDepth = maxDepth or 6
	seen = seen or {}
	local tv = typeof(val)
	if tv == "string" then
		return string.format("%q", val)
	elseif tv == "number" then
		if math.floor(val) == val then return tostring(val) end
		return string.format("%.3f", val)
	elseif tv == "boolean" or tv == "nil" then
		return tostring(val)
	elseif tv == "Vector3" then
		return string.format("V3(%.2f, %.2f, %.2f)", val.X, val.Y, val.Z)
	elseif tv == "CFrame" then
		return string.format("CF(%.2f, %.2f, %.2f)", val.X, val.Y, val.Z)
	elseif tv == "Color3" then
		return string.format("RGB(%d,%d,%d)", math.floor(val.R * 255 + 0.5), math.floor(val.G * 255 + 0.5), math.floor(val.B * 255 + 0.5))
	elseif tv == "Instance" then
		return val:GetFullName() .. " [" .. val.ClassName .. "]"
	elseif tv == "table" then
		if seen[val] then return "<cycle>" end
		if depth >= maxDepth then return "{...}" end
		seen[val] = true
		local indent = string.rep("  ", depth + 1)
		local closeIndent = string.rep("  ", depth)
		local keys = {}
		for k in pairs(val) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b)
			local ta, tb = type(a), type(b)
			if ta == tb and (ta == "number" or ta == "string") then return a < b end
			return tostring(a) < tostring(b)
		end)
		if #keys == 0 then seen[val] = nil; return "{}" end
		local parts = {}
		for _, k in ipairs(keys) do
			local ks = type(k) == "number" and ("[" .. k .. "]") or tostring(k)
			parts[#parts + 1] = indent .. ks .. " = " .. dumpValue(val[k], depth + 1, maxDepth, seen)
		end
		seen[val] = nil
		return "{\n" .. table.concat(parts, ",\n") .. "\n" .. closeIndent .. "}"
	end
	return tostring(val)
end

-- === PARSE OPENED & WAITING GIFTS + WORKSPACE GIFT MODELS ===
local function getOpenedSet()
	local cfg = getGiftCfg()
	local attrName = (cfg and cfg.OpenedAttribute) or "ChristmasGiftsOpened"
	local out = {}
	if State.giftMod and type(State.giftMod.GetOpened) == "function" then
		local ok, res = pcall(State.giftMod.GetOpened, localPlayer)
		if ok and type(res) == "table" then
			for k, v in pairs(res) do
				if type(k) == "string" and v then out[k] = true
				elseif type(v) == "string" and v ~= "" then out[v] = true end
			end
		end
	end
	local raw = localPlayer:GetAttribute(attrName)
	if type(raw) == "string" and raw ~= "" then
		for token in raw:gmatch("[^,|;]+") do
			local s = token:gsub("^%s+", ""):gsub("%s+$", "")
			if s ~= "" then out[s] = true end
		end
	end
	return out
end

local function findWorkspaceGiftFolder()
	local cfg = getGiftCfg()
	local folderName = (cfg and cfg.FolderName) or "ChristmasGifts"
	local direct = Workspace:FindFirstChild(folderName)
	if direct then return direct end
	for _, ch in ipairs(Workspace:GetChildren()) do
		if ch:IsA("Folder") or ch:IsA("Model") then
			local sub = ch:FindFirstChild(folderName)
			if sub then return sub end
		end
	end
	return nil
end

local function scanActiveGifts()
	local cfg = getGiftCfg()
	local idAttr = (cfg and cfg.IdAttribute) or "GiftId"
	local waitAttr = (cfg and cfg.Random and cfg.Random.WaitingAttribute) or "ChristmasGiftsWaiting"
	local openedSet = getOpenedSet()
	local myPos = getMyPos()

	-- 1. Collect all physical gift models currently in Workspace.ChristmasGifts (or tagged/attributed)
	local physModels = {} -- array of { obj, id, pos }
	local gf = findWorkspaceGiftFolder()
	if gf then
		for _, ch in ipairs(gf:GetChildren()) do
			if ch:IsA("Model") or ch:IsA("BasePart") then
				local p = getObjPos(ch)
				local gid = ch:GetAttribute(idAttr) or ch:GetAttribute("GiftId")
				if (type(gid) ~= "string" or gid == "") and State.giftMod and type(State.giftMod.GetId) == "function" then
					local okI, resI = pcall(State.giftMod.GetId, ch)
					if okI and type(resI) == "string" and resI ~= "" then gid = resI end
				end
				if type(gid) ~= "string" or gid == "" then gid = ch.Name end
				if p then
					physModels[#physModels + 1] = { obj = ch, id = gid, pos = p }
				end
			end
		end
	end

	local result = {}
	local usedPhys = {}

	-- 2. Random waiting gifts from LocalPlayer attribute ChristmasGiftsWaiting
	local waitRaw = localPlayer:GetAttribute(waitAttr)
	if type(waitRaw) == "string" and waitRaw ~= "" then
		for token in waitRaw:gmatch("[^|]+") do
			local idStr = token:gsub("^%s+", ""):gsub("%s+$", "")
			local pos = parseVec3String(idStr)
			if pos then
				local matchedObj = nil
				for idx, pm in ipairs(physModels) do
					if not usedPhys[idx] and (pm.id == idStr or (pm.pos - pos).Magnitude < 6.0) then
						matchedObj = pm.obj
						usedPhys[idx] = true
						pos = pm.pos
						break
					end
				end
				local d = (pos - myPos).Magnitude
				result[#result + 1] = {
					key = "rand:" .. idStr,
					id = idStr,
					kind = "random",
					pos = pos,
					obj = matchedObj,
					opened = false,
					dist = d,
					label = string.format("[RAND] %.0fm (%s)", d, idStr),
				}
			end
		end
	end

	-- 3. Static / remaining models from Workspace.ChristmasGifts
	for idx, pm in ipairs(physModels) do
		if not usedPhys[idx] then
			local isRand = parseVec3String(pm.id) ~= nil
			local isOpened = (not isRand) and (openedSet[pm.id] == true)
			if not isOpened or Config.espShowOpened then
				local d = (pm.pos - myPos).Magnitude
				result[#result + 1] = {
					key = (isRand and "rand:" or "stat:") .. pm.id,
					id = pm.id,
					kind = isRand and "random" or "static",
					pos = pm.pos,
					obj = pm.obj,
					opened = isOpened,
					dist = d,
					label = string.format("[%s%s] %s (%.0fm)",
						isRand and "RAND" or "STATIC",
						isOpened and " ✓" or "",
						pm.id, d),
				}
			end
		end
	end

	table.sort(result, function(a, b)
		if a.opened ~= b.opened then return not a.opened end
		return a.dist < b.dist
	end)

	State.activeGifts = result
	State.nearestGift = nil
	for _, g in ipairs(result) do
		if not g.opened then
			State.nearestGift = g
			break
		end
	end
	return result
end

-- === ESP ENGINE (MODEL HIGHLIGHT + STREAMING-SAFE ANCHOR BILLBOARD!) ===
local espRootFolder = Instance.new("Folder")
espRootFolder.Name = "CsRtdXmasEspStore"
attachGuiSafely(espRootFolder, "CsRtdXmasEspStore")

local oldAnch = Workspace:FindFirstChild(ANCHOR_FOLDER_NAME)
if oldAnch then pcall(function() oldAnch:Destroy() end) end
local anchorFolder = Instance.new("Folder")
anchorFolder.Name = ANCHOR_FOLDER_NAME
anchorFolder.Parent = Workspace

local function removeEspEntry(key)
	local e = State.espEntries[key]
	if not e then return end
	if e.hl and e.hl.Parent then pcall(function() e.hl:Destroy() end) end
	if e.bb and e.bb.Parent then pcall(function() e.bb:Destroy() end) end
	if e.anchor and e.anchor.Parent then pcall(function() e.anchor:Destroy() end) end
	State.espEntries[key] = nil
end

local function clearAllEsp()
	for k in pairs(State.espEntries) do removeEspEntry(k) end
end

local function ensureGiftEsp(g)
	local e = State.espEntries[g.key]
	local targetPart = g.obj and resolvePart(g.obj) or nil

	if not e then
		local anchor = nil
		if not targetPart then
			anchor = Instance.new("Part")
			anchor.Name = "GiftAnchor"
			anchor.Size = Vector3.new(1, 1, 1)
			anchor.CFrame = CFrame.new(g.pos)
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Parent = anchorFolder
			targetPart = anchor
		end

		local bb = Instance.new("BillboardGui")
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Adornee = targetPart
		bb.Size = UDim2.fromOffset(210, 32)
		bb.StudsOffset = Vector3.new(0, 3.0, 0)
		bb.MaxDistance = 1e6
		bb.Enabled = false
		bb.Parent = espRootFolder

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(10, 10)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.Parent = bb
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		local ds = Instance.new("UIStroke", dot)
		ds.Color = Color3.new(0, 0, 0)
		ds.Thickness = 1.4

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextStrokeTransparency = 0.2
		lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
		lbl.Text = ""
		lbl.Visible = false
		lbl.Parent = bb

		e = {
			key = g.key, anchor = anchor, hl = nil, bb = bb, dot = dot, lbl = lbl,
			lastStyle = "", lastText = "", lastCol = nil,
		}
		State.espEntries[g.key] = e
	else
		if targetPart and e.bb.Adornee ~= targetPart then
			e.bb.Adornee = targetPart
			if e.anchor and e.anchor.Parent then
				pcall(function() e.anchor:Destroy() end)
				e.anchor = nil
			end
		elseif not targetPart then
			if not (e.anchor and e.anchor.Parent) then
				local anchor = Instance.new("Part")
				anchor.Name = "GiftAnchor"
				anchor.Size = Vector3.new(1, 1, 1)
				anchor.Anchored = true
				anchor.CanCollide = false
				anchor.CanQuery = false
				anchor.CanTouch = false
				anchor.Transparency = 1
				anchor.Parent = anchorFolder
				e.anchor = anchor
				e.bb.Adornee = anchor
			end
			if (e.anchor.Position - g.pos).Magnitude > 0.2 then
				e.anchor.CFrame = CFrame.new(g.pos)
			end
		end
	end

	local style = Config.espStyle
	local useHl = (style == "Highlight+Tag" or style == "Highlight") and (g.obj ~= nil and g.obj.Parent ~= nil)
	local useTag = (style == "Highlight+Tag" or style == "Tag" or style == "Dot+Tag")
	local useDot = (style == "Dot" or style == "Dot+Tag") or (style == "Highlight" and not useHl)

	local col = (g.kind == "static")
		and (COLOR_MAP[Config.espStatColor] or COLOR_MAP.Cyan)
		or (COLOR_MAP[Config.espRandColor] or COLOR_MAP.Gold)
	if g.opened then col = Color3.fromRGB(145, 152, 165) end

	if useHl then
		if not (e.hl and e.hl.Parent) then
			local hl = Instance.new("Highlight")
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.FillTransparency = 0.65
			hl.OutlineTransparency = 0.05
			hl.Adornee = g.obj
			hl.Parent = espRootFolder
			e.hl = hl
		elseif e.hl.Adornee ~= g.obj then
			e.hl.Adornee = g.obj
		end
		if e.lastCol ~= col then
			e.hl.FillColor = col
			e.hl.OutlineColor = col
		end
	elseif e.hl then
		pcall(function() e.hl:Destroy() end)
		e.hl = nil
	end

	local needBb = useTag or useDot
	if e.bb.Enabled ~= needBb then e.bb.Enabled = needBb end
	if e.dot.Visible ~= useDot then e.dot.Visible = useDot end
	if useDot and e.lastCol ~= col then e.dot.BackgroundColor3 = col end

	if e.lbl.Visible ~= useTag then e.lbl.Visible = useTag end
	if useTag then
		if e.lastStyle ~= style then
			e.lbl.Position = useDot and UDim2.fromOffset(0, -12) or UDim2.fromOffset(0, 0)
			e.lbl.TextSize = useDot and 11 or 12
		end
		local txt = (g.kind == "static") and ("★ " .. g.id) or "GIFT"
		if g.opened then txt = txt .. " [✓]" end
		if Config.espShowDist then txt = txt .. string.format(" %.0fm", g.dist) end
		if e.lastText ~= txt then e.lbl.Text = txt; e.lastText = txt end
		if e.lastCol ~= col then e.lbl.TextColor3 = col end
	end

	e.lastStyle = style
	e.lastCol = col
end

-- === CONDITIONAL TRACER ===
pcall(function()
	if type(Drawing) == "table" and type(Drawing.new) == "function" then
		local ln = Drawing.new("Line")
		ln.Thickness = 1.6
		ln.Transparency = 0.88
		ln.Visible = false
		State.tracerLine = ln
	end
end)

local function syncTracerLoop()
	local want = (not State.unloaded) and State.tracerLine ~= nil and Config.espEnabled and Config.espTracer
	if want and not State.tracerConn then
		State.tracerConn = RunService.RenderStepped:Connect(function()
			local ln = State.tracerLine
			local ng = State.nearestGift
			if not ln or not ng or State.unloaded then
				if ln and ln.Visible then ln.Visible = false end
				return
			end
			local cam = Workspace.CurrentCamera
			if not cam then ln.Visible = false return end
			local sp, onScr = cam:WorldToViewportPoint(ng.pos)
			if onScr and sp.Z > 0 then
				local vs = cam.ViewportSize
				ln.From = Vector2.new(vs.X * 0.5, vs.Y * 0.90)
				ln.To = Vector2.new(sp.X, sp.Y)
				ln.Color = (ng.kind == "static")
					and (COLOR_MAP[Config.espStatColor] or COLOR_MAP.Cyan)
					or (COLOR_MAP[Config.espRandColor] or COLOR_MAP.Gold)
				ln.Visible = true
			else
				ln.Visible = false
			end
		end)
	elseif not want and State.tracerConn then
		pcall(function() State.tracerConn:Disconnect() end)
		State.tracerConn = nil
		if State.tracerLine then State.tracerLine.Visible = false end
	end
end

-- === MOVEMENT & TELEPORT (SAFE FLY TWEEN OR INSTANT TP) ===
local function moveToPosition(targetPos)
	local char, hrp, hum = getMyCharParts()
	if not (char and hrp) then return false, "No character" end
	local dest = targetPos + Vector3.new(0, 3.2, 0)

	if Config.moveMode == "Instant TP" then
		pcall(function()
			hrp.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(CFrame.new(dest))
		end)
		return true
	end

	-- Safe Fly (stepped smooth glide with noclip to avoid falling into void or triggering MovementGuard)
	local speed = math.clamp(tonumber(Config.flySpeed) or 65, 20, 200)
	local origCollide = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then
			origCollide[p] = true
			p.CanCollide = false
		end
	end

	local startPos = hrp.Position
	local totalDist = (dest - startPos).Magnitude
	if totalDist > 2 then
		local dur = math.clamp(totalDist / speed, 0.08, 12.0)
		local t0 = os.clock()
		while not State.unloaded do
			local c2, h2 = getMyCharParts()
			if not (c2 and h2) then break end
			local alpha = math.min((os.clock() - t0) / dur, 1)
			local cur = startPos:Lerp(dest, alpha)
			-- Slight arc over obstacles if long distance
			local arc = (totalDist > 25) and (math.sin(alpha * math.pi) * math.min(totalDist * 0.12, 14)) or 0
			h2.AssemblyLinearVelocity = Vector3.zero
			h2.AssemblyAngularVelocity = Vector3.zero
			c2:PivotTo(CFrame.new(cur + Vector3.new(0, arc, 0)))
			if alpha >= 1 then break end
			RunService.Heartbeat:Wait()
		end
	else
		pcall(function() char:PivotTo(CFrame.new(dest)) end)
	end

	for p in pairs(origCollide) do
		if p and p.Parent then pcall(function() p.CanCollide = true end) end
	end
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
	return true
end

local function triggerNearbyPrompt(giftObj)
	if not (giftObj and giftObj.Parent) then return false end
	local pp = giftObj:FindFirstChildWhichIsA("ProximityPrompt", true)
	if pp and type(fireproximityprompt) == "function" then
		local ok = pcall(fireproximityprompt, pp)
		return ok
	end
	return false
end

local function invokeOpenGift(gift)
	if not gift then return false, "No gift" end
	if not State.openRemote then loadGameModules() end
	if not State.openRemote then return false, "OpenChristmasGift remote not found" end
	local ok, r1, r2 = pcall(function()
		return State.openRemote:InvokeServer(gift.id)
	end)
	if ok then
		return true, r1, r2
	end
	return false, tostring(r1)
end

-- === FLOATING HUD ===
local hudGui = Instance.new("ScreenGui")
hudGui.Name = GUI_NAME
hudGui.ResetOnSpawn = false
hudGui.IgnoreGuiInset = true
hudGui.DisplayOrder = 60
hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
attachGuiSafely(hudGui, GUI_NAME)

local hudFrame = Instance.new("Frame")
hudFrame.Name = "RtdXmasHud"
hudFrame.Size = UDim2.fromOffset(300, 126)
hudFrame.Position = UDim2.fromOffset(18, 92)
hudFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
hudFrame.BackgroundTransparency = 0.14
hudFrame.BorderSizePixel = 0
hudFrame.Active = true
hudFrame.Visible = true
hudFrame.Parent = hudGui
Instance.new("UICorner", hudFrame).CornerRadius = UDim.new(0, 8)
local hudStroke = Instance.new("UIStroke", hudFrame)
hudStroke.Color = Color3.fromRGB(255, 200, 70)
hudStroke.Thickness = 1.2

local hudHeader = Instance.new("TextLabel")
hudHeader.Size = UDim2.new(1, -36, 0, 22)
hudHeader.Position = UDim2.fromOffset(10, 4)
hudHeader.BackgroundTransparency = 1
hudHeader.Font = Enum.Font.GothamBold
hudHeader.TextSize = 11
hudHeader.TextXAlignment = Enum.TextXAlignment.Left
hudHeader.TextColor3 = Color3.fromRGB(255, 210, 80)
hudHeader.Text = "RTD XMAS v1.0.0  •  9icon"
hudHeader.Parent = hudFrame

local btnMin = Instance.new("TextButton")
btnMin.Size = UDim2.fromOffset(22, 18)
btnMin.Position = UDim2.new(1, -28, 0, 5)
btnMin.BackgroundColor3 = Color3.fromRGB(38, 42, 54)
btnMin.BorderSizePixel = 0
btnMin.Text = "_"
btnMin.TextColor3 = Color3.new(1, 1, 1)
btnMin.Font = Enum.Font.GothamBold
btnMin.TextSize = 11
btnMin.Parent = hudFrame
Instance.new("UICorner", btnMin).CornerRadius = UDim.new(0, 4)

local hudBody = Instance.new("TextLabel")
hudBody.Size = UDim2.new(1, -16, 1, -28)
hudBody.Position = UDim2.fromOffset(8, 26)
hudBody.BackgroundTransparency = 1
hudBody.Font = Enum.Font.Code
hudBody.TextSize = 12
hudBody.TextXAlignment = Enum.TextXAlignment.Left
hudBody.TextYAlignment = Enum.TextYAlignment.Top
hudBody.TextWrapped = true
hudBody.RichText = true
hudBody.TextColor3 = Color3.fromRGB(232, 236, 244)
hudBody.Text = "..."
hudBody.Parent = hudFrame

local DEFAULT_HUD_POS = hudFrame.Position

local function applyHudCompact()
	if Config.hudCompact then
		hudFrame.Size = UDim2.fromOffset(250, 62)
		hudBody.TextSize = 11
	else
		hudFrame.Size = UDim2.fromOffset(300, 126)
		hudBody.TextSize = 12
	end
end
applyHudCompact()

local function saveHudLayout()
	if not (writefile and ensureDir()) then return end
	local p = hudFrame.Position
	local okE, enc = pcall(function()
		return HttpService:JSONEncode({ xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset })
	end)
	if okE and enc then pcall(writefile, LAYOUT_FILE, enc) end
end

if isfile and readfile then
	local okE, ex = pcall(isfile, LAYOUT_FILE)
	if okE and ex then
		local okR, raw = pcall(readfile, LAYOUT_FILE)
		if okR and type(raw) == "string" then
			local okD, d = pcall(function() return HttpService:JSONDecode(raw) end)
			if okD and type(d) == "table" and type(d.xo) == "number" and type(d.yo) == "number" then
				hudFrame.Position = UDim2.new(d.xs or 0, d.xo, d.ys or 0, d.yo)
			end
		end
	end
end

do
	local dragging, activeInp, dragStart, startPos, moved = false, nil, nil, nil, false
	addConn(hudFrame.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, activeInp, dragStart, startPos, moved = true, inp, inp.Position, hudFrame.Position, false
		end
	end))
	addConn(UIS.InputChanged:Connect(function(inp)
		if not dragging then return end
		if inp == activeInp or inp.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = inp.Position - dragStart
			if delta.Magnitude > 4 then moved = true end
			if moved then
				hudFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end))
	addConn(UIS.InputEnded:Connect(function(inp)
		if dragging and inp == activeInp then
			dragging, activeInp = false, nil
			if moved then saveHudLayout() end
		end
	end))
end

-- === BUILD LIVE MODULE SUMMARY + FULL DUMP ===
local function buildSummaryText()
	local out = {}
	local gcfg = getGiftCfg()
	if gcfg then
		local rnd = gcfg.Random or {}
		out[#out + 1] = string.format("Gifts: Enabled=%s | New every %ds | MaxWaiting=%s | PerDay=%s | MinDist=%s",
			tostring(gcfg.Enabled), tonumber(rnd.NewAfter) or 600,
			tostring(rnd.MaxWaiting or 3), tostring(rnd.PerDay or 10), tostring(rnd.MinDistance or 40))
		if type(gcfg.Gifts) == "table" then
			local stNames = {}
			for k in pairs(gcfg.Gifts) do stNames[#stNames + 1] = tostring(k) end
			table.sort(stNames)
			out[#out + 1] = "Static Gifts (" .. #stNames .. "): " .. table.concat(stNames, ", ")
		end
		if type(rnd.Rewards) == "table" then
			local rList = {}
			for k, v in pairs(rnd.Rewards) do
				if type(v) == "table" then
					local nm = v.Name or v.Item or v.Type or v.Reward or tostring(k)
					local ch = v.Chance or v.Weight or v.Probability
					local amt = v.Amount or (v.Min and v.Max and (tostring(v.Min) .. "-" .. tostring(v.Max)))
					local s = tostring(nm)
					if amt then s = s .. " x" .. tostring(amt) end
					if ch then s = s .. " (" .. tostring(ch) .. ")" end
					rList[#rList + 1] = s
				else
					rList[#rList + 1] = tostring(k) .. "=" .. tostring(v)
				end
			end
			out[#out + 1] = "Random Rewards: " .. table.concat(rList, " | ")
		end
	else
		out[#out + 1] = "ChristmasGiftsInfo: not loaded"
	end

	local scfg = State.snowMod and State.snowMod.Config
	if scfg then
		out[#out + 1] = string.format("Snowballs: Tower=%s | Endless=%s | SpecialEndless=%s | Cap=%s",
			tostring(scfg.PerTower), tostring(scfg.PerEndlessTower),
			tostring(scfg.PerSpecialEndlessTower), tostring(scfg.MaxOwned))
		if type(scfg.Items) == "table" then
			local items = {}
			for i, it in ipairs(scfg.Items) do
				if type(it) == "table" then
					local nm = it.Item or it.Name or ("#" .. i)
					local pr = it.Price or it.Cost or "?"
					items[#items + 1] = tostring(nm) .. "=" .. tostring(pr)
				end
			end
			if #items > 0 then out[#out + 1] = "Snowball Shop Items: " .. table.concat(items, ", ") end
		end
	else
		out[#out + 1] = "SnowballsInfo: not loaded"
	end
	return table.concat(out, "\n")
end

local function runFullChristmasDump()
	loadGameModules()
	local out = { "=== RTD CHRISTMAS FULL DUMP (v1.0.0) ===" }
	out[#out + 1] = string.format("PlaceId=%d | Snowballs=%s | Opened=%q | Waiting=%q",
		game.PlaceId,
		tostring(localPlayer:GetAttribute("Snowballs")),
		tostring(localPlayer:GetAttribute("ChristmasGiftsOpened") or ""),
		tostring(localPlayer:GetAttribute("ChristmasGiftsWaiting") or ""))

	if State.giftMod then
		out[#out + 1] = "\n--- ChristmasGiftsInfo.Config ---"
		out[#out + 1] = dumpValue(State.giftMod.Config, 0, 6)
		if type(State.giftMod.GetDistance) == "function" then
			local okD, dVal = pcall(State.giftMod.GetDistance)
			out[#out + 1] = "ChristmasGiftsInfo.GetDistance() = " .. tostring(okD and dVal or "err")
		end
		if type(State.giftMod.GetTitles) == "function" then
			local okT, tVal = pcall(State.giftMod.GetTitles)
			if okT then out[#out + 1] = "ChristmasGiftsInfo.GetTitles() = " .. dumpValue(tVal, 0, 4) end
		end
	end

	if State.snowMod then
		out[#out + 1] = "\n--- SnowballsInfo.Config ---"
		out[#out + 1] = dumpValue(State.snowMod.Config, 0, 6)
	end

	local gf = findWorkspaceGiftFolder()
	out[#out + 1] = "\n--- Workspace Gift Folder: " .. (gf and gf:GetFullName() or "nil") .. " ---"
	if gf then
		for _, ch in ipairs(gf:GetChildren()) do
			local p = getObjPos(ch)
			local attrs = {}
			for k, v in pairs(ch:GetAttributes()) do attrs[#attrs + 1] = tostring(k) .. "=" .. tostring(v) end
			local pp = ch:FindFirstChildWhichIsA("ProximityPrompt", true)
			out[#out + 1] = string.format("  %s [%s] pos=%s attrs={%s} prompt=%s",
				ch:GetFullName(), ch.ClassName,
				p and string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z) or "nil",
				table.concat(attrs, ", "),
				pp and (pp.ActionText .. "/" .. tostring(pp.MaxActivationDistance)) or "none")
		end
	end

	local gcfg = getGiftCfg()
	local placesName = (gcfg and gcfg.Random and gcfg.Random.PlacesFolder) or "ChristmasGiftPlaces"
	local pf = Workspace:FindFirstChild(placesName) or ReplicatedStorage:FindFirstChild(placesName)
	out[#out + 1] = "\n--- PlacesFolder (" .. placesName .. "): " .. (pf and (pf:GetFullName() .. " (" .. #pf:GetChildren() .. ")") or "nil") .. " ---"
	if pf then
		for i, ch in ipairs(pf:GetChildren()) do
			if i <= 30 then
				local p = getObjPos(ch)
				out[#out + 1] = string.format("  [%d] %s [%s] pos=%s",
					i, ch.Name, ch.ClassName, p and string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z) or "nil")
			end
		end
	end

	local txt = table.concat(out, "\n")
	if writefile then pcall(writefile, DUMP_FILE, txt) end
	local clip = setclipboard or toclipboard
	if clip then pcall(clip, txt) end
	return txt
end

-- === WINDUI LOADER & NOTIFY ===
local WindUI = nil
local winduiFactory = nil
local activeWindow = nil
local uiSyncers = {}
local isSyncingUI = false

local function notifyUser(title, content, icon, dur)
	if WindUI and type(WindUI.Notify) == "function" then
		pcall(function()
			WindUI:Notify({ Title = tostring(title), Content = tostring(content), Icon = icon or "gift", Duration = dur or 3 })
		end)
	end
end

local function isUiSyncGuarded()
	return isSyncingUI or (os.clock() < State.syncGuardUntil)
end

local function syncWindUIFromConfig()
	if isSyncingUI or State.unloaded then return end
	isSyncingUI = true
	State.syncGuardUntil = os.clock() + 0.35
	for _, fn in ipairs(uiSyncers) do pcall(fn) end
	isSyncingUI = false
end

addConn(btnMin.MouseButton1Click:Connect(function()
	Config.hudCompact = not Config.hudCompact
	applyHudCompact()
	syncWindUIFromConfig()
end))

local function loadFreshWindUI()
	if not winduiFactory then
		local okS, raw = pcall(function()
			return game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua")
		end)
		if not okS or type(raw) ~= "string" then return nil, tostring(raw) end
		local fn, err = loadstring(raw)
		if type(fn) ~= "function" then return nil, tostring(err) end
		winduiFactory = fn
	end
	local okW, lib = pcall(winduiFactory)
	if not okW or type(lib) ~= "table" then return nil, tostring(lib) end
	WindUI = lib
	return WindUI
end

local function refreshGiftDropdown()
	local dd = State.dropdownRef
	if not dd then return end
	local vals = {}
	for _, g in ipairs(State.activeGifts) do
		vals[#vals + 1] = g.label
	end
	if #vals == 0 then vals = { T("lbl_none") } end
	if type(dd.Refresh) == "function" then pcall(function() dd:Refresh(vals) end) end
end

-- === COLLECT ACTION (ONE OR ALL) ===
local function collectSingleGift(g, allowMove)
	if not g then return false, "No gift" end
	if allowMove and Config.moveMode ~= "Remote Only (No TP)" then
		moveToPosition(g.pos)
		task.wait(math.clamp(tonumber(Config.openDelay) or 0.35, 0.05, 3.0))
	end
	local beforeSnow = tonumber(localPlayer:GetAttribute("Snowballs")) or 0
	local ok, r1, r2 = invokeOpenGift(g)
	if not ok and g.obj then
		triggerNearbyPrompt(g.obj)
	end
	task.wait(0.25)
	local afterSnow = tonumber(localPlayer:GetAttribute("Snowballs")) or 0
	local gain = afterSnow - beforeSnow
	State.openedCountSession = State.openedCountSession + 1
	return ok, r1, r2, gain
end

local function collectAllGifts(includeStatic)
	if State.isCollecting then
		notifyUser("RTD Xmas", T("msg_busy"), "clock", 2.0)
		return
	end
	scanActiveGifts()
	local targets = {}
	for _, g in ipairs(State.activeGifts) do
		if not g.opened and (g.kind == "random" or includeStatic) then
			targets[#targets + 1] = g
		end
	end
	if #targets == 0 then
		notifyUser("RTD Xmas", T("msg_no_gifts"), "info", 2.0)
		return
	end
	State.isCollecting = true
	local startPos = getMyPos()
	local collected, totalSnow = 0, 0
	for _, g in ipairs(targets) do
		if State.unloaded then break end
		local ok, _, _, gain = collectSingleGift(g, true)
		if ok then collected = collected + 1 end
		if type(gain) == "number" and gain > 0 then totalSnow = totalSnow + gain end
		task.wait(0.45)
	end
	if Config.returnAfterCollect and Config.moveMode ~= "Remote Only (No TP)" and not State.unloaded then
		moveToPosition(startPos - Vector3.new(0, 3.0, 0))
	end
	State.isCollecting = false
	scanActiveGifts()
	refreshGiftDropdown()
	notifyUser("RTD Xmas", string.format("Done: %d/%d | +%d Snowballs", collected, #targets, totalSnow), "gift", 3.0)
end

-- === MAIN 3 Hz TICK (ESP + HUD + OPTIONAL AUTO-COLLECT) ===
local function tickLoop()
	if State.unloaded then return end
	local gifts = scanActiveGifts()

	local seenKeys = {}
	local randCnt, statOpenCnt, statAvailCnt = 0, 0, 0
	for _, g in ipairs(gifts) do
		if g.kind == "random" then
			randCnt = randCnt + 1
		else
			if g.opened then statOpenCnt = statOpenCnt + 1 else statAvailCnt = statAvailCnt + 1 end
		end
		if Config.espEnabled then
			seenKeys[g.key] = true
			ensureGiftEsp(g)
		end
	end
	for k in pairs(State.espEntries) do
		if not seenKeys[k] then removeEspEntry(k) end
	end

	-- Notify when a new random gift spawns
	if State.lastWaitingCount ~= -1 and randCnt > State.lastWaitingCount then
		notifyUser("RTD Xmas", T("lbl_new_gift") .. " (" .. tostring(randCnt) .. "/3)", "gift", 3.0)
		refreshGiftDropdown()
	elseif State.lastWaitingCount ~= randCnt then
		refreshGiftDropdown()
	end
	State.lastWaitingCount = randCnt

	-- Auto-collect AFK trigger
	if Config.autoCollect and not State.isCollecting then
		local hasTarget = false
		for _, g in ipairs(gifts) do
			if not g.opened and (g.kind == "random" or Config.autoIncludeStatic) then
				hasTarget = true
				break
			end
		end
		if hasTarget then
			task.spawn(collectAllGifts, Config.autoIncludeStatic)
		end
	end

	-- Update HUD (dirty-checked)
	if hudFrame.Visible ~= Config.hudEnabled then hudFrame.Visible = Config.hudEnabled end
	if Config.hudEnabled then
		local curSnow = tonumber(localPlayer:GetAttribute("Snowballs")) or 0
		local deltaSnow = curSnow - State.startSnowballs
		local deltaStr = (deltaSnow > 0) and string.format(" (+%d)", deltaSnow) or ""
		local lines = {}
		lines[#lines + 1] = string.format('<font color="#7ce8ff"><b>%s:</b> %d%s</font>', T("lbl_snowballs"), curSnow, deltaStr)
		if State.nearestGift then
			local arr, dir = getRelDir(State.nearestGift.pos)
			local col = (State.nearestGift.kind == "static") and "#46e1ff" or "#ffd24d"
			lines[#lines + 1] = string.format('<font color="%s"><b>%s:</b> %.0fm %s %s (%s)</font>',
				col, T("lbl_nearest"), State.nearestGift.dist, arr, dir, State.nearestGift.kind == "static" and State.nearestGift.id or "RAND")
		else
			lines[#lines + 1] = string.format('<font color="#9aa0ad"><b>%s:</b> %s</font>', T("lbl_nearest"), T("lbl_none"))
		end
		if not Config.hudCompact then
			lines[#lines + 1] = string.format('<font color="#ffd24d"><b>%s:</b> %d / 3</font>  <font color="#70e1ff"><b>%s:</b> %d</font>',
				T("lbl_waiting"), randCnt, T("lbl_static"), statAvailCnt)
			lines[#lines + 1] = string.format('<font color="#98f590"><b>%s:</b> %d | %s</font>',
				T("lbl_open"), State.openedCountSession, Config.autoCollect and "AFK: ON" or "AFK: OFF")
		end
		local newTxt = table.concat(lines, "\n")
		if newTxt ~= State.lastHudText then
			State.lastHudText = newTxt
			hudBody.Text = newTxt
		end
	end
end

-- === WINDUI BUILDER ===
local FnUI = {}
function FnUI.bindToggle(sec, title, cfgKey, onChange)
	local el = sec:Toggle({
		Title = title,
		Value = Config[cfgKey] == true,
		Callback = function(v)
			if isUiSyncGuarded() then return end
			Config[cfgKey] = v == true
			if onChange then onChange(v == true) end
		end,
	})
	table.insert(uiSyncers, function() if el and type(el.Set) == "function" then el:Set(Config[cfgKey] == true) end end)
	return el
end

function FnUI.bindSlider(sec, title, step, minV, maxV, cfgKey, onChange)
	local el = sec:Slider({
		Title = title,
		Step = step,
		Value = { Min = minV, Max = maxV, Default = Config[cfgKey] },
		Callback = function(v)
			if isUiSyncGuarded() then return end
			local num = tonumber(v)
			if num then
				Config[cfgKey] = num
				if onChange then onChange(num) end
			end
		end,
	})
	table.insert(uiSyncers, function() if el and type(el.Set) == "function" then el:Set(Config[cfgKey]) end end)
	return el
end

function FnUI.bindDropdown(sec, title, values, cfgKey, onChange)
	local el = sec:Dropdown({
		Title = title,
		Values = values,
		Value = Config[cfgKey],
		Callback = function(v)
			if isUiSyncGuarded() then return end
			if type(v) == "string" and v ~= "" then
				Config[cfgKey] = v
				if onChange then onChange(v) end
			end
		end,
	})
	table.insert(uiSyncers, function()
		if el then
			if type(el.Select) == "function" then pcall(function() el:Select(Config[cfgKey]) end)
			elseif type(el.Set) == "function" then pcall(function() el:Set(Config[cfgKey]) end) end
		end
	end)
	return el
end

local rebuildWindUI = nil
local LangChoices = {
	{ label = "Русский", code = "ru" },
	{ label = "English", code = "en" },
	{ label = "Українська", code = "uk" },
}

rebuildWindUI = function(silent)
	if State.unloaded then return end
	table.clear(uiSyncers)
	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
		if not loadFreshWindUI() then return end
	elseif not WindUI then
		if not loadFreshWindUI() then return end
	end

	local safeMk = (typeof(Config.menuKey) == "EnumItem" and Config.menuKey.EnumType == Enum.KeyCode and Config.menuKey ~= Enum.KeyCode.Unknown) and Config.menuKey or Enum.KeyCode.RightShift
	Config.menuKey = safeMk

	local Window = WindUI:CreateWindow({
		Title = "RTD Christmas",
		Icon = "gift",
		Author = "9icon",
		Folder = PUBLIC_DIR,
		Size = UDim2.fromOffset(560, 440),
		Transparent = true,
		Theme = Config.uiTheme or "Dark",
		Resizable = true,
		SideBarWidth = 155,
		ToggleKey = safeMk,
		OpenButton = {
			Title = "RTD Xmas",
			Icon = "gift",
			CornerRadius = UDim.new(0, 12),
			StrokeThickness = 1.5,
			Draggable = true,
			OnlyMobile = false,
			Enabled = true,
		},
	})
	activeWindow = Window
	State.syncGuardUntil = os.clock() + 0.40
	pcall(function()
		if type(Window.SetToggleKey) == "function" then Window:SetToggleKey(safeMk) end
		if type(Window.OnOpen) == "function" then Window:OnOpen(function() State.lastWindCbAt = os.clock() end) end
		if type(Window.OnClose) == "function" then Window:OnClose(function() State.lastWindCbAt = os.clock() end) end
		Window:Tag({ Title = "v1.0.0 RTD", Color = Color3.fromHex("#f5b942") })
	end)

	scanActiveGifts()

	-- 1. GIFTS & TP
	local tabGifts = Window:Tab({ Title = T("tab_gifts"), Icon = "gift" })
	do
		local secTp = tabGifts:Section({ Title = T("sec_tp"), Opened = true })
		FnUI.bindDropdown(secTp, T("opt_move_mode"), MOVE_MODES, "moveMode")
		FnUI.bindSlider(secTp, T("opt_fly_speed"), 5, 20, 200, "flySpeed")

		local initVals = {}
		for _, g in ipairs(State.activeGifts) do initVals[#initVals + 1] = g.label end
		if #initVals == 0 then initVals = { T("lbl_none") } end
		local selLabel = initVals[1]
		State.dropdownRef = secTp:Dropdown({
			Title = T("opt_sel_gift"),
			Values = initVals,
			Value = selLabel,
			Callback = function(v)
				if type(v) == "string" then
					selLabel = v
					for _, g in ipairs(State.activeGifts) do
						if g.label == v then State.selectedGiftKey = g.key; break end
					end
				end
			end,
		})

		secTp:Button({ Title = T("btn_tp_near"), Icon = "navigation", Callback = function()
			scanActiveGifts()
			if not State.nearestGift then notifyUser("RTD Xmas", T("msg_no_gifts"), "info", 2.0); return end
			task.spawn(moveToPosition, State.nearestGift.pos)
		end })

		secTp:Button({ Title = T("btn_tp_static"), Icon = "star", Callback = function()
			scanActiveGifts()
			local found = nil
			for _, g in ipairs(State.activeGifts) do
				if g.kind == "static" and not g.opened then found = g; break end
			end
			if not found then
				notifyUser("RTD Xmas", "No unopened static gifts found in Workspace", "info", 2.5)
				return
			end
			task.spawn(moveToPosition, found.pos)
		end })

		secTp:Button({ Title = T("btn_tp_sel"), Icon = "map-pin", Callback = function()
			scanActiveGifts()
			local target = nil
			for _, g in ipairs(State.activeGifts) do
				if g.key == State.selectedGiftKey or g.label == selLabel then target = g; break end
			end
			if not target then target = State.nearestGift end
			if not target then notifyUser("RTD Xmas", T("msg_no_gifts"), "info", 2.0); return end
			task.spawn(moveToPosition, target.pos)
		end })

		secTp:Button({ Title = T("btn_open_near"), Icon = "package-open", Callback = function()
			scanActiveGifts()
			if not State.nearestGift then notifyUser("RTD Xmas", T("msg_no_gifts"), "info", 2.0); return end
			task.spawn(function()
				local ok, r1, _, gain = collectSingleGift(State.nearestGift, true)
				notifyUser("Open Gift", string.format("ok=%s | +%d Snowballs | %s", tostring(ok), gain or 0, tostring(r1)), ok and "check" or "alert-triangle", 3.0)
			end)
		end })

		secTp:Button({ Title = T("btn_collect_all"), Icon = "sparkles", Callback = function()
			task.spawn(collectAllGifts, true)
		end })

		secTp:Button({ Title = T("btn_test_remote"), Icon = "radio", Callback = function()
			scanActiveGifts()
			if not State.nearestGift then notifyUser("RTD Xmas", T("msg_no_gifts"), "info", 2.0); return end
			task.spawn(function()
				local ok, r1, _, gain = collectSingleGift(State.nearestGift, false)
				notifyUser("Remote Open Test", string.format("ok=%s | +%d Snowballs | res=%s", tostring(ok), gain or 0, tostring(r1)), "radio", 3.5)
			end)
		end })

		secTp:Button({ Title = T("btn_refresh"), Icon = "refresh-cw", Callback = function()
			scanActiveGifts()
			refreshGiftDropdown()
		end })

		local secAuto = tabGifts:Section({ Title = T("sec_auto"), Opened = true })
		FnUI.bindToggle(secAuto, T("opt_auto_collect"), "autoCollect")
		FnUI.bindToggle(secAuto, T("opt_auto_static"), "autoIncludeStatic")
		FnUI.bindToggle(secAuto, T("opt_return_back"), "returnAfterCollect")
		FnUI.bindSlider(secAuto, T("opt_open_delay"), 0.05, 0.10, 2.00, "openDelay")
	end

	-- 2. ESP & HUD
	local tabEsp = Window:Tab({ Title = T("tab_esp"), Icon = "eye" })
	do
		local secE = tabEsp:Section({ Title = T("sec_esp"), Opened = true })
		FnUI.bindToggle(secE, T("opt_esp_on"), "espEnabled", function(v) if not v then clearAllEsp() end; syncTracerLoop() end)
		FnUI.bindDropdown(secE, T("opt_esp_style"), ESP_STYLES, "espStyle")
		FnUI.bindToggle(secE, T("opt_esp_dist"), "espShowDist")
		FnUI.bindToggle(secE, T("opt_esp_tracer"), "espTracer", syncTracerLoop)
		FnUI.bindDropdown(secE, T("opt_col_rand"), COLOR_NAMES, "espRandColor")
		FnUI.bindDropdown(secE, T("opt_col_stat"), COLOR_NAMES, "espStatColor")
		FnUI.bindToggle(secE, T("opt_show_opened"), "espShowOpened")

		local secH = tabEsp:Section({ Title = T("sec_hud"), Opened = true })
		FnUI.bindToggle(secH, T("opt_hud_on"), "hudEnabled", function(v) hudFrame.Visible = v end)
		FnUI.bindToggle(secH, T("opt_hud_compact"), "hudCompact", applyHudCompact)
		secH:Button({ Title = T("opt_hud_reset"), Icon = "rotate-ccw", Callback = function()
			hudFrame.Position = DEFAULT_HUD_POS
			saveHudLayout()
		end })
	end

	-- 3. INFO & FULL DUMP
	local tabInfo = Window:Tab({ Title = T("tab_info"), Icon = "file-text" })
	do
		local secL = tabInfo:Section({ Title = T("sec_info_live"), Opened = true })
		State.summaryPara = secL:Paragraph({
			Title = "ChristmasGiftsInfo & SnowballsInfo",
			Desc = buildSummaryText(),
		})
		local secD = tabInfo:Section({ Title = T("sec_dump"), Opened = true })
		secD:Button({ Title = T("btn_dump"), Icon = "download", Callback = function()
			runFullChristmasDump()
			notifyUser("RTD Dump", T("msg_dump_ok"), "check", 3.5)
		end })
	end

	-- 4. SETTINGS
	local tabSet = Window:Tab({ Title = T("tab_settings"), Icon = "settings" })
	do
		local secS = tabSet:Section({ Title = T("sec_set"), Opened = true })
		local langLabels, curLbl = {}, "Русский"
		for _, e in ipairs(LangChoices) do
			langLabels[#langLabels + 1] = e.label
			if e.code == CurrentLang then curLbl = e.label end
		end
		secS:Dropdown({
			Title = T("opt_lang"), Values = langLabels, Value = curLbl,
			Callback = function(val)
				for _, e in ipairs(LangChoices) do
					if e.label == val and e.code ~= CurrentLang then
						CurrentLang = e.code
						if writefile and ensureDir() then pcall(writefile, LANG_FILE, e.code) end
						task.defer(function() rebuildWindUI(true) end)
						break
					end
				end
			end,
		})
		local themes = { "Dark", "Light", "Rose", "Plant", "Red", "Indigo", "Sky", "Violet", "Amber", "Emerald", "Midnight" }
		FnUI.bindDropdown(secS, T("opt_theme"), themes, "uiTheme", function(v)
			if WindUI and type(WindUI.SetTheme) == "function" then pcall(function() WindUI:SetTheme(v) end) end
		end)
		pcall(function()
			secS:Keybind({
				Title = T("opt_menukey"),
				Value = Config.menuKey and Config.menuKey.Name or "RightShift",
				Callback = function(v)
					if isUiSyncGuarded() then return end
					if type(v) == "string" and v ~= "" and v ~= "None" and v ~= "Unknown" then
						local ok, kc = pcall(function() return Enum.KeyCode[v] end)
						if ok and kc and kc ~= Enum.KeyCode.Unknown then
							Config.menuKey = kc
							if activeWindow and type(activeWindow.SetToggleKey) == "function" then
								pcall(function() activeWindow:SetToggleKey(kc) end)
							end
						end
					end
				end,
			})
		end)
		secS:Button({ Title = T("opt_console"), Icon = "code", Callback = function()
			pcall(function() StarterGui:SetCore("DevConsoleVisible", true) end)
		end })
		secS:Button({ Title = "Telegram (@mi_sonik)", Desc = CONTACT_URL, Icon = "send", Callback = function()
			local clip = setclipboard or toclipboard
			if clip then pcall(clip, CONTACT_URL) end
			notifyUser(CONTACT_PLATFORM, CONTACT_URL, "check", 2.5)
		end })
		secS:Button({ Title = T("opt_unload"), Icon = "power", Callback = function()
			if ENV.__CsRtdXmasCleanup then pcall(ENV.__CsRtdXmasCleanup) end
		end })
	end

	pcall(function() tabGifts:Select() end)
	if not silent then
		notifyUser("RTD Christmas", T("msg_loaded") .. safeMk.Name, "gift", 3.5)
	end
end

-- === CLEAN UNLOAD ===
ENV.__CsRtdXmasCleanup = function()
	State.unloaded = true
	State.isCollecting = false
	clearAllEsp()
	syncTracerLoop()
	if State.tracerLine then pcall(function() State.tracerLine:Remove() end); State.tracerLine = nil end
	if activeWindow then pcall(function() activeWindow:Destroy() end); activeWindow = nil end
	if espRootFolder and espRootFolder.Parent then pcall(function() espRootFolder:Destroy() end) end
	if anchorFolder and anchorFolder.Parent then pcall(function() anchorFolder:Destroy() end) end
	if hudGui and hudGui.Parent then pcall(function() hudGui:Destroy() end) end
	for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
	table.clear(State.connections)
end

-- === STARTUP ===
do
	if not loadFreshWindUI() then
		warn("[RTD Christmas] Failed to load WindUI!")
		return
	end
	rebuildWindUI(false)
	syncTracerLoop()

	-- React instantly when ChristmasGiftsWaiting / ChristmasGiftsOpened / Snowballs change
	for _, attr in ipairs({ "ChristmasGiftsWaiting", "ChristmasGiftsOpened", "Snowballs" }) do
		addConn(localPlayer:GetAttributeChangedSignal(attr):Connect(function()
			if not State.unloaded then task.defer(tickLoop) end
		end))
	end

	task.spawn(function()
		while not State.unloaded do
			pcall(tickLoop)
			task.wait(0.35)
		end
	end)
end

print("[RTD Christmas Helper v1.0.0 | 9icon] Loaded!")
