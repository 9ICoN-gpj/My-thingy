local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__CsRtdCleanup then
	pcall(ENV.__CsRtdCleanup)
end
if _G ~= ENV then
	if _G.__CsRtdCleanup then
		pcall(_G.__CsRtdCleanup)
		_G.__CsRtdCleanup = nil
	end
	_G.__CsRtdNcHandler = nil
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local LogService = game:GetService("LogService")
local StarterGui = game:GetService("StarterGui")

local GUI_NAME = "CsRtdPublicHud"
local PUBLIC_DIR = "CsRtdPublic"
local LANG_FILE = PUBLIC_DIR .. "/_lang.txt"
local CONTACT_PLATFORM = "Telegram"
local CONTACT_URL = "https://t.me/mi_sonik"

local localPlayer = Players.LocalPlayer

-- === LOCALIZATION (RU / EN / UA) ===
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
	return "en"
end
local CurrentLang = detectInitialLang()

local LangData = {
	ru = {
		tab_scanner = "Сканер и Spy",
		tab_settings = "Настройки",
		tab_credits = "Авторы",

		sec_scan_ctrl = "TD Сканер и Remote Spy",
		sec_spy_filters = "Фильтры LIVE-записи",
		sec_quick_actions = "Быстрые действия",
		sec_appearance = "Внешний вид и язык",
		sec_configs = "Сетапы (Конфиги)",
		sec_tools = "Консоль и Выход",

		opt_open_scanner = "Показать / скрыть окно сканера",
		opt_scan_now = "Сделать полный снимок сейчас (SCAN NOW)",
		opt_start_live = "Запустить LIVE-запись (Remote Spy + UI)",
		opt_copy_log = "Остановить и скопировать лог (COPY LOG)",
		opt_clear_log = "Очистить лог сканера",

		opt_spy_out = "Перехват исходящих (FireServer / InvokeServer)",
		opt_spy_in = "Перехват входящих (OnClientEvent)",
		opt_spy_ui = "Записывать клики по кнопкам GUI",
		opt_spy_spawn = "Записывать спавн юнитов / башен / волн",
		opt_spy_stats = "Записывать изменения валюты и статов",
		opt_dump_modules = "Дампить базы данных (ModuleScripts) при SCAN NOW",
		opt_ignore_spam = "Авто-мут спам-ремоутов (анти-флуд)",

		opt_language = "Язык интерфейса",
		opt_theme = "Тема оформления",
		opt_menukey = "Клавиша меню",
		opt_devconsole = "Открыть консоль Roblox (без F9)",
		opt_resetui = "Сбросить позицию сканера",
		opt_unload = "Выгрузить скрипт",

		cfg_title = "СЕТАПЫ (КОНФИГИ)",
		cfg_placeholder = "Имя сетапа...",
		cfg_select = "Выбрать сетап",
		cfg_save = "Сохранить",
		cfg_load = "Загрузить",
		cfg_autoload = "Переключить автозагрузку (★)",
		cfg_copy = "Копировать JSON",
		cfg_del = "Удалить",
		cfg_copied = "Конфиг скопирован в буфер!",
		cfg_empty = "Пока нет сохранённых сетапов",
		cfg_nofs = "Экзекутор не поддерживает файлы",
		cfg_saved = "Сохранено: ",
		cfg_loaded = "Загружено: ",
		cfg_deleted = "Удалено: ",
		cfg_auto_on = "Автозагрузка: ",
		cfg_auto_off = "Автозагрузка снята",

		lbl_none = "Нет",
		wind_loaded = "Reverse TD Base v1.0 загружен! Меню: ",
		scan_copied = "Лог скопирован и сохранён в workspace/rtd_diag.txt",
		scan_cleared = "Лог очищен.",

		cred_by = "Разработчик",
		cred_l1 = "Базовый модуль и TD-сканер для Reverse Tower Defense от 9icon.",
		cred_l2 = "Сделано для анализа ремоутов, баз данных юнитов и сборки будущих функций.",
		cred_copy_tg = "Скопировать Telegram (@mi_sonik)",
		cred_copied = "Скопировано: ",
	},
	en = {
		tab_scanner = "Scanner & Spy",
		tab_settings = "Settings",
		tab_credits = "Credits",

		sec_scan_ctrl = "TD Scanner & Remote Spy",
		sec_spy_filters = "LIVE Recording Filters",
		sec_quick_actions = "Quick Actions",
		sec_appearance = "Appearance & Language",
		sec_configs = "Configs (Setups)",
		sec_tools = "Console & Exit",

		opt_open_scanner = "Show / Hide Floating Scanner",
		opt_scan_now = "Run Full Snapshot Now (SCAN NOW)",
		opt_start_live = "Start LIVE Recording (Remote Spy + UI)",
		opt_copy_log = "Stop & Copy Full Log (COPY LOG)",
		opt_clear_log = "Clear Scanner Log",

		opt_spy_out = "Spy Outgoing (FireServer / InvokeServer)",
		opt_spy_in = "Spy Incoming (OnClientEvent)",
		opt_spy_ui = "Track GUI Button Clicks",
		opt_spy_spawn = "Track Unit / Tower / Wave Spawns",
		opt_spy_stats = "Track Currency & Stat Changes",
		opt_dump_modules = "Dump Database ModuleScripts in SCAN NOW",
		opt_ignore_spam = "Auto-Mute Spammy Remotes (Anti-Flood)",

		opt_language = "Interface Language",
		opt_theme = "UI Theme",
		opt_menukey = "Menu Hotkey",
		opt_devconsole = "Open Roblox DevConsole (No F9)",
		opt_resetui = "Reset Scanner Position",
		opt_unload = "Unload Script",

		cfg_title = "CONFIGS (SETUPS)",
		cfg_placeholder = "Setup name...",
		cfg_select = "Select Setup",
		cfg_save = "Save",
		cfg_load = "Load",
		cfg_autoload = "Toggle Auto-Load (★)",
		cfg_copy = "Copy JSON",
		cfg_del = "Delete",
		cfg_copied = "Config copied to clipboard!",
		cfg_empty = "No saved setups yet",
		cfg_nofs = "Executor does not support file saving",
		cfg_saved = "Saved: ",
		cfg_loaded = "Loaded: ",
		cfg_deleted = "Deleted: ",
		cfg_auto_on = "Auto-load: ",
		cfg_auto_off = "Auto-load cleared",

		lbl_none = "None",
		wind_loaded = "Reverse TD Base v1.0 loaded! Menu: ",
		scan_copied = "Log copied & saved to workspace/rtd_diag.txt",
		scan_cleared = "Log cleared.",

		cred_by = "Developer",
		cred_l1 = "Base hub & TD Remote Spy for Reverse Tower Defense by 9icon.",
		cred_l2 = "Built for inspecting remotes, unit databases, and expanding features.",
		cred_copy_tg = "Copy Telegram (@mi_sonik)",
		cred_copied = "Copied: ",
	},
	uk = {
		tab_scanner = "Сканер і Spy",
		tab_settings = "Налаштування",
		tab_credits = "Автори",

		sec_scan_ctrl = "TD Сканер і Remote Spy",
		sec_spy_filters = "Фільтри LIVE-запису",
		sec_quick_actions = "Швидкі дії",
		sec_appearance = "Вигляд і мова",
		sec_configs = "Сетапи (Конфіги)",
		sec_tools = "Консоль і Вихід",

		opt_open_scanner = "Показати / сховати вікно сканера",
		opt_scan_now = "Зробити повний знімок зараз (SCAN NOW)",
		opt_start_live = "Запустити LIVE-запис (Remote Spy + UI)",
		opt_copy_log = "Зупинити й скопіювати лог (COPY LOG)",
		opt_clear_log = "Очистити лог сканера",

		opt_spy_out = "Перехоплення вихідних (FireServer / InvokeServer)",
		opt_spy_in = "Перехоплення вхідних (OnClientEvent)",
		opt_spy_ui = "Записувати кліки по кнопках GUI",
		opt_spy_spawn = "Записувати спавн юнітів / веж / хвиль",
		opt_spy_stats = "Записувати зміни валюти і статів",
		opt_dump_modules = "Дампити бази даних (ModuleScripts) при SCAN NOW",
		opt_ignore_spam = "Авто-мут спам-ремоутів (анти-флуд)",

		opt_language = "Мова інтерфейсу",
		opt_theme = "Тема оформлення",
		opt_menukey = "Клавіша меню",
		opt_devconsole = "Відкрити консоль Roblox (без F9)",
		opt_resetui = "Скинути позицію сканера",
		opt_unload = "Вивантажити скрипт",

		cfg_title = "СЕТАПИ (КОНФІГИ)",
		cfg_placeholder = "Назва сетапу...",
		cfg_select = "Обрати сетап",
		cfg_save = "Зберегти",
		cfg_load = "Завантажити",
		cfg_autoload = "Автозавантаження (★)",
		cfg_copy = "Копіювати JSON",
		cfg_del = "Видалити",
		cfg_copied = "Конфіг скопійовано в буфер!",
		cfg_empty = "Поки немає збережених сетапів",
		cfg_nofs = "Екзекутор не підтримує файли",
		cfg_saved = "Збережено: ",
		cfg_loaded = "Завантажено: ",
		cfg_deleted = "Видалено: ",
		cfg_auto_on = "Автозавантаження: ",
		cfg_auto_off = "Автозавантаження знято",

		lbl_none = "Нічого",
		wind_loaded = "Reverse TD Base v1.0 завантажено! Меню: ",
		scan_copied = "Лог скопійовано й збережено у workspace/rtd_diag.txt",
		scan_cleared = "Лог очищено.",

		cred_by = "Розробник",
		cred_l1 = "Базовий модуль та TD-сканер для Reverse Tower Defense від 9icon.",
		cred_l2 = "Створено для аналізу ремоутів, баз даних юнітів і подальшого розширення.",
		cred_copy_tg = "Скопіювати Telegram (@mi_sonik)",
		cred_copied = "Скопійовано: ",
	},
}

local function T(key)
	local pack = LangData[CurrentLang] or LangData.en
	return pack[key] or LangData.en[key] or key
end

-- === CONFIG & STATE ===
local Config = {
	spyOutgoing = true,
	spyIncoming = true,
	spyUiClicks = true,
	spySpawns = true,
	spyStats = true,
	dumpModules = true,
	ignoreSpamRemotes = true,

	uiTheme = "Dark",
	menuKey = Enum.KeyCode.RightShift,
}

local State = {
	unloaded = false,
	isOpen = false,
	connections = {},
	renderSteps = {},
	syncGuardUntil = 0,
	ncHookActive = false,
	pendingNcQueue = {},
	spamWindowStart = {},
	spamWindowCount = {},
	mutedSpamRemotes = {},
	liveActive = false,
	liveConns = {},
	liveLogs = {},
	liveIndexBySig = {},
	liveCounts = {},
	liveDupesTotal = 0,
	liveConfirmUntil = 0,
	snapshotText = "",
	errorLog = {},
	errorCounts = {},
	activeConfigName = nil,
	hasSavedLayoutFile = false,
}

local function addConn(c)
	if c then table.insert(State.connections, c) end
	return c
end

local function bindStep(name, prio, fn)
	pcall(function() RunService:UnbindFromRenderStep(name) end)
	RunService:BindToRenderStep(name, prio, fn)
	State.renderSteps[name] = true
end

local function attachGuiSafely(gui)
	local targetName = (gui and type(gui.Name) == "string" and gui.Name ~= "") and gui.Name or GUI_NAME
	local targets = {}
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then table.insert(targets, hui) end
	end
	table.insert(targets, CoreGui)
	if localPlayer then
		local pg = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 5)
		if pg then table.insert(targets, pg) end
	end
	for _, parent in ipairs(targets) do
		local existing = parent:FindFirstChild(targetName)
		if existing and existing ~= gui then pcall(function() existing:Destroy() end) end
		local ok = pcall(function() gui.Parent = parent end)
		if ok and gui.Parent == parent then return parent end
	end
	return nil
end

-- === SAFE VALUE / TABLE / BUFFER SERIALIZER ===
local function formatBuffer(buf)
	if not (buffer and type(buffer.len) == "function") then
		return "<buffer>"
	end
	local len = buffer.len(buf)
	local show = math.min(len, 24)
	local hex, ascii = {}, {}
	for i = 0, show - 1 do
		local b = buffer.readu8(buf, i)
		hex[#hex + 1] = string.format("%02X", b)
		ascii[#ascii + 1] = (b >= 32 and b <= 126) and string.char(b) or "."
	end
	local suffix = len > show and "..." or ""
	return string.format("buffer(%d)[%s%s | '%s%s']", len, table.concat(hex, " "), suffix, table.concat(ascii), suffix)
end

local function serializeVal(v, depth, seen)
	depth = depth or 0
	local tv = typeof(v)
	if tv == "nil" then return "nil"
	elseif tv == "boolean" then return v and "true" or "false"
	elseif tv == "number" then
		if v == math.floor(v) then return tostring(v) end
		return string.format("%.3f", v)
	elseif tv == "string" then
		local clean = v:gsub("[\r\n]+", " ")
		if #clean > 64 then clean = string.sub(clean, 1, 61) .. "..." end
		return '"' .. clean .. '"'
	elseif tv == "Instance" then
		local ok, fn = pcall(function() return v:GetFullName() end)
		return ok and (fn .. "[" .. v.ClassName .. "]") or tostring(v)
	elseif tv == "Vector3" then
		return string.format("V3(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z)
	elseif tv == "Vector2" then
		return string.format("V2(%.1f,%.1f)", v.X, v.Y)
	elseif tv == "CFrame" then
		local p = v.Position
		return string.format("CF(%.1f,%.1f,%.1f)", p.X, p.Y, p.Z)
	elseif tv == "Color3" then
		return string.format("RGB(%d,%d,%d)", math.floor(v.R * 255), math.floor(v.G * 255), math.floor(v.B * 255))
	elseif tv == "EnumItem" then
		return tostring(v)
	elseif tv == "buffer" then
		return formatBuffer(v)
	elseif tv == "table" then
		if depth >= 3 then return "{...}" end
		seen = seen or {}
		if seen[v] then return "<cycle>" end
		seen[v] = true
		local parts = {}
		local cnt = 0
		for k, val in pairs(v) do
			cnt = cnt + 1
			if cnt > 14 then
				parts[#parts + 1] = "...(+more)"
				break
			end
			local ks = type(k) == "number" and ("[" .. k .. "]") or tostring(k)
			parts[#parts + 1] = ks .. "=" .. serializeVal(val, depth + 1, seen)
		end
		seen[v] = nil
		return "{" .. table.concat(parts, ", ") .. "}"
	elseif tv == "function" then
		return "<fn>"
	end
	return tostring(v)
end

local function formatArgsList(args, count)
	local out = {}
	local n = math.min(count or #args, 8)
	for i = 1, n do
		out[#out + 1] = serializeVal(args[i], 0)
	end
	if (count or #args) > n then
		out[#out + 1] = "...(" .. tostring(count) .. " args)"
	end
	return table.concat(out, ", ")
end

local function fmtAttrs(inst)
	if not inst then return "" end
	local ok, a = pcall(function() return inst:GetAttributes() end)
	if not ok or type(a) ~= "table" then return "" end
	local t = {}
	for k, v in pairs(a) do
		t[#t + 1] = tostring(k) .. "=" .. serializeVal(v, 1)
	end
	table.sort(t)
	return #t > 0 and (" {" .. table.concat(t, ", ") .. "}") or ""
end

-- === CONSOLE ERROR CAPTURE ===
local liveLog = nil
addConn(LogService.MessageOut:Connect(function(msg, msgType)
	if State.unloaded then return end
	if msgType == Enum.MessageType.MessageError or msgType == Enum.MessageType.MessageWarning then
		local kind = msgType == Enum.MessageType.MessageError and "ERR" or "WARN"
		local rawMsg = tostring(msg)
		local sig = kind .. ":" .. rawMsg:gsub(":%d+:", ":N:")
		if not State.errorCounts[sig] then
			State.errorCounts[sig] = 1
			if #State.errorLog < 80 then
				table.insert(State.errorLog, string.format("[%.1f][%s] %s", os.clock() % 1000, kind, rawMsg))
			end
		else
			State.errorCounts[sig] = State.errorCounts[sig] + 1
		end
		if State.liveActive and liveLog then
			liveLog(string.format("[%s] %s", kind, rawMsg), sig)
		end
	end
end))

-- === SCREEN GUI + FLOATING TD SCANNER WINDOW ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = GUI_NAME
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 55
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local attachedParent = attachGuiSafely(screenGui)

local cursorGui = Instance.new("ScreenGui")
cursorGui.Name = "CsRtdCursorUnlocker"
cursorGui.ResetOnSpawn = false
cursorGui.IgnoreGuiInset = true
cursorGui.DisplayOrder = 10
attachGuiSafely(cursorGui)

local modalUnlocker = Instance.new("TextButton")
modalUnlocker.Name = "ModalUnlocker"
modalUnlocker.Size = UDim2.fromOffset(0, 0)
modalUnlocker.BackgroundTransparency = 1
modalUnlocker.Text = ""
modalUnlocker.Active = false
modalUnlocker.Modal = true
modalUnlocker.Visible = false
modalUnlocker.Parent = cursorGui

local scanWin = Instance.new("Frame")
scanWin.Name = "RtdScanner"
scanWin.Size = UDim2.fromOffset(490, 320)
scanWin.AnchorPoint = Vector2.new(0.5, 0)
scanWin.Position = UDim2.new(0.5, 0, 0, 64)
scanWin.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
scanWin.BorderSizePixel = 0
scanWin.Active = true
scanWin.Visible = true
scanWin.ZIndex = 130
scanWin.Parent = screenGui
Instance.new("UICorner", scanWin).CornerRadius = UDim.new(0, 8)

local ScanUI = {}
ScanUI.stroke = Instance.new("UIStroke", scanWin)
ScanUI.stroke.Color = Color3.fromRGB(235, 235, 245)
ScanUI.stroke.Thickness = 1.2

ScanUI.top = Instance.new("Frame")
ScanUI.top.Size = UDim2.new(1, -16, 0, 28)
ScanUI.top.Position = UDim2.fromOffset(8, 8)
ScanUI.top.BackgroundTransparency = 1
ScanUI.top.ZIndex = 131
ScanUI.top.Parent = scanWin

local function mkScanBtn(txt, x, w, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -4, 1, 0)
	b.Position = UDim2.new(x, 0, 0, 0)
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.ZIndex = 132
	b.Parent = ScanUI.top
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

ScanUI.btnLive = mkScanBtn("START LIVE", 0, 0.27, Color3.fromRGB(40, 145, 75))
ScanUI.btnCopy = mkScanBtn("COPY LOG", 0.28, 0.27, Color3.fromRGB(45, 105, 195))
ScanUI.btnScan = mkScanBtn("SCAN NOW", 0.56, 0.22, Color3.fromRGB(65, 65, 80))
ScanUI.btnMin = mkScanBtn("_", 0.79, 0.10, Color3.fromRGB(50, 50, 60))
ScanUI.btnClose = mkScanBtn("X", 0.90, 0.10, Color3.fromRGB(150, 45, 45))

ScanUI.status = Instance.new("TextLabel")
ScanUI.status.Size = UDim2.new(1, -16, 0, 18)
ScanUI.status.Position = UDim2.fromOffset(8, 40)
ScanUI.status.BackgroundTransparency = 1
ScanUI.status.Font = Enum.Font.Gotham
ScanUI.status.TextSize = 11
ScanUI.status.TextXAlignment = Enum.TextXAlignment.Left
ScanUI.status.TextColor3 = Color3.fromRGB(180, 225, 255)
ScanUI.status.Text = "[Reverse TD v1.0] Press SCAN NOW in Lobby/Match or START LIVE before clicking."
ScanUI.status.ZIndex = 131
ScanUI.status.Parent = scanWin

ScanUI.scroll = Instance.new("ScrollingFrame")
ScanUI.scroll.Size = UDim2.new(1, -16, 1, -68)
ScanUI.scroll.Position = UDim2.fromOffset(8, 60)
ScanUI.scroll.BackgroundColor3 = Color3.fromRGB(9, 9, 13)
ScanUI.scroll.BorderSizePixel = 0
ScanUI.scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ScanUI.scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScanUI.scroll.ScrollBarThickness = 4
ScanUI.scroll.ZIndex = 131
ScanUI.scroll.Parent = scanWin

ScanUI.box = Instance.new("TextBox")
ScanUI.box.Size = UDim2.new(1, -8, 0, 0)
ScanUI.box.Position = UDim2.fromOffset(4, 4)
ScanUI.box.AutomaticSize = Enum.AutomaticSize.Y
ScanUI.box.BackgroundTransparency = 1
ScanUI.box.TextColor3 = Color3.fromRGB(220, 220, 225)
ScanUI.box.Font = Enum.Font.Code
ScanUI.box.TextSize = 11
ScanUI.box.TextXAlignment = Enum.TextXAlignment.Left
ScanUI.box.TextYAlignment = Enum.TextYAlignment.Top
ScanUI.box.TextWrapped = true
ScanUI.box.MultiLine = true
ScanUI.box.ClearTextOnFocus = false
ScanUI.box.TextEditable = false
ScanUI.box.Text = "[Reverse TD v1.0] Ready. Use SCAN NOW for full DB/Remotes dump, or START LIVE for Remote Spy."
ScanUI.box.ZIndex = 132
ScanUI.box.Parent = ScanUI.scroll

ScanUI.compact = false
local function setScannerCompact(c)
	ScanUI.compact = c == true
	if ScanUI.compact then
		scanWin.Size = UDim2.fromOffset(430, 66)
		ScanUI.scroll.Visible = false
	else
		scanWin.Size = UDim2.fromOffset(490, 320)
		ScanUI.scroll.Visible = true
	end
end

-- === DRAGGABLE SCANNER & POSITION PERSISTENCE ===
local LAYOUT_FILE = PUBLIC_DIR .. "/_layout.json"
local defaultScanPos = scanWin.Position

local function ensurePublicDir()
	if not (isfolder and makefolder) then return false end
	local ok, ex = pcall(isfolder, PUBLIC_DIR)
	if ok and not ex then pcall(makefolder, PUBLIC_DIR) end
	return true
end

local function captureHudLayout()
	local p = scanWin.Position
	return { scanner = { xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset } }
end

local function saveHudLayout()
	if not (writefile and ensurePublicDir()) then return end
	local okE, enc = pcall(function() return HttpService:JSONEncode(captureHudLayout()) end)
	if okE and enc then
		pcall(writefile, LAYOUT_FILE, enc)
		State.hasSavedLayoutFile = true
	end
end

local function applyHudLayout(tbl)
	if type(tbl) ~= "table" or type(tbl.scanner) ~= "table" then return end
	local d = tbl.scanner
	if type(d.xo) == "number" and type(d.yo) == "number" then
		scanWin.Position = UDim2.new(d.xs or 0, d.xo, d.ys or 0, d.yo)
	end
end

if isfile and readfile then
	local okE, ex = pcall(isfile, LAYOUT_FILE)
	if okE and ex then
		local okR, raw = pcall(readfile, LAYOUT_FILE)
		if okR and type(raw) == "string" then
			local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if okD and type(dec) == "table" then
				State.hasSavedLayoutFile = true
				applyHudLayout(dec)
			end
		end
	end
end

do
	local dragging, activeInp, dragStart, startPos, moved = false, nil, nil, nil, false
	addConn(scanWin.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging, activeInp, dragStart, startPos, moved = true, inp, inp.Position, scanWin.Position, false
		end
	end))
	addConn(UIS.InputChanged:Connect(function(inp)
		if not dragging then return end
		if inp == activeInp or (activeInp and activeInp.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = inp.Position - dragStart
			if delta.Magnitude > 5 then moved = true end
			if moved then
				scanWin.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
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

-- === LIVE LOG ENGINE (INFINITE + AUTO-DEDUP [xN]) ===
liveLog = function(msg, customSig)
	local text = tostring(msg)
	local sig = customSig or text:gsub("%d+%.?%d*", "N")
	if State.liveIndexBySig[sig] then
		State.liveCounts[sig] = (State.liveCounts[sig] or 1) + 1
		State.liveDupesTotal = State.liveDupesTotal + 1
		return
	end
	table.insert(State.liveLogs, {
		t = string.format("%.1f", os.clock() % 10000),
		text = text,
		sig = sig,
	})
	State.liveIndexBySig[sig] = #State.liveLogs
	State.liveCounts[sig] = 1
end

local function clearLiveLogs()
	table.clear(State.liveLogs)
	table.clear(State.liveIndexBySig)
	table.clear(State.liveCounts)
	table.clear(State.spamWindowStart)
	table.clear(State.spamWindowCount)
	table.clear(State.mutedSpamRemotes)
	State.liveDupesTotal = 0
end

local function stopLiveScanner()
	State.liveActive = false
	for _, c in ipairs(State.liveConns) do pcall(function() c:Disconnect() end) end
	table.clear(State.liveConns)
end

-- === ZERO-RECURSION OUTGOING REMOTE SPY HOOK (INSTALLED ONCE PER SESSION) ===
ENV.__CsRtdNcHandler = function(self, method, ...)
	if State.unloaded or not State.liveActive or not Config.spyOutgoing then return end
	if #State.pendingNcQueue >= 120 then return end
	local n = select("#", ...)
	local a1, a2, a3, a4, a5, a6 = ...
	State.pendingNcQueue[#State.pendingNcQueue + 1] = { method, self, n, a1, a2, a3, a4, a5, a6 }
end

if ENV.__CsRtdNcInstalled then
	State.ncHookActive = true
elseif getnamecallmethod then
	local wrap = newcclosure or function(f) return f end
	if hookmetamethod then
		pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local h = ENV.__CsRtdNcHandler
				if h then
					local m = getnamecallmethod()
					if m == "FireServer" or m == "InvokeServer" then
						if not (checkcaller and checkcaller()) then
							h(self, m, ...)
						end
					end
				end
				return oldNc(self, ...)
			end))
			ENV.__CsRtdNcInstalled = true
			State.ncHookActive = true
		end)
	elseif getrawmetatable and setreadonly then
		pcall(function()
			local mt = getrawmetatable(game)
			local oldNc = mt.__namecall
			setreadonly(mt, false)
			mt.__namecall = wrap(function(self, ...)
				local h = ENV.__CsRtdNcHandler
				if h then
					local m = getnamecallmethod()
					if m == "FireServer" or m == "InvokeServer" then
						if not (checkcaller and checkcaller()) then
							h(self, m, ...)
						end
					end
				end
				return oldNc(self, ...)
			end)
			setreadonly(mt, true)
			ENV.__CsRtdNcInstalled = true
			State.ncHookActive = true
		end)
	end
end

local function checkRemoteSpam(remInst, dirTag)
	if not Config.ignoreSpamRemotes then return false end
	if State.mutedSpamRemotes[remInst] then return true end
	local now = os.clock()
	local win = State.spamWindowStart[remInst]
	if not win or (now - win) >= 1.0 then
		State.spamWindowStart[remInst] = now
		State.spamWindowCount[remInst] = 1
		return false
	end
	local c = (State.spamWindowCount[remInst] or 0) + 1
	State.spamWindowCount[remInst] = c
	if c >= 16 then
		State.mutedSpamRemotes[remInst] = true
		local ok, fn = pcall(function() return remInst:GetFullName() end)
		liveLog(string.format("[SPAM_MUTED_%s] %s (>15/sec)", dirTag, ok and fn or tostring(remInst)), "SPAM|" .. dirTag .. "|" .. tostring(fn))
		return true
	end
	return false
end

-- Drain queued outgoing Remote Spy calls safely on Heartbeat
addConn(RunService.Heartbeat:Connect(function()
	if State.unloaded or #State.pendingNcQueue == 0 then return end
	local q = State.pendingNcQueue
	State.pendingNcQueue = {}
	if not (State.liveActive and Config.spyOutgoing) then return end
	for _, item in ipairs(q) do
		local method, rem, argc = item[1], item[2], item[3]
		if typeof(rem) == "Instance" and not checkRemoteSpam(rem, "OUT") then
			local ok, full = pcall(function() return rem:GetFullName() end)
			local rName = ok and full or tostring(rem)
			local argsTbl = { item[4], item[5], item[6], item[7], item[8], item[9] }
			local argStr = formatArgsList(argsTbl, argc)
			local tag = (method == "InvokeServer") and "OUT_RF" or "OUT_RE"
			local sig = tag .. "|" .. rName .. "|" .. argStr:gsub("%d+%.?%d*", "N")
			liveLog(string.format("[%s] %s(%s)", tag, rName, argStr), sig)
		end
	end
end))

-- === TD-ORIENTED STATIC SNAPSHOT (NON-BLOCKING) ===
local DATA_MODULE_KEYWORDS = {
	"unit", "tower", "enemy", "mob", "wave", "map", "stage", "level", "shop", "banner",
	"gacha", "crate", "ability", "skill", "upgrade", "config", "data", "stat", "info",
	"catalog", "database", "setting", "reward", "quest", "mode", "difficult", "cost",
	"trait", "buff", "status", "effect", "perk", "deck", "loadout", "economy", "item",
}

local SKIP_MODULE_KEYWORDS = {
	"controller", "client", "handler", "manager", "ui", "gui", "vfx", "fx", "sound",
	"audio", "camera", "anim", "input", "knit", "promise", "trove", "signal", "maid",
	"janitor", "fusion", "roact", "react", "vide", "profile", "cmdr", "topbar",
}

local function shouldSafeRequireModule(ms)
	local low = string.lower(ms.Name)
	local pLow = ms.Parent and string.lower(ms.Parent.Name) or ""
	for _, bad in ipairs(SKIP_MODULE_KEYWORDS) do
		if low:find(bad, 1, true) then return false end
	end
	for _, good in ipairs(DATA_MODULE_KEYWORDS) do
		if low:find(good, 1, true) or pLow:find(good, 1, true) then
			return true
		end
	end
	return false
end

local function summarizeModuleTable(tbl)
	if type(tbl) ~= "table" then return type(tbl) .. "=" .. serializeVal(tbl, 1) end
	local keys = {}
	local sampleKey, sampleVal = nil, nil
	for k, v in pairs(tbl) do
		keys[#keys + 1] = tostring(k)
		if not sampleKey and type(v) == "table" then
			sampleKey, sampleVal = k, v
		end
	end
	table.sort(keys)
	local shown = {}
	for i = 1, math.min(#keys, 14) do shown[#shown + 1] = keys[i] end
	local header = string.format("keys(%d)=[%s%s]", #keys, table.concat(shown, ", "), #keys > 14 and ", ..." or "")
	if sampleKey ~= nil then
		return header .. " | sample[" .. tostring(sampleKey) .. "]=" .. serializeVal(sampleVal, 1)
	end
	return header
end

local function dumpValueTree(root, prefix, depth, out, limitRef)
	if not root or depth > 4 or limitRef.n >= 120 then return end
	for _, ch in ipairs(root:GetChildren()) do
		if limitRef.n >= 120 then return end
		if ch:IsA("ValueBase") then
			limitRef.n = limitRef.n + 1
			out[#out + 1] = string.format("%s%s [%s] = %s%s", prefix, ch.Name, ch.ClassName, serializeVal(ch.Value, 1), fmtAttrs(ch))
		elseif ch:IsA("Folder") or ch:IsA("Configuration") then
			limitRef.n = limitRef.n + 1
			out[#out + 1] = string.format("%s%s [%s] (%d)%s", prefix, ch.Name, ch.ClassName, #ch:GetChildren(), fmtAttrs(ch))
			dumpValueTree(ch, prefix .. "  ", depth + 1, out, limitRef)
		end
	end
end

local function runTdSnapshotAsync(onDone)
	task.spawn(function()
		local out = {}
		local function add(s) out[#out + 1] = s end

		add("=== [REVERSE TOWER DEFENSE SCANNER v1.0 | WindUI] ===")
		add(string.format("PlaceId=%d | GameId=%d | NcSpy=%s | Players=%d",
			game.PlaceId, game.GameId, tostring(State.ncHookActive), #Players:GetPlayers()))

		-- 1. PLAYER DATA & ATTRIBUTES
		add("\n=== 1. PLAYER DATA, LEADERSTATS & ATTRIBUTES ===")
		if localPlayer then
			add("  LocalPlayer: " .. localPlayer.Name .. fmtAttrs(localPlayer))
			local lim = { n = 0 }
			dumpValueTree(localPlayer, "  ", 0, out, lim)
		end
		task.wait()

		-- 2. NETWORK FRAMEWORK DETECTOR + ALL REMOTES
		add("\n=== 2. NETWORK FRAMEWORK & REMOTES ===")
		local frameworks = {}
		local remotesList = {}
		local scanned = 0
		for _, root in ipairs({ ReplicatedStorage, Workspace }) do
			for _, d in ipairs(root:GetDescendants()) do
				scanned = scanned + 1
				if scanned % 350 == 0 then task.wait() end
				local ln = string.lower(d.Name)
				if ln == "knit" or ln == "bridgenet" or ln == "bridgenet2" or ln == "bytenet" or ln == "blink" or ln == "warp" or ln == "red" or ln == "zap" then
					frameworks[d.Name .. " (" .. d:GetFullName() .. ")"] = true
				end
				if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
					remotesList[#remotesList + 1] = string.format("  [%s] %s%s", d.ClassName, d:GetFullName(), fmtAttrs(d))
				end
			end
		end
		local fwNames = {}
		for k in pairs(frameworks) do fwNames[#fwNames + 1] = k end
		table.sort(fwNames)
		add("  Detected Frameworks: " .. (#fwNames > 0 and table.concat(fwNames, ", ") or "Standard Roblox Remotes"))
		add(string.format("  Total Remotes Found: %d", #remotesList))
		table.sort(remotesList)
		for i = 1, math.min(#remotesList, 140) do add(remotesList[i]) end
		if #remotesList > 140 then add("  ...(" .. tostring(#remotesList - 140) .. " more remotes omitted)") end
		task.wait()

		-- 3. REPLICATEDSTORAGE STRUCTURE & TD MODULE DATABASES
		add("\n=== 3. REPLICATEDSTORAGE & TD DATABASES ===")
		for _, ch in ipairs(ReplicatedStorage:GetChildren()) do
			add(string.format("  RS.%s [%s] (%d)%s", ch.Name, ch.ClassName, #ch:GetChildren(), fmtAttrs(ch)))
		end
		local allMods = {}
		local modChecked = 0
		for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
			modChecked = modChecked + 1
			if modChecked % 350 == 0 then task.wait() end
			if d:IsA("ModuleScript") then
				allMods[#allMods + 1] = d
			end
		end
		add(string.format("  Total RS ModuleScripts: %d", #allMods))
		if Config.dumpModules then
			local dumped = 0
			for _, ms in ipairs(allMods) do
				if dumped >= 35 then break end
				if shouldSafeRequireModule(ms) then
					local okR, res = pcall(require, ms)
					if okR then
						dumped = dumped + 1
						add("  MOD " .. ms:GetFullName() .. " -> " .. summarizeModuleTable(res))
					else
						add("  MOD_ERR " .. ms:GetFullName() .. " -> " .. tostring(res))
					end
					if dumped % 5 == 0 then task.wait() end
				end
			end
		end
		-- Also list first 40 module names if not dumped
		local modNames = {}
		for i = 1, math.min(#allMods, 45) do
			modNames[#modNames + 1] = allMods[i]:GetFullName():gsub("^ReplicatedStorage%.", "RS.")
		end
		add("  Module List (top 45): " .. table.concat(modNames, " | "))
		task.wait()

		-- 4. WORKSPACE ARENA / UNITS / TOWERS / WAYPOINTS
		add("\n=== 4. WORKSPACE STRUCTURE (ARENA / UNITS / TOWERS / PATHS) ===")
		local tdKeywords = {
			"map", "arena", "unit", "ally", "allies", "enemy", "enemies", "mob", "tower",
			"defense", "waypoint", "node", "path", "track", "base", "spawn", "plot", "game",
			"match", "round", "entity", "entities", "npc", "wave", "lane", "folder",
		}
		local function isTdFolderName(nm)
			local l = string.lower(nm)
			for _, kw in ipairs(tdKeywords) do
				if l:find(kw, 1, true) then return true end
			end
			return false
		end
		for _, ch in ipairs(Workspace:GetChildren()) do
			if ch.Name ~= "Camera" and ch.Name ~= "Terrain" then
				add(string.format("  WS.%s [%s] (%d)%s", ch.Name, ch.ClassName, #ch:GetChildren(), fmtAttrs(ch)))
				if isTdFolderName(ch.Name) and #ch:GetChildren() > 0 then
					local kids = ch:GetChildren()
					for i = 1, math.min(#kids, 12) do
						local k = kids[i]
						local vals = {}
						for _, sub in ipairs(k:GetChildren()) do
							if sub:IsA("ValueBase") then
								vals[#vals + 1] = sub.Name .. "=" .. serializeVal(sub.Value, 1)
							elseif sub:IsA("Humanoid") then
								vals[#vals + 1] = string.format("HP=%.0f/%.0f WS=%.1f", sub.Health, sub.MaxHealth, sub.WalkSpeed)
							end
						end
						local vStr = #vals > 0 and (" [" .. table.concat(vals, ", ") .. "]") or ""
						add(string.format("    - %s [%s] (%d)%s%s", k.Name, k.ClassName, #k:GetChildren(), fmtAttrs(k), vStr))
					end
					if #kids > 12 then add("    - ...(" .. tostring(#kids - 12) .. " more)") end
				end
			end
		end
		task.wait()

		-- 5. COLLECTIONSERVICE TAGS
		add("\n=== 5. COLLECTIONSERVICE TAGS ===")
		if type(CollectionService.GetAllTags) == "function" then
			local okT, tags = pcall(function() return CollectionService:GetAllTags() end)
			if okT and type(tags) == "table" then
				table.sort(tags)
				for i = 1, math.min(#tags, 40) do
					local tg = tags[i]
					local tagged = CollectionService:GetTagged(tg)
					local sample = tagged[1] and tagged[1]:GetFullName() or "none"
					add(string.format("  Tag '%s' (%d) | sample=%s", tg, #tagged, sample))
				end
			end
		else
			add("  GetAllTags() not available on this executor.")
		end
		task.wait()

		-- 6. PLAYERGUI SCREENS & VISIBLE BUTTONS
		add("\n=== 6. PLAYERGUI SCREENS & VISIBLE BUTTONS ===")
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g.Name ~= GUI_NAME and g.Name ~= "CsRtdCursorUnlocker" and g.Name ~= "WindUI" then
					local en = g:IsA("LayerCollector") and (" Enabled=" .. tostring(g.Enabled)) or ""
					add(string.format("  GUI: %s [%s]%s (%d)", g.Name, g.ClassName, en, #g:GetChildren()))
					if g:IsA("LayerCollector") and g.Enabled then
						local btns, txts = {}, {}
						local c = 0
						for _, d in ipairs(g:GetDescendants()) do
							c = c + 1
							if c % 300 == 0 then task.wait() end
							if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
								if #btns < 20 then
									local bt = d:IsA("TextButton") and d.Text or ""
									if bt == "" then
										local tl = d:FindFirstChildWhichIsA("TextLabel", true)
										if tl then bt = tl.Text end
									end
									bt = bt:gsub("[\r\n]+", " ")
									btns[#btns + 1] = d.Name .. (bt ~= "" and ("('" .. string.sub(bt, 1, 24) .. "')") or "")
								end
							elseif d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
								if #txts < 15 then
									local clean = d.Text:gsub("[\r\n]+", " ")
									if #clean <= 32 then txts[#txts + 1] = d.Name .. "='" .. clean .. "'" end
								end
							end
						end
						if #btns > 0 then add("    Buttons: " .. table.concat(btns, " | ")) end
						if #txts > 0 then add("    Labels: " .. table.concat(txts, " | ")) end
					end
				end
			end
		end

		if #State.errorLog > 0 then
			add("\n=== 7. CONSOLE WARNINGS/ERRORS (" .. tostring(#State.errorLog) .. " unique) ===")
			for _, el in ipairs(State.errorLog) do add("  " .. el) end
		end

		State.snapshotText = table.concat(out, "\n")
		if onDone then onDone() end
	end)
end

local function buildFullDiagnosticText()
	local parts = {}
	if State.snapshotText ~= "" then
		parts[#parts + 1] = State.snapshotText
	else
		parts[#parts + 1] = "=== [REVERSE TOWER DEFENSE LIVE LOG v1.0] ==="
	end
	if #State.liveLogs > 0 then
		parts[#parts + 1] = string.format("\n=== LIVE REMOTE SPY & ACTION LOG (%d unique | %d dupes cut) ===",
			#State.liveLogs, State.liveDupesTotal)
		for _, e in ipairs(State.liveLogs) do
			local cnt = State.liveCounts[e.sig] or 1
			if cnt > 1 then
				parts[#parts + 1] = string.format("[%s] %s [x%d]", e.t, e.text, cnt)
			else
				parts[#parts + 1] = string.format("[%s] %s", e.t, e.text)
			end
		end
	end
	return table.concat(parts, "\n")
end

local function refreshScanBox()
	local full = buildFullDiagnosticText()
	ScanUI.box.Text = #full > 12000
		and ("...(preview shows tail; full log in clipboard & workspace/rtd_diag.txt)...\n" .. string.sub(full, -11500))
		or full
	ScanUI.status.Text = string.format("Ready | Live: %d unique (%d dupes cut) | NcSpy=%s -> COPY LOG",
		#State.liveLogs, State.liveDupesTotal, tostring(State.ncHookActive))
	return full
end

-- === WINDUI LOADER & BRIDGE ===
local activeWindow = nil
local WindUI = nil
local winduiFactory = nil
local windOpenHint = nil
local uiSyncers = {}
local isSyncingUI = false

local function loadFreshWindUI()
	if not winduiFactory then
		local okS, rawSrc = pcall(function()
			return game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua")
		end)
		if not okS or type(rawSrc) ~= "string" then return nil, tostring(rawSrc) end
		local fn, err = loadstring(rawSrc)
		if type(fn) ~= "function" then return nil, tostring(err) end
		winduiFactory = fn
	end
	local okW, lib = pcall(winduiFactory)
	if not okW or type(lib) ~= "table" then return nil, tostring(lib) end
	WindUI = lib
	return WindUI
end

do
	local lib, err = loadFreshWindUI()
	if not lib then
		warn("[Reverse TD Base] Failed to load WindUI:", tostring(err))
		return
	end
end

local function isUiSyncGuarded()
	return isSyncingUI or (os.clock() < State.syncGuardUntil)
end

local function syncWindUIFromConfig()
	if isSyncingUI or State.unloaded then return end
	isSyncingUI = true
	State.syncGuardUntil = os.clock() + 0.45
	for _, fn in ipairs(uiSyncers) do pcall(fn) end
	isSyncingUI = false
end

local function notifyUser(title, content, icon, duration)
	if WindUI and type(WindUI.Notify) == "function" then
		pcall(function()
			WindUI:Notify({
				Title = tostring(title or "Reverse TD"),
				Content = tostring(content or ""),
				Icon = icon or "info",
				Duration = duration or 3.5,
			})
		end)
	end
end

local function isWindWindowOpen()
	local w = activeWindow
	if not w then return false end
	if type(w.Closed) == "boolean" then return not w.Closed end
	if type(w.Opened) == "boolean" then return w.Opened end
	local ui = w.UIElements
	local m = ui and (ui.Main or ui.MainFrame or ui.Window)
	if m and typeof(m) == "Instance" then
		if not m.Visible then return false end
		return m.AbsoluteSize.X > 15 and m.AbsoluteSize.Y > 15
	end
	return windOpenHint == true
end

local function setMenuOpen(open)
	local want = open == true
	windOpenHint = want
	if not activeWindow then return end
	if want then
		if type(activeWindow.Open) == "function" then pcall(function() activeWindow:Open() end)
		elseif type(activeWindow.Toggle) == "function" and not isWindWindowOpen() then pcall(function() activeWindow:Toggle() end) end
	else
		if type(activeWindow.Close) == "function" then pcall(function() activeWindow:Close() end)
		elseif type(activeWindow.Toggle) == "function" and isWindWindowOpen() then pcall(function() activeWindow:Toggle() end) end
	end
end

-- Cursor Unlocker (ONLY when WindUI menu is open — scanner NEVER blocks camera/mouse!)
local savedMouseBehavior, savedMouseIcon, cursorUnlocked = nil, nil, false
local function restoreCursor()
	modalUnlocker.Visible = false
	State.isOpen = false
	if not cursorUnlocked then return end
	cursorUnlocked = false
	if savedMouseBehavior ~= nil then
		pcall(function()
			UIS.MouseBehavior = savedMouseBehavior
			UIS.MouseIconEnabled = savedMouseIcon
		end)
		savedMouseBehavior, savedMouseIcon = nil, nil
	end
end

bindStep("CsRtdCursorGuard", Enum.RenderPriority.Last.Value + 120, function()
	if State.unloaded then return end
	local want = isWindWindowOpen()
	State.isOpen = want
	if modalUnlocker.Visible ~= want then modalUnlocker.Visible = want end
	if want then
		if not cursorUnlocked then
			cursorUnlocked = true
			savedMouseBehavior = UIS.MouseBehavior
			savedMouseIcon = UIS.MouseIconEnabled
		end
		if not UIS.MouseIconEnabled then UIS.MouseIconEnabled = true end
		if UIS.MouseBehavior ~= Enum.MouseBehavior.Default then UIS.MouseBehavior = Enum.MouseBehavior.Default end
	elseif cursorUnlocked then
		restoreCursor()
	end
end)

-- === START LIVE TD REMOTE SPY + UI CLICK + SPAWN TRACKER ===
local function startLiveScanner()
	stopLiveScanner()
	clearLiveLogs()
	State.liveActive = true
	scanWin.Visible = true
	setScannerCompact(true)
	setMenuOpen(false)
	ScanUI.status.Text = "LIVE ON (Remote Spy + UI + Spawns) | RightShift -> COPY LOG"

	-- Also run a fresh background snapshot so the final log has BOTH static DB + live actions!
	runTdSnapshotAsync(nil)

	-- 1. Incoming RemoteEvent Spy
	local hookedRemotes = {}
	local function hookIncomingRemote(inst)
		if not (inst and inst:IsA("RemoteEvent")) or hookedRemotes[inst] then return end
		hookedRemotes[inst] = true
		table.insert(State.liveConns, inst.OnClientEvent:Connect(function(...)
			if not (State.liveActive and Config.spyIncoming) then return end
			if checkRemoteSpam(inst, "IN") then return end
			local argc = select("#", ...)
			local argStr = formatArgsList({ ... }, argc)
			local ok, fn = pcall(function() return inst:GetFullName() end)
			local rName = ok and fn or inst.Name
			local sig = "IN_RE|" .. rName .. "|" .. argStr:gsub("%d+%.?%d*", "N")
			liveLog(string.format("[IN_RE] %s(%s)", rName, argStr), sig)
		end))
	end
	if Config.spyIncoming then
		for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
			if d:IsA("RemoteEvent") then hookIncomingRemote(d) end
		end
		table.insert(State.liveConns, ReplicatedStorage.DescendantAdded:Connect(function(d)
			if State.liveActive and Config.spyIncoming and d:IsA("RemoteEvent") then
				hookIncomingRemote(d)
			end
		end))
	end

	-- 2. GUI Button Click Tracker
	local hookedBtns = {}
	local function hookGuiButton(btn)
		if not (btn and (btn:IsA("TextButton") or btn:IsA("ImageButton"))) or hookedBtns[btn] then return end
		if btn:IsDescendantOf(screenGui) or btn:IsDescendantOf(cursorGui) then return end
		local anc = btn:FindFirstAncestorOfClass("ScreenGui")
		if anc and (anc.Name == "WindUI" or anc.Name == GUI_NAME) then return end
		hookedBtns[btn] = true
		table.insert(State.liveConns, btn.MouseButton1Click:Connect(function()
			if not (State.liveActive and Config.spyUiClicks) then return end
			local txt = btn:IsA("TextButton") and btn.Text or ""
			if txt == "" then
				local tl = btn:FindFirstChildWhichIsA("TextLabel", true)
				if tl then txt = tl.Text end
			end
			txt = txt:gsub("[\r\n]+", " ")
			local full = btn:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui%.", "PG.")
			liveLog(string.format("[UI_CLICK] %s (txt='%s')", full, string.sub(txt, 1, 32)), "UICLICK|" .. full)
		end))
	end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg and Config.spyUiClicks then
		for _, g in ipairs(pg:GetChildren()) do
			if g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "CsRtdCursorUnlocker" then
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("TextButton") or d:IsA("ImageButton") then hookGuiButton(d) end
				end
				table.insert(State.liveConns, g.DescendantAdded:Connect(function(d)
					if State.liveActive and Config.spyUiClicks and (d:IsA("TextButton") or d:IsA("ImageButton")) then
						hookGuiButton(d)
					end
				end))
			end
		end
	end

	-- 3. Workspace Spawn Tracker (Units / Towers / Waves / Enemies)
	if Config.spySpawns then
		local function watchSpawnFolder(folder, prefix)
			if not folder then return end
			table.insert(State.liveConns, folder.ChildAdded:Connect(function(ch)
				if not (State.liveActive and Config.spySpawns) then return end
				task.defer(function()
					if not (State.liveActive and ch and ch.Parent) then return end
					local sig = "SPAWN|" .. prefix .. "|" .. ch.Name .. "|" .. ch.ClassName
					liveLog(string.format("[SPAWN] %s.%s [%s]%s", prefix, ch.Name, ch.ClassName, fmtAttrs(ch)), sig)
				end)
			end))
		end
		watchSpawnFolder(Workspace, "WS")
		for _, ch in ipairs(Workspace:GetChildren()) do
			if ch:IsA("Folder") or ch:IsA("Model") then
				local low = string.lower(ch.Name)
				if low:find("unit", 1, true) or low:find("tower", 1, true) or low:find("enem", 1, true)
					or low:find("mob", 1, true) or low:find("entit", 1, true) or low:find("all", 1, true)
					or low:find("npc", 1, true) or low:find("map", 1, true) or low:find("game", 1, true) then
					watchSpawnFolder(ch, "WS." .. ch.Name)
				end
			end
		end
	end

	-- 4. Player Currency / Stat / Attribute Tracker
	if localPlayer and Config.spyStats then
		table.insert(State.liveConns, localPlayer.AttributeChanged:Connect(function(attrName)
			if not (State.liveActive and Config.spyStats) then return end
			local val = serializeVal(localPlayer:GetAttribute(attrName), 1)
			liveLog(string.format("[LP_ATTR] %s = %s", attrName, val), "LPATTR|" .. attrName)
		end))
		for _, ch in ipairs(localPlayer:GetChildren()) do
			if ch:IsA("Folder") or ch:IsA("Configuration") then
				for _, v in ipairs(ch:GetDescendants()) do
					if v:IsA("ValueBase") then
						table.insert(State.liveConns, v.Changed:Connect(function(nv)
							if not (State.liveActive and Config.spyStats) then return end
							local path = ch.Name .. "." .. v.Name
							liveLog(string.format("[STAT] %s = %s", path, serializeVal(nv, 1)), "STAT|" .. path)
						end))
					end
				end
			end
		end
	end

	-- Live status + 15s auto-flush loop
	task.spawn(function()
		local lastFlush = os.clock()
		while State.liveActive and not State.unloaded do
			ScanUI.status.Text = string.format("LIVE ON | Events: %d (Dupes cut: %d) | NcSpy=%s | RightShift->COPY",
				#State.liveLogs, State.liveDupesTotal, tostring(State.ncHookActive))
			if writefile and (os.clock() - lastFlush) >= 15 then
				lastFlush = os.clock()
				pcall(writefile, "rtd_diag.txt", buildFullDiagnosticText())
			end
			task.wait(0.6)
		end
	end)
end

local function triggerLiveButtonWithGuard()
	local now = os.clock()
	if (State.liveActive or #State.liveLogs > 0) and now >= State.liveConfirmUntil then
		State.liveConfirmUntil = now + 3.5
		ScanUI.btnLive.Text = "SURE? WIPE"
		ScanUI.btnLive.BackgroundColor3 = Color3.fromRGB(205, 115, 30)
		ScanUI.status.Text = "Click START LIVE again within 3s to wipe (or click COPY LOG!)"
		task.delay(3.6, function()
			if not State.unloaded and os.clock() >= State.liveConfirmUntil then
				ScanUI.btnLive.Text = "START LIVE"
				ScanUI.btnLive.BackgroundColor3 = Color3.fromRGB(40, 145, 75)
			end
		end)
		return
	end
	State.liveConfirmUntil = 0
	ScanUI.btnLive.Text = "START LIVE"
	ScanUI.btnLive.BackgroundColor3 = Color3.fromRGB(40, 145, 75)
	if #State.liveLogs > 0 and writefile then
		pcall(writefile, "rtd_diag_backup.txt", buildFullDiagnosticText())
	end
	startLiveScanner()
end

local function copyAndSaveFullLog()
	stopLiveScanner()
	setScannerCompact(false)
	local full = refreshScanBox()
	local copied = false
	local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if clip then copied = pcall(clip, full) end
	local saved = false
	if writefile then saved = pcall(writefile, "rtd_diag.txt", full) end
	ScanUI.status.Text = string.format("Saved! Unique: %d | Clip: %s | File: %s",
		#State.liveLogs, copied and "OK" or "select text", saved and "OK" or "no")
	notifyUser("Reverse TD Scanner", T("scan_copied"), "check", 3)
end

addConn(ScanUI.btnLive.MouseButton1Click:Connect(triggerLiveButtonWithGuard))
addConn(ScanUI.btnScan.MouseButton1Click:Connect(function()
	stopLiveScanner()
	setScannerCompact(false)
	ScanUI.status.Text = "Scanning ReplicatedStorage, Remotes, Modules & Workspace..."
	runTdSnapshotAsync(refreshScanBox)
end))
addConn(ScanUI.btnCopy.MouseButton1Click:Connect(copyAndSaveFullLog))
addConn(ScanUI.btnMin.MouseButton1Click:Connect(function() setScannerCompact(not ScanUI.compact) end))
addConn(ScanUI.btnClose.MouseButton1Click:Connect(function()
	stopLiveScanner()
	scanWin.Visible = false
end))

-- === CONFIG SYSTEM ===
local CfgSys = (function()
	local CFG_DIR = PUBLIC_DIR .. "/configs"
	local AUTO_FILE = PUBLIC_DIR .. "/_autoload.txt"
	local hasFS = (writefile ~= nil and readfile ~= nil and listfiles ~= nil and isfile ~= nil)

	local function ensureDirs()
		if not hasFS then return false end
		for _, dir in ipairs({ PUBLIC_DIR, CFG_DIR }) do
			if isfolder and makefolder then
				local ok, ex = pcall(isfolder, dir)
				if ok and not ex then pcall(makefolder, dir) end
			elseif makefolder then
				pcall(makefolder, dir)
			end
		end
		return true
	end

	local function cleanName(raw)
		if type(raw) ~= "string" then return "" end
		local s = raw:gsub('[<>:"/\\|%?%*%.%c]', ""):gsub("^%s+", ""):gsub("%s+$", "")
		if #s > 48 then s = string.sub(s, 1, 48) end
		return s
	end

	local function getAuto()
		if not hasFS then return nil end
		local okE, ex = pcall(isfile, AUTO_FILE)
		if not (okE and ex) then return nil end
		local okR, d = pcall(readfile, AUTO_FILE)
		return (okR and type(d) == "string" and d ~= "") and cleanName(d) or nil
	end

	local function list()
		local out = {}
		if not ensureDirs() then return out end
		local okL, files = pcall(listfiles, CFG_DIR)
		if not okL or type(files) ~= "table" then return out end
		for _, p in ipairs(files) do
			local fn = tostring(p):match("([^/\\]+)$")
			if fn and fn:sub(-5) == ".json" then out[#out + 1] = fn:sub(1, -6) end
		end
		table.sort(out)
		return out
	end

	local function serialize()
		local payload = { __lang = CurrentLang, hud = captureHudLayout(), data = {} }
		for k, v in pairs(Config) do
			if typeof(v) == "EnumItem" then
				payload.data[k] = { __key = v.Name }
			elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
				payload.data[k] = v
			end
		end
		return HttpService:JSONEncode(payload)
	end

	local function applyAll()
		if WindUI and type(WindUI.SetTheme) == "function" then
			pcall(function() WindUI:SetTheme(Config.uiTheme) end)
		end
		if activeWindow and type(activeWindow.SetToggleKey) == "function" then
			pcall(function() activeWindow:SetToggleKey(Config.menuKey or Enum.KeyCode.RightShift) end)
		end
	end

	local function save(rawName)
		if not ensureDirs() then return false, T("cfg_nofs") end
		local name = cleanName(rawName)
		if name == "" then name = "default" end
		local ok = pcall(writefile, CFG_DIR .. "/" .. name .. ".json", serialize())
		if ok then
			State.activeConfigName = name
			return true, T("cfg_saved") .. name, name
		end
		return false, "Save failed"
	end

	local function load(rawName, isAuto, rebuildFn, skipApply)
		if not hasFS then return false, T("cfg_nofs") end
		local name = cleanName(rawName)
		if name == "" then return false, T("cfg_empty") end
		local path = CFG_DIR .. "/" .. name .. ".json"
		local okE, ex = pcall(isfile, path)
		if not (okE and ex) then return false, T("cfg_empty") end
		local okR, raw = pcall(readfile, path)
		if not (okR and type(raw) == "string") then return false, "Read failed" end
		local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
		if not okD or type(dec) ~= "table" then return false, "Invalid JSON" end

		local prevLang = CurrentLang
		State.activeConfigName = name
		local data = type(dec.data) == "table" and dec.data or dec
		for k, v in pairs(data) do
			if Config[k] ~= nil then
				if type(v) == "table" and v.__key then
					local okK, kc = pcall(function() return Enum.KeyCode[v.__key] end)
					if okK and kc then Config[k] = kc end
				elseif type(v) == type(Config[k]) then
					Config[k] = v
				end
			end
		end
		if type(dec.__lang) == "string" and LangData[dec.__lang] then
			CurrentLang = dec.__lang
			if ensureDirs() then pcall(writefile, LANG_FILE, CurrentLang) end
		end
		if type(dec.hud) == "table" and not (isAuto and State.hasSavedLayoutFile) then
			applyHudLayout(dec.hud)
		end
		if not skipApply then
			applyAll()
			if CurrentLang ~= prevLang and rebuildFn then
				task.defer(rebuildFn)
			else
				syncWindUIFromConfig()
			end
		end
		return true, T("cfg_loaded") .. name
	end

	local function delete(rawName)
		if not hasFS then return false, T("cfg_nofs") end
		local name = cleanName(rawName)
		if name == "" then return false, T("cfg_empty") end
		if delfile then pcall(delfile, CFG_DIR .. "/" .. name .. ".json") end
		if getAuto() == name then
			if delfile then pcall(delfile, AUTO_FILE) else pcall(writefile, AUTO_FILE, "") end
		end
		return true, T("cfg_deleted") .. name
	end

	local function toggleAuto(rawName)
		if not ensureDirs() then return false, T("cfg_nofs") end
		local name = cleanName(rawName)
		if name == "" then return false, T("cfg_empty") end
		if getAuto() == name then
			if delfile then pcall(delfile, AUTO_FILE) else pcall(writefile, AUTO_FILE, "") end
			return true, T("cfg_auto_off")
		else
			pcall(writefile, AUTO_FILE, name)
			return true, T("cfg_auto_on") .. name
		end
	end

	return {
		list = list,
		serialize = serialize,
		save = save,
		load = load,
		delete = delete,
		toggleAuto = toggleAuto,
		getAuto = getAuto,
		applyAll = applyAll,
		saveLang = function(c) if ensureDirs() then pcall(writefile, LANG_FILE, c) end end,
	}
end)()

-- === BUILD WINDUI ===
local rebuildWindUI = nil
local LangChoices = {
	{ label = "English", code = "en" },
	{ label = "Русский", code = "ru" },
	{ label = "Українська", code = "uk" },
}

local FnUI = {}
function FnUI.parseKeybindArg(val)
	if typeof(val) == "EnumItem" then return val end
	if type(val) == "string" and val ~= "" and val ~= "None" then
		local ok, kc = pcall(function() return Enum.KeyCode[val] end)
		if ok and kc then return kc end
	end
	return nil
end

function FnUI.regSync(fn)
	table.insert(uiSyncers, fn)
end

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
	FnUI.regSync(function()
		if el and type(el.Set) == "function" then el:Set(Config[cfgKey] == true) end
	end)
	return el
end

rebuildWindUI = function(silent)
	if State.unloaded then return end
	local keepClosed = (silent == true) and (activeWindow ~= nil) and (not isWindWindowOpen())
	table.clear(uiSyncers)
	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
		local fresh = loadFreshWindUI()
		if not fresh then return end
	elseif not WindUI then
		local fresh = loadFreshWindUI()
		if not fresh then return end
	end

	local Window = WindUI:CreateWindow({
		Title = "Reverse Tower Defense",
		Icon = "swords",
		Author = "9icon",
		Folder = PUBLIC_DIR,
		Size = UDim2.fromOffset(590, 420),
		Transparent = true,
		Theme = Config.uiTheme or "Dark",
		Resizable = true,
		SideBarWidth = 175,
		ToggleKey = Config.menuKey or Enum.KeyCode.RightShift,
		OpenButton = {
			Title = "Reverse TD",
			Icon = "swords",
			CornerRadius = UDim.new(0, 12),
			StrokeThickness = 1.5,
			Draggable = true,
			OnlyMobile = false,
			Enabled = true,
		},
	})
	activeWindow = Window
	windOpenHint = true
	State.syncGuardUntil = os.clock() + 0.45
	pcall(function()
		if type(Window.SetToggleKey) == "function" then Window:SetToggleKey(Config.menuKey or Enum.KeyCode.RightShift) end
		if type(Window.OnOpen) == "function" then Window:OnOpen(function() windOpenHint = true end) end
		if type(Window.OnClose) == "function" then Window:OnClose(function() windOpenHint = false end) end
		if type(Window.OnDestroy) == "function" then Window:OnDestroy(function() windOpenHint = false end) end
		Window:Tag({ Title = "v1.0 Base", Color = Color3.fromHex("#30ff6a") })
	end)

	-- 1. SCANNER & REMOTE SPY
	local tabScan = Window:Tab({ Title = T("tab_scanner"), Icon = "terminal" })
	do
		local secCtrl = tabScan:Section({ Title = T("sec_scan_ctrl"), Opened = true })
		secCtrl:Button({
			Title = T("opt_open_scanner"),
			Icon = "layout",
			Callback = function()
				scanWin.Visible = not scanWin.Visible
				if scanWin.Visible then setScannerCompact(false) end
			end,
		})
		secCtrl:Button({
			Title = T("opt_scan_now"),
			Icon = "search",
			Callback = function()
				stopLiveScanner()
				scanWin.Visible = true
				setScannerCompact(false)
				ScanUI.status.Text = "Scanning..."
				runTdSnapshotAsync(refreshScanBox)
			end,
		})
		secCtrl:Button({
			Title = T("opt_start_live"),
			Icon = "radio",
			Callback = triggerLiveButtonWithGuard,
		})
		secCtrl:Button({
			Title = T("opt_copy_log"),
			Icon = "copy",
			Callback = copyAndSaveFullLog,
		})
		secCtrl:Button({
			Title = T("opt_clear_log"),
			Icon = "trash-2",
			Callback = function()
				stopLiveScanner()
				clearLiveLogs()
				State.snapshotText = ""
				refreshScanBox()
				notifyUser("Reverse TD", T("scan_cleared"), "check", 2)
			end,
		})

		local secFilt = tabScan:Section({ Title = T("sec_spy_filters"), Opened = true })
		FnUI.bindToggle(secFilt, T("opt_spy_out"), "spyOutgoing")
		FnUI.bindToggle(secFilt, T("opt_spy_in"), "spyIncoming")
		FnUI.bindToggle(secFilt, T("opt_spy_ui"), "spyUiClicks")
		FnUI.bindToggle(secFilt, T("opt_spy_spawn"), "spySpawns")
		FnUI.bindToggle(secFilt, T("opt_spy_stats"), "spyStats")
		FnUI.bindToggle(secFilt, T("opt_dump_modules"), "dumpModules")
		FnUI.bindToggle(secFilt, T("opt_ignore_spam"), "ignoreSpamRemotes")
	end

	-- 2. SETTINGS
	local tabSet = Window:Tab({ Title = T("tab_settings"), Icon = "settings" })
	do
		local secApp = tabSet:Section({ Title = T("sec_appearance"), Opened = true })
		local langLabels = {}
		local curLangLbl = "English"
		for _, e in ipairs(LangChoices) do
			langLabels[#langLabels + 1] = e.label
			if e.code == CurrentLang then curLangLbl = e.label end
		end
		secApp:Dropdown({
			Title = T("opt_language"),
			Values = langLabels,
			Value = curLangLbl,
			Callback = function(val)
				for _, e in ipairs(LangChoices) do
					if e.label == val and e.code ~= CurrentLang then
						CurrentLang = e.code
						CfgSys.saveLang(e.code)
						task.defer(function() rebuildWindUI(true) end)
						break
					end
				end
			end,
		})

		local themes = { "Dark", "Light", "Rose", "Plant", "Red", "Indigo", "Sky", "Violet", "Amber", "Emerald", "Midnight" }
		secApp:Dropdown({
			Title = T("opt_theme"),
			Values = themes,
			Value = Config.uiTheme or "Dark",
			Callback = function(val)
				if type(val) == "string" and val ~= "" then
					Config.uiTheme = val
					if WindUI and type(WindUI.SetTheme) == "function" then pcall(function() WindUI:SetTheme(val) end) end
				end
			end,
		})

		secApp:Keybind({
			Title = T("opt_menukey"),
			Value = Config.menuKey and Config.menuKey.Name or "RightShift",
			Callback = function(v)
				local kc = FnUI.parseKeybindArg(v)
				if kc then
					Config.menuKey = kc
					if activeWindow and type(activeWindow.SetToggleKey) == "function" then
						pcall(function() activeWindow:SetToggleKey(kc) end)
					end
				end
			end,
		})

		local secCfg = tabSet:Section({ Title = T("sec_configs"), Opened = true })
		local function stripStar(s) return type(s) == "string" and s:gsub("%s*★$", "") or "" end
		local typedName = State.activeConfigName or "default"
		local saved = CfgSys.list()
		local auto = CfgSys.getAuto()
		local disp = {}
		local selCfg = State.activeConfigName or saved[1] or "default"
		local initVal = T("lbl_none")
		for _, n in ipairs(saved) do
			local lbl = (auto == n) and (n .. " ★") or n
			disp[#disp + 1] = lbl
			if n == selCfg then initVal = lbl end
		end
		if #disp == 0 then disp = { T("lbl_none") } elseif initVal == T("lbl_none") then initVal = disp[1] selCfg = stripStar(initVal) end

		secCfg:Input({
			Title = T("cfg_placeholder"),
			Value = typedName,
			Placeholder = T("cfg_placeholder"),
			Callback = function(txt) typedName = tostring(txt or "") end,
		})
		local dd = secCfg:Dropdown({
			Title = T("cfg_select"),
			Values = disp,
			Value = initVal,
			Callback = function(v)
				if type(v) == "string" and v ~= T("lbl_none") then
					selCfg = stripStar(v)
					typedName = selCfg
				end
			end,
		})
		local function refreshDd()
			local l = CfgSys.list()
			local a = CfgSys.getAuto()
			local d = {}
			for _, n in ipairs(l) do d[#d + 1] = (a == n) and (n .. " ★") or n end
			if #d == 0 then d = { T("lbl_none") } end
			if dd and type(dd.Refresh) == "function" then pcall(function() dd:Refresh(d) end) end
		end

		secCfg:Button({
			Title = T("cfg_save"),
			Icon = "save",
			Callback = function()
				local ok, msg, sn = CfgSys.save(stripStar(typedName))
				if ok and sn then selCfg = sn end
				refreshDd()
				notifyUser(T("cfg_title"), msg, ok and "check" or "alert-triangle", 3)
			end,
		})
		secCfg:Button({
			Title = T("cfg_load"),
			Icon = "folder-open",
			Callback = function()
				local target = stripStar(selCfg)
				if target == "" or target == T("lbl_none") then target = stripStar(typedName) end
				local ok, msg = CfgSys.load(target, false, function() rebuildWindUI(true) end)
				notifyUser(T("cfg_title"), msg, ok and "check" or "alert-triangle", 3)
			end,
		})
		secCfg:Button({
			Title = T("cfg_autoload"),
			Icon = "star",
			Callback = function()
				local target = stripStar(selCfg)
				if target == "" or target == T("lbl_none") then target = stripStar(typedName) end
				local ok, msg = CfgSys.toggleAuto(target)
				refreshDd()
				notifyUser(T("cfg_title"), msg, "star", 3)
			end,
		})
		secCfg:Button({
			Title = T("cfg_copy"),
			Icon = "copy",
			Callback = function()
				local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
				if clip then
					pcall(clip, CfgSys.serialize())
					notifyUser(T("cfg_title"), T("cfg_copied"), "copy", 3)
				end
			end,
		})
		secCfg:Button({
			Title = T("cfg_del"),
			Icon = "trash-2",
			Callback = function()
				local target = stripStar(selCfg)
				if target == "" or target == T("lbl_none") then target = stripStar(typedName) end
				local ok, msg = CfgSys.delete(target)
				refreshDd()
				notifyUser(T("cfg_title"), msg, "trash-2", 3)
			end,
		})

		local secTools = tabSet:Section({ Title = T("sec_tools"), Opened = true })
		secTools:Button({
			Title = T("opt_devconsole"),
			Icon = "code",
			Callback = function()
				pcall(function() StarterGui:SetCore("DevConsoleVisible", true) end)
			end,
		})
		secTools:Button({
			Title = T("opt_resetui"),
			Icon = "rotate-ccw",
			Callback = function()
				scanWin.Position = defaultScanPos
				saveHudLayout()
				notifyUser("Reverse TD", T("opt_resetui"), "check", 2.5)
			end,
		})
		secTools:Button({
			Title = T("opt_unload"),
			Icon = "power",
			Callback = function()
				if ENV.__CsRtdCleanup then pcall(ENV.__CsRtdCleanup) end
			end,
		})
	end

	-- 3. CREDITS
	local tabCred = Window:Tab({ Title = T("tab_credits"), Icon = "heart" })
	do
		tabCred:Paragraph({
			Title = T("cred_by") .. ": 9icon",
			Desc = table.concat({ T("cred_l1"), T("cred_l2") }, "\n"),
		})
		tabCred:Button({
			Title = T("cred_copy_tg"),
			Desc = CONTACT_URL,
			Icon = "send",
			Callback = function()
				local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
				if clip then pcall(clip, CONTACT_URL) end
				notifyUser(CONTACT_PLATFORM, T("cred_copied") .. CONTACT_URL, "check", 3)
			end,
		})
	end

	pcall(function() tabScan:Select() end)
	if keepClosed then
		task.defer(function() setMenuOpen(false) end)
	end
	if not silent then
		local kl = Config.menuKey and Config.menuKey.Name or "RightShift"
		notifyUser("Reverse Tower Defense", T("wind_loaded") .. kl, "swords", 4)
	end
end

-- === CLEAN UNLOAD ===
ENV.__CsRtdCleanup = function()
	State.unloaded = true
	ENV.__CsRtdNcHandler = nil
	stopLiveScanner()

	for name in pairs(State.renderSteps) do
		pcall(function() RunService:UnbindFromRenderStep(name) end)
	end
	table.clear(State.renderSteps)
	restoreCursor()

	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
	end
	if cursorGui and cursorGui.Parent then cursorGui:Destroy() end
	if screenGui and screenGui.Parent then screenGui:Destroy() end

	for _, c in ipairs(State.connections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(State.connections)
	table.clear(State.pendingNcQueue)
	table.clear(State.spamWindowStart)
	table.clear(State.spamWindowCount)
	table.clear(State.mutedSpamRemotes)
end

-- === STARTUP ===
do
	local autoName = CfgSys.getAuto()
	if autoName and autoName ~= "" then
		CfgSys.load(autoName, true, nil, true)
		print("[Reverse TD Base] Auto-loaded config:", autoName)
	end
	rebuildWindUI(false)
	if autoName and autoName ~= "" then
		task.defer(function()
			if not State.unloaded then CfgSys.applyAll() end
		end)
	end
end

print("[Reverse TD Base v1.0 | WindUI] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
