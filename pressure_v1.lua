if _G.__CsPressureCleanup then
	pcall(_G.__CsPressureCleanup)
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")

local _getfenv = getfenv
local GetAttribute = game.GetAttribute
local FindFirstChild = game.FindFirstChild

local GUI_NAME = "CsPressurePublicHud"
local PUBLIC_DIR = "CsPressurePublic"
local LANG_FILE = PUBLIC_DIR .. "/_lang.txt"
local CONTACT_PLATFORM = "Telegram"
local CONTACT_URL = "https://t.me/mi_sonik"

local localPlayer = Players.LocalPlayer
local Events = ReplicatedStorage:FindFirstChild("Events")

-- === RESOLVE MAINCLIENT (LOBBY & IN-RUN) ===
local MainClient = nil
local function resolveMainClient()
	if MainClient then return MainClient end
	pcall(function()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local mainGui = pg and pg:FindFirstChild("Main")
		local cl = mainGui and mainGui:FindFirstChild("Client")
		local mod = cl and cl:FindFirstChild("MainClient")
		if mod and mod:IsA("ModuleScript") then
			MainClient = require(mod)
		end
	end)
	if not MainClient and getrenv then
		pcall(function()
			local r = getrenv()
			MainClient = (r and r.MainClient) or _G.MainClient
		end)
	end
	return MainClient
end
resolveMainClient()

local function isInRun()
	return Workspace:FindFirstChild("GameplayFolder") ~= nil or game.PlaceId == 12552538292
end

-- === ЛОКАЛИЗАЦИЯ (RU / EN / UA — АВТООПРЕДЕЛЕНИЕ ПО ROBLOX) ===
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
		tab_visuals = "Визуал (ESP)",
		tab_safety = "Защита и Бог",
		tab_auto = "Авто и 4★ Раш",
		tab_move = "Движение и Мир",
		tab_guide = "Гайд",
		tab_settings = "Настройки",
		tab_credits = "Авторы",

		sec_esp_main = "Основные настройки ESP",
		sec_esp_cats = "Категории подсветки",
		sec_survival = "Неуязвимость и Иммунитет",
		sec_evasion = "Уклонение от монстров",
		sec_doors_loot = "Двери, Коды и Лут",
		sec_qte = "Авто-решение мини-игр (QTE)",
		sec_speedrun = "4★ / 350%+ Автопрохождение комнат",
		sec_movement = "Скорость и Ноуклип",
		sec_world_hud = "Освещение и Радар HUD",
		sec_appearance = "Внешний вид и язык",
		sec_configs = "Сетапы (Конфиги)",
		sec_tools = "Диагностика и выход",

		opt_esp_master = "Включить ESP",
		opt_esp_dist = "Показать дистанцию",
		opt_esp_maxdist = "Макс. дальность (1000 = ∞)",
		opt_esp_monsters = "Монстры и угрозы",
		opt_esp_keys = "Ключ-карты, Коды и Breacher",
		opt_esp_traps = "Фейк-двери и Ловушки",
		opt_esp_lockers = "Безопасные шкафы и Кровати",
		opt_esp_doors = "Прогресс-двери (Номера комнат)",
		opt_esp_research = "Валюта (Research $)",
		opt_esp_items = "Предметы и Батарейки",
		opt_esp_chams = "Контур (Highlight) на монстров/ключи",

		opt_godmode = "Режим Бога (God Mode)",
		opt_autoresist = "Авто-отпор (Призрак / Dozer / Паразиты)",
		opt_immunity = "Иммунитет к статуям, сквидлам и др.",
		opt_noeyefest = "Анти-Eyefestation (без притягивания)",
		opt_nosearch = "Анти-Searchlights (невид. для прожекторов)",
		opt_infoxygen = "Бесконечный кислород",

		opt_mon_alert = "Уведомления о спавне монстров",
		opt_autohide = "Авто-прятаться в шкаф",
		opt_avoid_sky = "Улетать в сейв-зону (при раше)",
		opt_trigger_dist = "Дистанция реакции (студы)",
		opt_safe_height = "Высота сейв-зоны",
		opt_unstuck_btn = "Вернуться в комнату (Unstuck)",

		opt_inst_prompts = "Мгновенное нажатие (Hold = 0)",
		opt_auto_doors = "Авто-открытие дверей и замков",
		opt_auto_loot = "Авто-сбор Research, ключей и батареек",
		opt_loot_range = "Радиус авто-сбора",
		opt_auto_qte = "Авто-решение всех QTE и генераторов",

		opt_auto_rush = "Автопрохождение комнат (4★ / 350%+)",
		opt_rush_delay = "Задержка между комнатами (сек)",
		opt_rush_collect = "Подбирать ключи и деньги по пути",
		opt_rush_safe = "Ждать в сейв-зоне при раше монстра",

		opt_walkspeed = "Ускорение ходьбы",
		opt_walk_val = "Скорость ходьбы",
		opt_swimspeed = "Ускорение плавания",
		opt_swim_val = "Скорость плавания",
		opt_noclip = "Ноуклип (сквозь стены)",

		opt_fullbright = "Полная яркость + Без тумана",
		opt_radar_hud = "HUD Радар (Комната / Монстр / Шкаф)",

		opt_language = "Язык интерфейса",
		opt_theme = "Тема оформления",
		opt_menukey = "Клавиша меню",
		opt_scanner = "Встроенный сканер логов",
		opt_resetui = "Сбросить позиции окон",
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
		wind_loaded = "Hadal Pressure v1.0 загружен! Меню: ",
		hud_room = "КОМНАТА",
		hud_monster = "УГРОЗА",
		hud_locker = "ШКАФ",
		hud_safe = "Чисто",
		hud_lobby = "ЛОББИ",
		alert_mon = "ВНИМАНИЕ: МОНСТР!",
		unstuck_ok = "Возврат на пол комнаты выполнен.",

		cred_by = "Разработали",
		cred_l1 = "Скрипт создан с нуля командой из двух человек — 9icon и dirol014.",
		cred_l2 = "Сделано с душой для комфортного прохождения и 4★ фарма в Pressure.",
		cred_l3 = "Будем рады вашим отзывам и баг-репортам!",
		cred_l4 = "❤️ Спасибо 9icon за идею, тесты и доверие!",
		cred_l5 = "❤️ Спасибо dirol014 за время и старания!",
		cred_copy_tg = "Скопировать Telegram (@mi_sonik)",
		cred_copied = "Скопировано: ",
	},

	en = {
		tab_visuals = "Visuals (ESP)",
		tab_safety = "Safety & God",
		tab_auto = "Auto & 4★ Rush",
		tab_move = "Movement & World",
		tab_guide = "Guide",
		tab_settings = "Settings",
		tab_credits = "Credits",

		sec_esp_main = "ESP Master Controls",
		sec_esp_cats = "ESP Categories",
		sec_survival = "Survival & Immunities",
		sec_evasion = "Monster Evasion & Alerts",
		sec_doors_loot = "Doors, Codes & Loot",
		sec_qte = "Auto-Solve Minigames (QTE)",
		sec_speedrun = "4★ / 350%+ Auto Room Runner",
		sec_movement = "Speed & NoClip",
		sec_world_hud = "Lighting & Radar HUD",
		sec_appearance = "Appearance & Language",
		sec_configs = "Configs (Setups)",
		sec_tools = "Diagnostics & Exit",

		opt_esp_master = "Enable ESP",
		opt_esp_dist = "Show Distance",
		opt_esp_maxdist = "Max Distance (1000 = ∞)",
		opt_esp_monsters = "Monsters & Entities",
		opt_esp_keys = "Keycards, Passwords & Breachers",
		opt_esp_traps = "Fake Doors & Traps",
		opt_esp_lockers = "Safe Lockers & Beds",
		opt_esp_doors = "Progression Doors (Room Numbers)",
		opt_esp_research = "Currency (Research $)",
		opt_esp_items = "Items & Batteries",
		opt_esp_chams = "Glow Highlight (Monsters & Keys)",

		opt_godmode = "God Mode",
		opt_autoresist = "Auto Resist (Ghost / Dozer / Parasites)",
		opt_immunity = "Freeze Statues, Squiddles & Dwellers",
		opt_noeyefest = "No Eyefestation (Block Gaze Pull)",
		opt_nosearch = "No Searchlights (Stealth)",
		opt_infoxygen = "Infinite Oxygen",

		opt_mon_alert = "Monster Spawn Alerts",
		opt_autohide = "Auto Hide in Locker",
		opt_avoid_sky = "Sky Safe Zone on Rush",
		opt_trigger_dist = "Trigger Distance (studs)",
		opt_safe_height = "Safe Zone Height",
		opt_unstuck_btn = "Return to Room Floor (Unstuck)",

		opt_inst_prompts = "Instant Prompts (Hold = 0)",
		opt_auto_doors = "Auto Open Doors & Locks",
		opt_auto_loot = "Auto Collect Research, Keys & Batteries",
		opt_loot_range = "Auto Collect Range",
		opt_auto_qte = "Auto-Solve All QTEs & Generators",

		opt_auto_rush = "Auto Advance Rooms (4★ / 350%+)",
		opt_rush_delay = "Delay Between Rooms (sec)",
		opt_rush_collect = "Grab Keys & Research on the Way",
		opt_rush_safe = "Wait in Safe Zone During Monster Rush",

		opt_walkspeed = "WalkSpeed Boost",
		opt_walk_val = "WalkSpeed",
		opt_swimspeed = "Swim Speed Boost",
		opt_swim_val = "Swim Speed",
		opt_noclip = "NoClip (Through Walls)",

		opt_fullbright = "Fullbright + No Fog",
		opt_radar_hud = "HUD Radar (Room / Threat / Locker)",

		opt_language = "Interface Language",
		opt_theme = "UI Theme",
		opt_menukey = "Menu Hotkey",
		opt_scanner = "Built-in Log Scanner",
		opt_resetui = "Reset HUD Positions",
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
		wind_loaded = "Hadal Pressure v1.0 loaded! Menu: ",
		hud_room = "ROOM",
		hud_monster = "THREAT",
		hud_locker = "LOCKER",
		hud_safe = "Clear",
		hud_lobby = "LOBBY",
		alert_mon = "MONSTER ALERT!",
		unstuck_ok = "Returned safely to room floor.",

		cred_by = "Developed by",
		cred_l1 = "Built from scratch by a team of two — 9icon & dirol014.",
		cred_l2 = "Crafted for smooth runs and 4★ modifier farming in Pressure.",
		cred_l3 = "Feedback and bug reports are always welcome!",
		cred_l4 = "❤️ Special thanks to 9icon for the vision, testing, and trust!",
		cred_l5 = "❤️ Special thanks to dirol014 for time and effort!",
		cred_copy_tg = "Copy Telegram (@mi_sonik)",
		cred_copied = "Copied: ",
	},

	uk = {
		tab_visuals = "Візуал (ESP)",
		tab_safety = "Захист і Бог",
		tab_auto = "Авто і 4★ Раш",
		tab_move = "Рух і Світ",
		tab_guide = "Гайд",
		tab_settings = "Налаштування",
		tab_credits = "Автори",

		sec_esp_main = "Основні налаштування ESP",
		sec_esp_cats = "Категорії підсвітки",
		sec_survival = "Невразливість та Імунітет",
		sec_evasion = "Ухилення від монстрів",
		sec_doors_loot = "Двері, Коди та Лут",
		sec_qte = "Авто-рішення міні-ігор (QTE)",
		sec_speedrun = "4★ / 350%+ Автопроходження кімнат",
		sec_movement = "Швидкість і Ноукліп",
		sec_world_hud = "Освітлення та Радар HUD",
		sec_appearance = "Вигляд і мова",
		sec_configs = "Сетапи (Конфіги)",
		sec_tools = "Діагностика та вихід",

		opt_esp_master = "Увімкнути ESP",
		opt_esp_dist = "Показати дистанцію",
		opt_esp_maxdist = "Макс. дальність (1000 = ∞)",
		opt_esp_monsters = "Монстри та загрози",
		opt_esp_keys = "Ключ-карти, Коди та Breacher",
		opt_esp_traps = "Фейк-двері та Пастки",
		opt_esp_lockers = "Безпечні шафи та Ліжка",
		opt_esp_doors = "Прогрес-двері (Номери кімнат)",
		opt_esp_research = "Валюта (Research $)",
		opt_esp_items = "Предмети та Батарейки",
		opt_esp_chams = "Контур (Highlight) на монстрів/ключі",

		opt_godmode = "Режим Бога (God Mode)",
		opt_autoresist = "Авто-відсіч (Привид / Dozer / Паразити)",
		opt_immunity = "Імунітет до статуй, сквідлів та ін.",
		opt_noeyefest = "Анти-Eyefestation (без притягування)",
		opt_nosearch = "Анти-Searchlights (невид. для прожекторів)",
		opt_infoxygen = "Нескінченний кисень",

		opt_mon_alert = "Сповіщення про спавн монстрів",
		opt_autohide = "Авто-ховатися в шафу",
		opt_avoid_sky = "Летіти в сейв-зону (при раші)",
		opt_trigger_dist = "Дистанція реакції (студи)",
		opt_safe_height = "Висота сейв-зони",
		opt_unstuck_btn = "Повернутися в кімнату (Unstuck)",

		opt_inst_prompts = "Миттєве натискання (Hold = 0)",
		opt_auto_doors = "Авто-відкриття дверей і замків",
		opt_auto_loot = "Авто-збір Research, ключів і батарейок",
		opt_loot_range = "Радіус авто-збору",
		opt_auto_qte = "Авто-рішення всіх QTE і генераторів",

		opt_auto_rush = "Автопроходження кімнат (4★ / 350%+)",
		opt_rush_delay = "Затримка між кімнатами (сек)",
		opt_rush_collect = "Підбирати ключі та гроші по дорозі",
		opt_rush_safe = "Чекати в сейв-зоні під час рашу монстра",

		opt_walkspeed = "Прискорення ходьби",
		opt_walk_val = "Швидкість ходьби",
		opt_swimspeed = "Прискорення плавання",
		opt_swim_val = "Швидкість плавання",
		opt_noclip = "Ноукліп (крізь стіни)",

		opt_fullbright = "Повна яскравість + Без туману",
		opt_radar_hud = "HUD Радар (Кімната / Монстр / Шафа)",

		opt_language = "Мова інтерфейсу",
		opt_theme = "Тема оформлення",
		opt_menukey = "Клавіша меню",
		opt_scanner = "Вбудований сканер логів",
		opt_resetui = "Скинути позиції вікон",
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
		wind_loaded = "Hadal Pressure v1.0 завантажено! Меню: ",
		hud_room = "КІМНАТА",
		hud_monster = "ЗАГРОЗА",
		hud_locker = "ШАФА",
		hud_safe = "Чисто",
		hud_lobby = "ЛОБІ",
		alert_mon = "УВАГА: МОНСТР!",
		unstuck_ok = "Повернення на підлогу кімнати виконано.",

		cred_by = "Розробили",
		cred_l1 = "Скрипт створено з нуля командою з двох людей — 9icon та dirol014.",
		cred_l2 = "Зроблено з душею для комфортного проходження та 4★ фарму в Pressure.",
		cred_l3 = "Будемо раді вашим відгукам та баг-репортам!",
		cred_l4 = "❤️ Дякуємо 9icon за ідею, тести та довіру!",
		cred_l5 = "❤️ Дякуємо dirol014 за час і старання!",
		cred_copy_tg = "Скопіювати Telegram (@mi_sonik)",
		cred_copied = "Скопійовано: ",
	},
}

local GuideTopics = {
	{
		id = "pressure_overview",
		title = { ru = "Как пользоваться хабом в Лобби и в Забеге", en = "Lobby vs In-Run Usage", uk = "Як користуватися хабом у Лобі та в Забігу" },
		body = {
			ru = "Скрипт работает и в лобби (PlaceId 12411473842), и внутри забега (PlaceId 12552538292):\n\n• Меню открывается и закрывается на RightShift (можно сменить в Настройках) или кнопкой на экране.\n• Пока меню или сканер открыты, курсор автоматически разблокируется, чтобы удобно кликать в 1-м лице; при закрытии управление камерой сразу возвращается.\n• Вкладка «Визуал (ESP)» использует лёгкие точки и подписи без лимита в 31 Highlight, поэтому не лагает даже при сотнях ящиков и шкафов.",
			en = "Works in both the Lobby (12411473842) and inside a Run (12552538292):\n\n• Toggle the menu anytime with RightShift (rebindable in Settings) or the on-screen button.\n• Cursor automatically unlocks while the menu or scanner is open and restores first-person camera lock when closed.\n• Visuals (ESP) uses lightweight dots + labels so it never hits Roblox's 31-Highlight limit or drops FPS.",
			uk = "Скрипт працює і в лобі (12411473842), і всередині забігу (12552538292):\n\n• Меню відкривається й закривається на RightShift (можна змінити в Налаштуваннях) або кнопкою на екрані.\n• Поки меню або сканер відкриті, курсор автоматично розблоковується, а при закритті керування камерою одразу повертається.",
		},
	},
	{
		id = "pressure_4star",
		title = { ru = "4★ (350%+) Автопрохождение и фарм", en = "4★ (350%+) Auto Room Runner", uk = "4★ (350%+) Автопроходження і фарм" },
		body = {
			ru = "На забегах с модификаторами (4 звезды / 350%+, где нет боссов, а идут ~100–125 чистых комнат):\n\n1. Включи «Режим Бога», «Авто-отпор», «Авто-открытие дверей» и «Авто-решение QTE».\n2. Во вкладке «Авто и 4★ Раш» включи «Автопрохождение комнат» и подбери задержку (по умолчанию 0.75с — оптимально, чтобы сервер не кикнул за слишком быстрое открытие дверей).\n3. Если дверь заперта на ключ-карту или кодовый замок, скрипт сам подберёт ключ/записку в комнате и откроет проход, а при спавне Angler/Pandemonium/Blitz переждёт их в небесной сейв-зоне.",
			en = "For 4-Star (350%+) modifier runs with ~100–125 pure rooms and no bosses:\n\n1. Enable God Mode, Auto Resist, Auto Open Doors, and Auto-Solve QTEs.\n2. In 'Auto & 4★ Rush', enable 'Auto Advance Rooms' and tune the step delay (0.75s default avoids door-rate kicks).\n3. Locked doors are automatically unlocked via local keycards/password papers, and rushing monsters are safely waited out in the Sky Safe Zone.",
			uk = "На забігах із модифікаторами (4 зірки / 350%+, де немає босів, а йдуть ~100–125 чистих кімнат):\n\n1. Увімкни «Режим Бога», «Авто-відсіч», «Авто-відкриття дверей» і «Авто-рішення QTE».\n2. У вкладці «Авто і 4★ Раш» увімкни «Автопроходження кімнат» та підбери затримку (0.75с за замовчуванням).\n3. Замкнені двері відкриваються автоматично через ключ-карти/записки в кімнаті, а раш монстрів перечікується в сейв-зоні.",
		},
	},
}

local function T(key)
	local pack = LangData[CurrentLang] or LangData.en
	return pack[key] or LangData.en[key] or key
end

-- === КОНФИГ И СОСТОЯНИЕ ===
local Config = {
	espEnabled = false,
	espShowDist = true,
	espMaxDist = 450,
	espMonsters = true,
	espKeys = true,
	espTraps = true,
	espLockers = false,
	espDoors = true,
	espResearch = false,
	espItems = false,
	espChams = true,

	godMode = false,
	autoResist = true,
	enemyImmunity = false,
	noEyefestation = false,
	noSearchlights = false,
	infOxygen = false,

	monsterAlert = true,
	autoHideLocker = false,
	avoidSkyZone = false,
	triggerDist = 300,
	safeHeight = 180,

	instantPrompts = false,
	autoDoors = false,
	autoLoot = false,
	autoLootRange = 14,
	autoQTE = false,

	autoRoomRush = false,
	rushDelaySec = 0.75,
	rushCollect = true,
	rushSafeZone = true,

	walkSpeedBoost = false,
	walkSpeedVal = 24,
	swimSpeedBoost = false,
	swimSpeedVal = 48,
	noClip = false,

	fullbright = false,
	radarHud = false,

	uiTheme = "Dark",
	menuKey = Enum.KeyCode.RightShift,
}

local State = {
	unloaded = false,
	isOpen = false,
	connections = {},
	renderSteps = {},
	espEntries = {},
	modifiedPrompts = {},
	knownMonsters = {},
	activeRushers = {},
	lastGroundedCF = nil,
	avoidSavedCF = nil,
	isAvoiding = false,
	isReturning = false,
	avoidSession = 0,
	autoHidLocker = nil,
	safePad = nil,
	safeZeroVel = nil,
	savedCollide = {},
	origLighting = {
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		GlobalShadows = Lighting.GlobalShadows,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
	},
	origAtmos = nil,
	origHooks = {},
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

local function unbindStep(name)
	if State.renderSteps[name] then
		pcall(function() RunService:UnbindFromRenderStep(name) end)
		State.renderSteps[name] = nil
	end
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

local function getRoot()
	local char = localPlayer and localPlayer.Character
	if not char then return nil, nil, nil end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local function getAnyPart(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then return inst end
	if inst:IsA("Model") then
		if inst.PrimaryPart then return inst.PrimaryPart end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function getEntityPos(inst)
	local p = getAnyPart(inst)
	if p then return p.Position end
	if inst and inst:IsA("Model") then
		local ok, cf = pcall(function() return inst:GetPivot() end)
		if ok and typeof(cf) == "CFrame" then return cf.Position end
	end
	return nil
end

-- === SCREEN GUI + RADAR HUD + BUILT-IN SCANNER ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = GUI_NAME
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 55
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local attachedParent = attachGuiSafely(screenGui)

local cursorGui = Instance.new("ScreenGui")
cursorGui.Name = "CsPressureCursorUnlocker"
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

-- Radar HUD
local radarFrame = Instance.new("Frame")
radarFrame.Name = "HadalRadarHud"
radarFrame.Size = UDim2.fromOffset(220, 0)
radarFrame.AutomaticSize = Enum.AutomaticSize.Y
radarFrame.Position = UDim2.new(1, -234, 0, 56)
radarFrame.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
radarFrame.BackgroundTransparency = 0.12
radarFrame.BorderSizePixel = 0
radarFrame.Active = true
radarFrame.Visible = false
radarFrame.ZIndex = 60
radarFrame.Parent = screenGui

Instance.new("UICorner", radarFrame).CornerRadius = UDim.new(0, 8)
local radarStroke = Instance.new("UIStroke", radarFrame)
radarStroke.Color = Color3.fromRGB(52, 56, 68)
radarStroke.Thickness = 1.4

local rPad = Instance.new("UIPadding", radarFrame)
rPad.PaddingTop = UDim.new(0, 7)
rPad.PaddingBottom = UDim.new(0, 8)
rPad.PaddingLeft = UDim.new(0, 10)
rPad.PaddingRight = UDim.new(0, 10)

local rList = Instance.new("UIListLayout", radarFrame)
rList.Padding = UDim.new(0, 3)
rList.SortOrder = Enum.SortOrder.LayoutOrder

local rRoomLbl = Instance.new("TextLabel")
rRoomLbl.Size = UDim2.new(1, 0, 0, 18)
rRoomLbl.BackgroundTransparency = 1
rRoomLbl.Font = Enum.Font.GothamBold
rRoomLbl.TextSize = 12
rRoomLbl.TextXAlignment = Enum.TextXAlignment.Left
rRoomLbl.TextColor3 = Color3.fromRGB(245, 245, 250)
rRoomLbl.LayoutOrder = 1
rRoomLbl.Parent = radarFrame

local rThreatLbl = Instance.new("TextLabel")
rThreatLbl.Size = UDim2.new(1, 0, 0, 18)
rThreatLbl.BackgroundTransparency = 1
rThreatLbl.Font = Enum.Font.GothamBold
rThreatLbl.TextSize = 12
rThreatLbl.TextXAlignment = Enum.TextXAlignment.Left
rThreatLbl.TextColor3 = Color3.fromRGB(150, 155, 165)
rThreatLbl.LayoutOrder = 2
rThreatLbl.Parent = radarFrame

local rLockerLbl = Instance.new("TextLabel")
rLockerLbl.Size = UDim2.new(1, 0, 0, 17)
rLockerLbl.BackgroundTransparency = 1
rLockerLbl.Font = Enum.Font.Gotham
rLockerLbl.TextSize = 11
rLockerLbl.TextXAlignment = Enum.TextXAlignment.Left
rLockerLbl.TextColor3 = Color3.fromRGB(115, 200, 255)
rLockerLbl.LayoutOrder = 3
rLockerLbl.Parent = radarFrame

-- Built-in Scanner Window
local scanWin = Instance.new("Frame")
scanWin.Name = "PressureScanner"
scanWin.Size = UDim2.fromOffset(430, 270)
scanWin.AnchorPoint = Vector2.new(0.5, 0)
scanWin.Position = UDim2.new(0.5, 0, 0, 68)
scanWin.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
scanWin.BorderSizePixel = 0
scanWin.Active = true
scanWin.Visible = false
scanWin.ZIndex = 130
scanWin.Parent = screenGui
Instance.new("UICorner", scanWin).CornerRadius = UDim.new(0, 8)
local swStroke = Instance.new("UIStroke", scanWin)
swStroke.Color = Color3.fromRGB(235, 235, 245)
swStroke.Thickness = 1.2

local swTop = Instance.new("Frame")
swTop.Size = UDim2.new(1, -16, 0, 28)
swTop.Position = UDim2.fromOffset(8, 8)
swTop.BackgroundTransparency = 1
swTop.ZIndex = 131
swTop.Parent = scanWin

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
	b.Parent = swTop
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local swBtnScan = mkScanBtn("SCAN NOW", 0, 0.36, Color3.fromRGB(45, 130, 80))
local swBtnCopy = mkScanBtn("COPY LOG", 0.38, 0.36, Color3.fromRGB(45, 105, 195))
local swBtnClose = mkScanBtn("CLOSE", 0.76, 0.24, Color3.fromRGB(150, 45, 45))

local swScroll = Instance.new("ScrollingFrame")
swScroll.Size = UDim2.new(1, -16, 1, -46)
swScroll.Position = UDim2.fromOffset(8, 40)
swScroll.BackgroundColor3 = Color3.fromRGB(9, 9, 13)
swScroll.BorderSizePixel = 0
swScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
swScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
swScroll.ScrollBarThickness = 4
swScroll.ZIndex = 131
swScroll.Parent = scanWin

local swBox = Instance.new("TextBox")
swBox.Size = UDim2.new(1, -8, 0, 0)
swBox.Position = UDim2.fromOffset(4, 4)
swBox.AutomaticSize = Enum.AutomaticSize.Y
swBox.BackgroundTransparency = 1
swBox.TextColor3 = Color3.fromRGB(220, 220, 225)
swBox.Font = Enum.Font.Code
swBox.TextSize = 11
swBox.TextXAlignment = Enum.TextXAlignment.Left
swBox.TextYAlignment = Enum.TextYAlignment.Top
swBox.TextWrapped = true
swBox.MultiLine = true
swBox.ClearTextOnFocus = false
swBox.TextEditable = false
swBox.Text = "[Hadal Pressure v1.0] Click SCAN NOW to dump live state."
swBox.ZIndex = 132
swBox.Parent = swScroll

local function runPressureScan()
	local mc = resolveMainClient()
	local out = {
		"=== HADAL PRESSURE v1.0 LIVE DIAGNOSTIC ===",
		"PlaceId=" .. tostring(game.PlaceId) .. " | InRun=" .. tostring(isInRun()) .. " | MainClient=" .. tostring(mc ~= nil),
	}
	if mc then
		table.insert(out, string.format("Dead=%s | Ghost=%s | Locker=%s | Minigame=%s | CurrentRoom=%s",
			tostring(mc.PlayerDead), tostring(mc.IsGhost), tostring(mc.LockerState), tostring(mc.InMinigame),
			tostring(mc.Zones and mc.Zones.CurrentRoom)))
	end
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	if pf then
		local doors = pf:FindFirstChild("DoorsOpened")
		local hp = pf:FindFirstChild("Health")
		table.insert(out, string.format("DoorsOpened=%s | Health=%s", tostring(doors and doors.Value), tostring(hp and hp.Value)))
	end
	local gf = Workspace:FindFirstChild("GameplayFolder")
	if gf then
		local rooms = gf:FindFirstChild("Rooms")
		if rooms then
			table.insert(out, "\n[Rooms (" .. #rooms:GetChildren() .. ")]")
			for _, r in ipairs(rooms:GetChildren()) do
				table.insert(out, "  " .. r.Name .. " Locked=" .. tostring(r:GetAttribute("IsLocked")) .. " Sub=" .. tostring(r:GetAttribute("Submerged")))
			end
		end
		local mons = gf:FindFirstChild("Monsters")
		if mons then
			table.insert(out, "\n[Monsters (" .. #mons:GetChildren() .. ")]")
			for _, m in ipairs(mons:GetChildren()) do
				table.insert(out, "  " .. m.Name .. " [" .. m.ClassName .. "]")
			end
		end
	end
	local full = table.concat(out, "\n")
	swBox.Text = full
	return full
end

addConn(swBtnScan.MouseButton1Click:Connect(function()
	runPressureScan()
end))
addConn(swBtnCopy.MouseButton1Click:Connect(function()
	local full = runPressureScan()
	local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if clip then pcall(clip, full) end
	if writefile then pcall(writefile, "pressure_diag.txt", full) end
end))
addConn(swBtnClose.MouseButton1Click:Connect(function()
	scanWin.Visible = false
end))

-- === WINDUI LOADER & BRIDGE ===
local activeWindow = nil
local WindUI = nil
local windOpenHint = nil

do
	local okW, lib = pcall(function()
		return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
	end)
	if not okW or type(lib) ~= "table" then
		warn("[Hadal Pressure] Failed to load WindUI:", tostring(lib))
		return
	end
	WindUI = lib
end

local function notifyUser(title, content, icon, duration)
	if WindUI and type(WindUI.Notify) == "function" then
		pcall(function()
			WindUI:Notify({
				Title = tostring(title or "Hadal Pressure"),
				Content = tostring(content or ""),
				Icon = icon or "info",
				Duration = duration or 3.5,
			})
		end)
	end
end

local function isWindWindowOpen()
	if not activeWindow then return false end
	local ok, res = pcall(function()
		if type(activeWindow.Closed) == "boolean" then return not activeWindow.Closed end
		if type(activeWindow.Opened) == "boolean" then return activeWindow.Opened end
		local ui = activeWindow.UIElements
		local m = ui and (ui.Main or ui.MainFrame or ui.Window)
		if m and typeof(m) == "Instance" and m:IsA("GuiObject") then
			if not m.Visible then return false end
			if m:IsA("CanvasGroup") and m.GroupTransparency > 0.95 then return false end
			return m.AbsoluteSize.X > 15 and m.AbsoluteSize.Y > 15
		end
		return windOpenHint == true
	end)
	return ok and res == true
end

-- === DRAGGABLE HUD + LAYOUT PERSISTENCE ===
local LAYOUT_FILE = PUBLIC_DIR .. "/_layout.json"
local managedHud = { radarFrame = radarFrame, scanner = scanWin }
local defaultHudPos = { radarFrame = radarFrame.Position, scanner = scanWin.Position }

local function ensurePublicDir()
	if not (isfolder and makefolder) then return false end
	local ok, ex = pcall(isfolder, PUBLIC_DIR)
	if ok and not ex then pcall(makefolder, PUBLIC_DIR) end
	return true
end

local function captureHudLayout()
	local out = {}
	for k, obj in pairs(managedHud) do
		if obj and obj.Parent then
			local p = obj.Position
			out[k] = { xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset }
		end
	end
	return out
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
	if type(tbl) ~= "table" then return end
	for k, obj in pairs(managedHud) do
		local d = tbl[k]
		if obj and obj.Parent and type(d) == "table" and type(d.xo) == "number" and type(d.yo) == "number" then
			obj.Position = UDim2.new(d.xs or 0, d.xo, d.ys or 0, d.yo)
		end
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

local function makeDraggable(guiObj)
	local dragging, activeInp, dragStart, startPos, moved = false, nil, nil, nil, false
	addConn(guiObj.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging, activeInp, dragStart, startPos, moved = true, inp, inp.Position, guiObj.Position, false
		end
	end))
	addConn(UIS.InputChanged:Connect(function(inp)
		if not dragging then return end
		if inp == activeInp or (activeInp and activeInp.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = inp.Position - dragStart
			if delta.Magnitude > 5 then moved = true end
			if moved then
				guiObj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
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
makeDraggable(radarFrame)
makeDraggable(scanWin)

-- === CURSOR UNLOCKER (WORKS CLEANLY IN FIRST-PERSON) ===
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

bindStep("CsPressureCursorGuard", Enum.RenderPriority.Last.Value + 120, function()
	if State.unloaded then return end
	local want = isWindWindowOpen() or scanWin.Visible
	State.isOpen = want
	modalUnlocker.Visible = want
	if want then
		if not cursorUnlocked then
			cursorUnlocked = true
			savedMouseBehavior = UIS.MouseBehavior
			savedMouseIcon = UIS.MouseIconEnabled
		end
		UIS.MouseIconEnabled = true
		UIS.MouseBehavior = Enum.MouseBehavior.Default
	elseif cursorUnlocked then
		restoreCursor()
	end
end)

-- === MONSTER DETECTION & SERVER-REPLICATED SAFE ZONE ===
local RUSHER_NAMES = {
	Angler = true, Blitz = true, Pinkie = true, Froger = true, Chainsmoker = true,
	Pandemonium = true, Pipsqueak = true, A60 = true, A200 = true, Harbinger = true,
	Bleach = true, Mirage = true, LightsOut = true, Anglemonium = true,
	Blitzemonium = true, Frogermonium = true, Pinkimonium = true, Pandesmoker = true,
	WitchingHour = true,
}

local IGNORE_WS = {
	Camera = true, Terrain = true, GameplayFolder = true, AddTempStuffHere = true,
	EntrySubmarine = true, VisualWaypoints = true, VoxelParticles = true,
	CsPressureSafePad = true,
}

local function isRushingMonster(inst)
	if not inst or not inst.Parent or IGNORE_WS[inst.Name] then return false end
	if State.activeRushers[inst] then return true end
	if CollectionService:HasTag(inst, "ClientNodeMonster") then return true end
	if RUSHER_NAMES[inst.Name] then return true end
	for k in pairs(RUSHER_NAMES) do
		if string.find(inst.Name, k, 1, true) then return true end
	end
	return false
end

local function registerMonster(inst, label)
	if not inst or IGNORE_WS[inst.Name] then return end
	if isRushingMonster(inst) or label == "EntityIndicator" or label == "A60" then
		State.activeRushers[inst] = true
	end
	if State.knownMonsters[inst] then return end
	State.knownMonsters[inst] = true
	if Config.monsterAlert then
		local _, hrp = getRoot()
		local mPos = getEntityPos(inst)
		local distTxt = (hrp and mPos) and string.format(" (%dm)", math.floor((hrp.Position - mPos).Magnitude)) or ""
		notifyUser(T("alert_mon"), tostring(inst.Name) .. distTxt, "alert-triangle", 4.5)
	end
end

local function getSafeRoomCFrame()
	if State.avoidSavedCF then return State.avoidSavedCF end
	if State.lastGroundedCF then return State.lastGroundedCF end
	local mc = resolveMainClient()
	if mc and mc.Zones and mc.Zones.CurrentRoom then
		local r = mc.Zones.CurrentRoom
		local nodes = r:FindFirstChild("EntityNodes")
		if nodes and nodes:FindFirstChild("Entrance") then
			return nodes.Entrance.CFrame + Vector3.new(0, 3.5, 0)
		end
		return r:GetPivot() + Vector3.new(0, 4, 0)
	end
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local rooms = gf and gf:FindFirstChild("Rooms")
	if rooms then
		local list = rooms:GetChildren()
		local lastR = list[#list]
		if lastR then
			local nodes = lastR:FindFirstChild("EntityNodes")
			if nodes and nodes:FindFirstChild("Entrance") then
				return nodes.Entrance.CFrame + Vector3.new(0, 3.5, 0)
			end
			return lastR:GetPivot() + Vector3.new(0, 4, 0)
		end
	end
	return nil
end

local function setSafeStabilizer(hrp, enable)
	if enable then
		if not (hrp and hrp.Parent) then return end
		hrp.Anchored = false
		if not (State.safeZeroVel and State.safeZeroVel.Parent == hrp) then
			if State.safeZeroVel and State.safeZeroVel.Parent then pcall(function() State.safeZeroVel:Destroy() end) end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "CsPressureZeroVel"
			bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
			bv.Velocity = Vector3.zero
			bv.P = 1e5
			bv.Parent = hrp
			State.safeZeroVel = bv
		else
			State.safeZeroVel.Velocity = Vector3.zero
		end
	else
		if State.safeZeroVel and State.safeZeroVel.Parent then
			pcall(function() State.safeZeroVel:Destroy() end)
		end
		State.safeZeroVel = nil
	end
end

local function returnFromSafeZone(targetCF)
	local dest = targetCF or getSafeRoomCFrame()
	State.avoidSession = State.avoidSession + 1
	local mySess = State.avoidSession
	State.isAvoiding = false
	State.isReturning = true
	State.avoidSavedCF = nil

	if State.safePad and State.safePad.Parent then
		pcall(function() State.safePad:Destroy() end)
		State.safePad = nil
	end
	local char, hrp = getRoot()
	setSafeStabilizer(hrp, false)
	if not (dest and char and hrp) then
		State.isReturning = false
		return
	end

	local mc = resolveMainClient()
	if mc then mc.CantOverrideCFrame = true end
	hrp.Anchored = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(dest)
	hrp.CFrame = dest

	task.spawn(function()
		if Events and Events:FindFirstChild("ResetStatus") then
			pcall(function() Events.ResetStatus:FireServer() end)
		end
		for _ = 1, 3 do
			if State.unloaded or State.avoidSession ~= mySess then break end
			local cNow, hNow = getRoot()
			if cNow and hNow then
				hNow.AssemblyLinearVelocity = Vector3.zero
				cNow:PivotTo(dest)
				if Events and Events:FindFirstChild("SyncedPivot") then
					pcall(function() Events.SyncedPivot:InvokeServer(dest) end)
				end
			end
			task.wait(0.08)
		end
		if mc then mc.CantOverrideCFrame = false end
		State.isReturning = false
	end)
end

local function findNearestSafeLocker(maxDist)
	local _, hrp = getRoot()
	if not hrp then return nil, nil, nil, math.huge end
	local bestL, bestP, bestPart, bestD = nil, nil, nil, maxDist or 160
	for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
		if inst:IsA("Model") and inst:GetAttribute("InteractionType") == "LockerBase" and not inst:GetAttribute("OneTimeUse") then
			local folder = inst:FindFirstChild("Folder")
			local playerIn = folder and folder:FindFirstChild("PlayerIn")
			local prompt = inst:FindFirstChildOfClass("ProximityPrompt")
			local part = inst:FindFirstChild("Start") or inst:FindFirstChild("Root") or inst.PrimaryPart
			if prompt and prompt.Enabled and part and (not playerIn or not playerIn.Value) then
				local d = (hrp.Position - part.Position).Magnitude
				if d < bestD then
					bestD, bestL, bestP, bestPart = d, inst, prompt, part
				end
			end
		end
	end
	return bestL, bestP, bestPart, bestD
end

-- === LIGHTWEIGHT ESP ENGINE (NO 31-HIGHLIGHT CAP!) ===
local ESP_STYLES = {
	Monster = { col = Color3.fromRGB(255, 65, 65), allowChams = true },
	Key = { col = Color3.fromRGB(80, 255, 165), allowChams = true },
	Trap = { col = Color3.fromRGB(255, 110, 45), allowChams = false },
	Locker = { col = Color3.fromRGB(90, 190, 255), allowChams = false },
	Door = { col = Color3.fromRGB(85, 255, 115), allowChams = false },
	Research = { col = Color3.fromRGB(255, 215, 65), allowChams = false },
	Item = { col = Color3.fromRGB(205, 140, 255), allowChams = false },
}

local function removeEspEntry(target)
	local e = State.espEntries[target]
	if not e then return end
	if e.bb then pcall(function() e.bb:Destroy() end) end
	if e.hl then pcall(function() e.hl:Destroy() end) end
	State.espEntries[target] = nil
end

local function clearAllEsp()
	for t in pairs(State.espEntries) do removeEspEntry(t) end
end

local function upsertEsp(target, cat, text, partOverride)
	local style = ESP_STYLES[cat]
	if not style then return end
	local part = partOverride or getAnyPart(target)
	if not part or not part:IsDescendantOf(Workspace) then
		removeEspEntry(target)
		return
	end

	local e = State.espEntries[target]
	if not e then
		local bb = Instance.new("BillboardGui")
		bb.Name = "CsPressureEsp"
		bb.Adornee = part
		bb.Size = UDim2.fromOffset(170, 30)
		bb.MaxDistance = 0
		bb.AlwaysOnTop = true
		bb.Parent = screenGui

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(8, 8)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.BackgroundColor3 = style.col
		dot.BorderSizePixel = 0
		dot.Parent = bb
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke", dot)
		st.Color = Color3.new(0, 0, 0)
		st.Thickness = 1

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 14)
		lbl.Position = UDim2.new(0, 0, 0.5, -18)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11
		lbl.TextColor3 = style.col
		lbl.TextStrokeTransparency = 0.25
		lbl.Parent = bb

		e = { bb = bb, dot = dot, lbl = lbl, hl = nil, part = part, cat = cat, baseText = text }
		State.espEntries[target] = e
	else
		e.baseText = text
		e.cat = cat
		if e.part ~= part then
			e.part = part
			e.bb.Adornee = part
		end
	end

	local wantHl = Config.espChams and style.allowChams
	if wantHl and not e.hl then
		local hl = Instance.new("Highlight")
		hl.Adornee = target
		hl.FillColor = style.col
		hl.FillTransparency = 0.6
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.OutlineTransparency = 0.15
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = screenGui
		e.hl = hl
	elseif (not wantHl) and e.hl then
		pcall(function() e.hl:Destroy() end)
		e.hl = nil
	end
end

local function scanAndRefreshEsp()
	if not Config.espEnabled or State.unloaded then
		clearAllEsp()
		return
	end
	local valid = {}
	local function mark(t, cat, txt, part)
		if t and t.Parent then
			valid[t] = true
			upsertEsp(t, cat, txt, part)
		end
	end

	for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
		if inst:IsDescendantOf(Workspace) then
			local it = inst:GetAttribute("InteractionType")
			if Config.espKeys and (it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper") then
				local label = inst.Name
				if it == "PasswordPaper" then
					local cg = inst:FindFirstChild("Code") and inst.Code:FindFirstChild("SurfaceGui")
					local tl = cg and cg:FindFirstChild("TextLabel")
					if tl and tl.Text ~= "" then label = "Code [" .. tl.Text .. "]" end
				end
				mark(inst, "Key", label)
			elseif Config.espTraps and (it == "Trickster" or it == "MonsterLocker" or it == "Tripwire" or it == "Landmine" or it == "DrawerLandmine") then
				mark(inst, "Trap", it == "Trickster" and "FAKE DOOR" or ("TRAP: " .. tostring(it)))
			elseif Config.espLockers and (it == "LockerBase" or it == "Bed") and not inst:GetAttribute("OneTimeUse") then
				mark(inst, "Locker", it == "Bed" and "Bed" or "Locker")
			elseif Config.espDoors and (it == "DoorBase" or it == "DoubleDoor" or it == "LargeRoundDoor" or it == "InnerLock") then
				local ov = inst:FindFirstChild("OpenValue")
				if not (ov and ov.Value) then
					local sign = ""
					local fr = inst:FindFirstChild("Front")
					local sg = fr and fr:FindFirstChild("Sign") and fr.Sign:FindFirstChild("SurfaceGui")
					local tl = sg and sg:FindFirstChild("TextLabel")
					if tl and tl.Text ~= "" then sign = " [" .. tl.Text .. "]" end
					local lk = inst:GetAttribute("Locked") and " (Locked)" or ""
					mark(inst, "Door", (it == "InnerLock" and "Inner Lock" or "Door") .. sign .. lk)
				end
			elseif Config.espResearch and it == "CurrencyBase" then
				mark(inst, "Research", "Research $" .. tostring(inst:GetAttribute("Amount") or ""))
			elseif Config.espItems and (it == "ItemBase" or it == "Battery" or it == "NeoStykPickup" or it == "OxygenTank" or it == "DwellerPickup") then
				local dn = tostring(inst:GetAttribute("DisplayName") or inst.Name)
				if dn == "CodeBreacher" and Config.espKeys then
					mark(inst, "Key", "Code Breacher")
				else
					mark(inst, "Item", dn)
				end
			elseif Config.espMonsters and (it == "Turret" or it == "CustomTurret" or it == "Searchlight" or it == "SearchlightBezier" or it == "Dweller" or it == "Fraud" or it == "FishSnake") then
				if it ~= "Turret" or inst:GetAttribute("Active") then
					mark(inst, "Monster", tostring(it))
				end
			end
		end
	end

	if Config.espMonsters then
		for inst in pairs(State.activeRushers) do
			if inst and inst.Parent then mark(inst, "Monster", inst.Name)
			else State.activeRushers[inst] = nil end
		end
		local gf = Workspace:FindFirstChild("GameplayFolder")
		local mons = gf and gf:FindFirstChild("Monsters")
		if mons then
			for _, m in ipairs(mons:GetChildren()) do mark(m, "Monster", m.Name) end
		end
		for _, tagName in ipairs({ "ClientNodeMonster", "Squiddle", "Statue", "Crooked" }) do
			for _, m in ipairs(CollectionService:GetTagged(tagName)) do
				mark(m, "Monster", m.Name)
			end
		end
		for _, et in ipairs(CollectionService:GetTagged("Edentree")) do
			if not et:HasTag("Killed") then mark(et, "Monster", "Edentree") end
		end
		local mc = resolveMainClient()
		if mc and mc.Eyefestations then
			for _, ef in ipairs(mc.Eyefestations) do
				if ef.Model and ef.Model.Parent then mark(ef.Model, "Monster", "Eyefestation") end
			end
		end
	end

	local _, hrp = getRoot()
	local refPos = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position) or (hrp and hrp.Position)
	local unlimited = Config.espMaxDist >= 1000

	for target, e in pairs(State.espEntries) do
		if not valid[target] or not target.Parent or not e.part or not e.part.Parent then
			removeEspEntry(target)
		else
			local dist = refPos and (refPos - e.part.Position).Magnitude or 0
			if not unlimited and dist > Config.espMaxDist then
				e.bb.Enabled = false
				if e.hl then e.hl.Enabled = false end
			else
				e.bb.Enabled = true
				if e.hl then e.hl.Enabled = true end
				e.lbl.Text = Config.espShowDist and string.format("%s [%dm]", e.baseText, math.floor(dist + 0.5)) or e.baseText
			end
		end
	end
end

-- === NAMECALL GUARD (WITH CLEAN UNLOAD RESTORE) ===
if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
	local oldNc
	oldNc = hookmetamethod(game, "__namecall", function(self, ...)
		if State.unloaded then
			return oldNc(self, ...)
		end
		local method = getnamecallmethod()
		if method == "FireServer" and Events then
			if Config.godMode and self == Events:FindFirstChild("LocalDamage") then
				return nil
			end
			if Config.godMode and self == Events:FindFirstChild("Rag") then
				local a1 = (...)
				if a1 == true then return nil end
			end
			if Config.noSearchlights and self.Name == "RemoteEvent" and self.Parent then
				local it = GetAttribute(self.Parent, "InteractionType")
				if it == "Searchlight" or it == "SearchlightBezier" then
					local _, spotted = ...
					if spotted == true then return nil end
				end
			end
			if (Config.godMode or Config.enemyImmunity) and self.Parent then
				if self.Name == "DesiredLocation" and self.Parent.Name == "TurretSpawn" then
					local a1, a2 = ...
					if a1 == true and a2 == nil then return nil end
				elseif self.Name == "RemoteEvent" and GetAttribute(self.Parent, "InteractionType") == "Trickster" then
					return nil
				end
			end
		elseif method == "InvokeServer" then
			if self.Name == "RemoteFunction" and (self.Parent == Workspace or self.Parent == nil) then
				local a1 = (...)
				if a1 == "Disabled Connections" or (typeof(a1) == "string" and Events and FindFirstChild(Events, a1)) then
					return nil
				end
			end
		end
		return oldNc(self, ...)
	end)
	State.origHooks.namecall = oldNc
end

-- === MAINCLIENT MODULE HOOKS ===
local function isAutoResistOn()
	return Config.autoResist or Config.autoQTE or Config.enemyImmunity or Config.godMode
end

do
	local mc = resolveMainClient()
	if mc then
		if mc.LocalEntities and mc.LocalEntities.List and mc.LocalEntities.List.Eyefestation then
			local orig = mc.LocalEntities.List.Eyefestation.new
			State.origHooks.eyefest = orig
			mc.LocalEntities.List.Eyefestation.new = function(selfMc, spawnPart, ...)
				if not State.unloaded and Config.noEyefestation then
					if typeof(spawnPart) == "Instance" then
						pcall(function() spawnPart:SetAttribute("StartDespawn", true) end)
					end
					return
				end
				return orig(selfMc, spawnPart, ...)
			end
		end
		if mc.LocalEdentree and mc.LocalEdentree.raycastEdentree then
			local orig = mc.LocalEdentree.raycastEdentree
			State.origHooks.eden = orig
			mc.LocalEdentree.raycastEdentree = function(tree, st)
				if not State.unloaded and (Config.enemyImmunity or Config.godMode) then return false end
				return orig(tree, st)
			end
		end
		if mc.LocalFish and mc.LocalFish.AttackFunction then
			local orig = mc.LocalFish.AttackFunction
			State.origHooks.fish = orig
			mc.LocalFish.AttackFunction = function(...)
				if not State.unloaded and isAutoResistOn() and Events then
					pcall(function() Events.DozerCrouchingCheck:FireServer() end)
					task.wait(0.35)
					pcall(function() Events.DozerAttack:FireServer(true) end)
					return
				end
				return orig(...)
			end
		end
		if mc.AtmosphereManage and mc.AtmosphereManage.ChangeAtmosphere then
			local orig = mc.AtmosphereManage.ChangeAtmosphere
			State.origHooks.atmos = orig
			mc.AtmosphereManage.ChangeAtmosphere = function(arg)
				if not State.unloaded and Config.fullbright then return end
				return orig(arg)
			end
		end
	end
end

-- === FEATURE SETTERS ===
local function setGodMode(enabled)
	Config.godMode = enabled == true
	local mc = resolveMainClient()
	if mc and mc.LocalDamage then mc.LocalDamage.DamageImunity = Config.godMode end
	pcall(function()
		if Config.godMode then CollectionService:AddTag(localPlayer, "GodMode")
		elseif not Config.enemyImmunity then CollectionService:RemoveTag(localPlayer, "GodMode") end
	end)
end

local function setEnemyImmunity(enabled)
	Config.enemyImmunity = enabled == true
	pcall(function()
		if Config.enemyImmunity then
			CollectionService:AddTag(localPlayer, "GodMode")
			localPlayer:SetAttribute("PandeMinigame", true)
			localPlayer:SetAttribute("ParasiteImmunity", true)
		else
			if not Config.godMode then CollectionService:RemoveTag(localPlayer, "GodMode") end
			localPlayer:SetAttribute("PandeMinigame", nil)
			localPlayer:SetAttribute("ParasiteImmunity", nil)
		end
	end)
end

local function setNoEyefestation(enabled)
	Config.noEyefestation = enabled == true
	if not Config.noEyefestation then return end
	local mc = resolveMainClient()
	if mc then
		if mc.Eyefestations then
			for _, ef in ipairs(mc.Eyefestations) do
				if ef.Model and ef.Model.Parent then
					pcall(function()
						ef.Model.Parent:SetAttribute("StartDespawn", true)
						ef.Model:Destroy()
					end)
				end
			end
			table.clear(mc.Eyefestations)
			mc.ActiveEyefestation = false
		end
		if mc.CameraModule then
			mc.CameraModule.ForceLookX = 0
			mc.CameraModule.ForceLookY = 0
		end
		if mc.UI and mc.UI:FindFirstChild("EyefestationsGaze") then
			mc.UI.EyefestationsGaze.ImageTransparency = 1
		end
	end
end

local function setNoSearchlights(enabled)
	Config.noSearchlights = enabled == true
	for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
		local it = inst:GetAttribute("InteractionType")
		if it == "Searchlight" or it == "SearchlightBezier" then
			pcall(function()
				if Config.noSearchlights then
					inst:SetAttribute("DisabledEyes", true)
					local rem = inst:FindFirstChild("RemoteEvent")
					local eyes = inst:FindFirstChild("Eyes")
					if rem and eyes then
						for _, eye in ipairs(eyes:GetChildren()) do rem:FireServer(eye, false) end
					end
				else
					inst:SetAttribute("DisabledEyes", nil)
				end
			end)
		end
	end
end

local function setInfOxygen(enabled)
	Config.infOxygen = enabled == true
	local mc = resolveMainClient()
	if mc and mc.OxygenTank then
		if Config.infOxygen then
			mc.OxygenTank.TankValue.Value = 100
			mc.OxygenTank.RunOutTimer = 999999
			pcall(mc.OxygenTank.OutsideOfGas)
		else
			mc.OxygenTank.RunOutTimer = 65
		end
	end
end

if Events and Events:FindFirstChild("CheckOxygenLevel") then
	pcall(function()
		Events.CheckOxygenLevel.OnClientInvoke = function()
			if not State.unloaded and Config.infOxygen then return 100 end
			local mc = resolveMainClient()
			if mc and mc.OxygenTank then return mc.OxygenTank.GetRemainingTime() end
			return 65
		end
	end)
end

local function applyFullbrightNow()
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(185, 185, 185)
	Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 185)
	Lighting.GlobalShadows = false
	Lighting.FogStart = 100000
	Lighting.FogEnd = 100000
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		if not State.origAtmos then
			State.origAtmos = { Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare }
		end
		atm.Density = 0
		atm.Haze = 0
	end
end

local function setFullbright(enabled)
	Config.fullbright = enabled == true
	if Config.fullbright then
		applyFullbrightNow()
	else
		Lighting.Brightness = State.origLighting.Brightness
		Lighting.Ambient = State.origLighting.Ambient
		Lighting.OutdoorAmbient = State.origLighting.OutdoorAmbient
		Lighting.GlobalShadows = State.origLighting.GlobalShadows
		Lighting.FogStart = State.origLighting.FogStart
		Lighting.FogEnd = State.origLighting.FogEnd
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if atm and State.origAtmos then
			atm.Density = State.origAtmos.Density
			atm.Haze = State.origAtmos.Haze
			atm.Glare = State.origAtmos.Glare
		end
	end
end

local function setInstantPrompts(enabled)
	Config.instantPrompts = enabled == true
	if Config.instantPrompts then
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				if d:GetAttribute("OrigHoldDuration") == nil then
					d:SetAttribute("OrigHoldDuration", d.HoldDuration)
				end
				d.HoldDuration = 0
				State.modifiedPrompts[d] = true
			end
		end
	else
		for pr in pairs(State.modifiedPrompts) do
			if pr and pr.Parent then
				local orig = pr:GetAttribute("OrigHoldDuration")
				if orig ~= nil then pr.HoldDuration = orig end
			end
		end
		table.clear(State.modifiedPrompts)
	end
end

addConn(Workspace.DescendantAdded:Connect(function(d)
	if not State.unloaded and Config.instantPrompts and d:IsA("ProximityPrompt") then
		task.defer(function()
			if d and d.Parent then
				if d:GetAttribute("OrigHoldDuration") == nil then d:SetAttribute("OrigHoldDuration", d.HoldDuration) end
				d.HoldDuration = 0
				State.modifiedPrompts[d] = true
			end
		end)
	end
end))

-- === EVENT LISTENERS FOR MONSTERS & COUNTERS ===
if Events then
	if Events:FindFirstChild("DozerStare") then
		addConn(Events.DozerStare.OnClientEvent:Connect(function()
			if isAutoResistOn() then
				pcall(function() Events.DozerCrouchingCheck:FireServer() end)
				pcall(function() Events.DozerAttack:FireServer(true) end)
				local mc = resolveMainClient()
				if mc and mc.LocalFish then pcall(function() mc.LocalFish.Appear(false) end) end
			end
		end))
	end
	if Events:FindFirstChild("ParasiteMouseActivation") then
		addConn(Events.ParasiteMouseActivation.OnClientEvent:Connect(function()
			if isAutoResistOn() then
				pcall(function() Events.ParasiteShakeOff:FireServer() end)
				local mc = resolveMainClient()
				if mc and mc.LocalParasites then pcall(function() mc.LocalParasites.ShakeOffScreen() end) end
			end
		end))
	end
	if Events:FindFirstChild("Coagulate") then
		addConn(Events.Coagulate.OnClientEvent:Connect(function()
			if isAutoResistOn() then
				task.defer(function()
					pcall(function() Events.Coagulate:FireServer(false) end)
					local mc = resolveMainClient()
					if mc and mc.LocalCoagulate then
						pcall(function()
							mc.LocalCoagulate.ShakeImage(false)
							mc.LocalCoagulate.Despawn()
						end)
					end
				end)
			end
		end))
	end
	local function onSpecialFx(fx, a1)
		if fx == "EntityIndicator" and typeof(a1) == "Instance" then
			registerMonster(a1, "EntityIndicator")
		elseif fx == "A60StaticIndicatorTrack" and typeof(a1) == "Instance" then
			registerMonster(a1, "A60")
		elseif fx == "A60StaticIndicator" and Config.monsterAlert then
			notifyUser(T("alert_mon"), "A-60 Incoming!", "alert-triangle", 4.5)
		elseif fx == "WitchingHour" and a1 == true and Config.monsterAlert then
			notifyUser(T("alert_mon"), "Witching Hour (3 AM)!", "alert-triangle", 4.5)
		end
	end
	if Events:FindFirstChild("SpecialEffect") then addConn(Events.SpecialEffect.OnClientEvent:Connect(onSpecialFx)) end
	if Events:FindFirstChild("URSpecialEffects") then addConn(Events.URSpecialEffects.OnClientEvent:Connect(onSpecialFx)) end
	if Events:FindFirstChild("LocalEntityReplicate") then
		addConn(Events.LocalEntityReplicate.OnClientEvent:Connect(function(eType, eArg)
			if typeof(eArg) == "Instance" and eType ~= "Eyefestation" then
				registerMonster(eArg, tostring(eType))
			elseif Config.monsterAlert then
				notifyUser(T("alert_mon"), tostring(eType), "alert-triangle", 4)
			end
		end))
	end
end

addConn(Workspace.ChildAdded:Connect(function(ch)
	if State.unloaded then return end
	task.defer(function()
		if not ch or not ch.Parent then return end
		if ch.Name == "Root" and ch:FindFirstChild("HangerStab") then
			if Config.monsterAlert then
				notifyUser(T("alert_mon"), "Redeemer / Hanger Ghost", "alert-triangle", 4)
			end
			if isAutoResistOn() then
				task.wait(0.22)
				local rem = ch:FindFirstChild("RemoteEvent")
				if rem and ch.Parent then
					pcall(function()
						rem:FireServer("Fire")
						rem:FireServer("Death")
					end)
				end
			end
			return
		end
		if isRushingMonster(ch) then
			registerMonster(ch, "Rush")
		end
	end)
end))

addConn(CollectionService:GetInstanceAddedSignal("ClientNodeMonster"):Connect(function(inst)
	task.defer(registerMonster, inst, "NodeMonster")
end))

-- === DOOR / LOCK / LOOT HELPERS ===
local function tryOpenDoorInstance(inst, rootPos, maxDist)
	if not (inst and inst:IsDescendantOf(Workspace)) then return false end
	local it = inst:GetAttribute("InteractionType")
	if it == "DoorBase" or it == "DoubleDoor" then
		local ov = inst:FindFirstChild("OpenValue")
		if ov and ov.Value then return false end
		if inst:GetAttribute("Locked") and inst:FindFirstChild("Lock") then
			local lockMain = inst.Lock:FindFirstChild("Main")
			if lockMain and (rootPos - lockMain.Position).Magnitude <= (maxDist or 9) then
				local code = localPlayer:GetAttribute("Code")
				local rf = lockMain:FindFirstChild("RemoteFunction")
				if code and rf then
					task.spawn(function() pcall(function() rf:InvokeServer(tostring(code)) end) end)
					return true
				end
				local pr = lockMain:FindFirstChildOfClass("ProximityPrompt")
				local pf = localPlayer:FindFirstChild("PlayerFolder")
				local inv = pf and pf:FindFirstChild("Inventory")
				if pr and pr.Enabled and inv and (inv:FindFirstChild("NormalKeyCard") or inv:FindFirstChild("CodeBreacher")) and fireproximityprompt then
					pcall(fireproximityprompt, pr)
					return true
				end
			end
		else
			local doorRoot = inst:FindFirstChild("Root") or getAnyPart(inst)
			if doorRoot and (rootPos - doorRoot.Position).Magnitude <= (maxDist or 11) then
				local rem = doorRoot:FindFirstChild("RemoteEvent")
				if rem and doorRoot:GetAttribute("HasEvent") then
					pcall(function() rem:FireServer(true) end)
					return true
				end
				local pr = doorRoot:FindFirstChildOfClass("ProximityPrompt")
				if pr and pr.Enabled and fireproximityprompt then
					pcall(fireproximityprompt, pr)
					return true
				end
			end
		end
	elseif it == "LargeRoundDoor" then
		local ov = inst:FindFirstChild("OpenValue")
		local rem = inst:FindFirstChild("RemoteEvent")
		local tp = inst:FindFirstChild("TouchPart") or inst.PrimaryPart
		if rem and tp and not (ov and ov.Value) and (rootPos - tp.Position).Magnitude <= (maxDist or 15) then
			pcall(function() rem:FireServer() end)
			return true
		end
	elseif it == "InnerLock" then
		local hl = inst:FindFirstChild("HighLight")
		local lm = hl and hl:FindFirstChild("Main")
		if lm and (rootPos - lm.Position).Magnitude <= (maxDist or 9) then
			local pp = hl:FindFirstChild("ProxyPart")
			local pr = pp and pp:FindFirstChildOfClass("ProximityPrompt")
			local pf = localPlayer:FindFirstChild("PlayerFolder")
			local inv = pf and pf:FindFirstChild("Inventory")
			if pr and pr.Enabled and inv and inv:FindFirstChild("InnerKeyCard") and fireproximityprompt then
				pcall(fireproximityprompt, pr)
				return true
			end
		end
	end
	return false
end

local function tryCollectNearbyLoot(rootPos, range)
	if not fireproximityprompt then return false end
	local picked = false
	for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
		if inst:IsDescendantOf(Workspace) then
			local it = inst:GetAttribute("InteractionType")
			if it == "CurrencyBase" or it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper"
				or it == "Battery" or it == "NeoStykPickup" or it == "OxygenTank" or it == "ItemBase" then
				local part = getAnyPart(inst)
				if part and (rootPos - part.Position).Magnitude <= range then
					local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
					if pr and pr.Enabled then
						pcall(fireproximityprompt, pr)
						picked = true
					end
				end
			end
		end
	end
	return picked
end

-- === FAST QTE & VISUAL LOCK STEP (202) ===
bindStep("CsPressureFastLoop", 202, function()
	if State.unloaded then return end
	local mc = resolveMainClient()

	if (Config.autoQTE or isAutoResistOn()) and mc and mc.UI then
		local pande = mc.UI:FindFirstChild("PandemoniumMiniGame")
		if pande and pande.Visible then
			local bg = pande:FindFirstChild("Background")
			local fr = bg and bg:FindFirstChild("Frame")
			if fr then
				local c = fr:FindFirstChild("circle")
				local m = fr:FindFirstChild("middle")
				local b = fr:FindFirstChild("Bar")
				if c and m then c.Position = m.Position end
				if b then b.Size = UDim2.new(0.4, 0, 0.062, 0) end
			end
		end
		local hanger = mc.UI:FindFirstChild("HangerMinigame")
		if hanger and hanger.Visible and mc.Animations and mc.Animations.HangerGunAim then
			local tr = mc.Animations.HangerGunAim
			if tr.IsPlaying and tr.Speed == 0 then
				tr.TimePosition = -0.02
			end
		end
	end

	if Config.fullbright and Lighting.Brightness < 2 then
		applyFullbrightNow()
	end
	if Config.noEyefestation and mc and mc.CameraModule and mc.ActiveEyefestation then
		mc.CameraModule.ForceLookX = 0
		mc.CameraModule.ForceLookY = 0
	end
end)

-- === NOCLIP STEPPED ===
addConn(RunService.Stepped:Connect(function()
	if State.unloaded then return end
	local char = localPlayer and localPlayer.Character
	if not char then return end
	if Config.noClip then
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.CanCollide then
				if State.savedCollide[p] == nil then State.savedCollide[p] = true end
				p.CanCollide = false
			end
		end
	elseif next(State.savedCollide) ~= nil then
		for p, orig in pairs(State.savedCollide) do
			if p and p.Parent then p.CanCollide = orig end
		end
		table.clear(State.savedCollide)
	end
end))

-- === THROTTLED GAMEPLAY LOOP (ZERO 60-FPS SPAM!) ===
do
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include

	local lastImmunityTick = 0
	local lastQteTick = 0
	local lastDoorLootTick = 0
	local lastSafeSyncTick = 0
	local lastHangerTick = 0

	addConn(RunService.Heartbeat:Connect(function()
		if State.unloaded then return end
		local now = os.clock()
		local mc = resolveMainClient()
		local char, hrp = getRoot()

		-- Track safe room floor CFrame
		if hrp and not State.isAvoiding and not State.isReturning and mc and not mc.PlayerDead then
			local gf = Workspace:FindFirstChild("GameplayFolder")
			local rooms = gf and gf:FindFirstChild("Rooms")
			if rooms then
				floorRay.FilterDescendantsInstances = { rooms }
				local down = Workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), floorRay)
				local up = Workspace:Raycast(hrp.Position, Vector3.new(0, 60, 0), floorRay)
				if down and up then
					State.lastGroundedCF = hrp.CFrame
				end
			end
		end

		-- Oxygen & Speeds
		if Config.infOxygen and mc and mc.OxygenTank and mc.OxygenTank.TankValue.Value < 100 then
			mc.OxygenTank.TankValue.Value = 100
		end
		if mc then
			if Config.walkSpeedBoost and mc.CameraModule and mc.CameraModule.WalkSpeed ~= Config.walkSpeedVal then
				mc.CameraModule.WalkSpeed = Config.walkSpeedVal
				if mc.StatusEffects then pcall(function() mc.StatusEffects:RefreshSpeed(localPlayer) end) end
			end
			if Config.swimSpeedBoost and mc.Swimming and mc.Swimming.SwimmingSpeed ~= Config.swimSpeedVal then
				mc.Swimming.SwimmingSpeed = Config.swimSpeedVal
			end
		end

		-- Instant Prompts active proxy
		if Config.instantPrompts and mc and mc.Interactions and mc.Interactions.Base and mc.Interactions.Base.Current then
			local pr = mc.Interactions.Base.Current.Proxy
			if pr and pr.HoldDuration > 0 then pr.HoldDuration = 0 end
		end

		-- Auto Resist & QTEs (throttled safely)
		if isAutoResistOn() and mc then
			if (now - lastHangerTick) > 0.35 then
				for _, ch in ipairs(Workspace:GetChildren()) do
					if ch.Name == "Root" and ch:FindFirstChild("HangerStab") and ch:GetAttribute("Active") then
						local rem = ch:FindFirstChild("RemoteEvent")
						if rem then
							lastHangerTick = now
							pcall(function() rem:FireServer("Fire") rem:FireServer("Death") end)
						end
					end
				end
			end

			if (localPlayer:GetAttribute("ParasiteSwarm") or 0) > 0 and (now - lastQteTick) > 0.25 then
				lastQteTick = now
				if Events and Events:FindFirstChild("ParasiteShakeOff") then pcall(function() Events.ParasiteShakeOff:FireServer() end) end
				if mc.LocalParasites then pcall(function() mc.LocalParasites.ShakeOffScreen() end) end
			end

			if mc.UI then
				if mc.UI:FindFirstChild("Popups") and #mc.UI.Popups:GetChildren() > 0 then
					if mc.SpecialLocalEffects and mc.SpecialLocalEffects.Effects and mc.SpecialLocalEffects.Effects.CleanPainterPopup then
						pcall(mc.SpecialLocalEffects.Effects.CleanPainterPopup)
					end
				end
				local bf = mc.UI:FindFirstChild("BottomFeederMinigame")
				if bf and bf.Visible and (now - lastQteTick) > 0.18 then
					lastQteTick = now
					for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
						if inst:GetAttribute("InteractionType") == "FishSnake" then
							pcall(function() inst:SetAttribute("Scared", false) inst:SetAttribute("Scared", true) end)
						end
					end
					local bg = bf:FindFirstChild("Background")
					if bg and firesignal then
						if bg:FindFirstChild("LeftButton") then pcall(firesignal, bg.LeftButton.Activated) end
						if bg:FindFirstChild("RightButton") then pcall(firesignal, bg.RightButton.Activated) end
					end
				end
				local vl = mc.UI:FindFirstChild("VoidLockerMinigame")
				if vl and vl.Visible and (now - lastQteTick) > 0.35 then
					lastQteTick = now
					for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
						if inst:GetAttribute("InteractionType") == "MonsterLocker" and inst:FindFirstChild("Folder") then
							local rf = inst.Folder:FindFirstChild("Enter")
							if rf then
								task.spawn(function()
									local ok, res = pcall(function() return rf:InvokeServer("self") end)
									if ok and res == "selfrescue" and mc.UI and mc.UI:FindFirstChild("VoidLockerMinigame") then
										mc.UI.VoidLockerMinigame.Visible = false
										if mc.CameraModule then pcall(mc.CameraModule.LockToggle, true) end
									end
								end)
							end
						end
					end
				end
			end

			-- Throttled entity freezes (every 0.35s — zero remote spam!)
			if (now - lastImmunityTick) >= 0.35 then
				lastImmunityTick = now
				if mc.DistanceChecks and mc.DistanceChecks.List then
					for part in pairs(mc.DistanceChecks.List) do
						if part and part.Parent and not part:GetAttribute("HasEvent") and part:FindFirstAncestor("TricksterDoor") then
							mc.DistanceChecks.List[part] = nil
						end
					end
				end
				if mc.LocalStatues then
					for _, st in ipairs(mc.LocalStatues.ActiveStatues or {}) do
						if st.Model and st.Model:FindFirstChild("Events") and st.Model.Events:FindFirstChild("DetectLight") then
							st.Looking = true
							pcall(function() st.Model.Events.DetectLight:FireServer(true) end)
						end
					end
					for _, cr in ipairs(mc.LocalStatues.ActiveCrookeds or {}) do
						if cr.Model and cr.Model:FindFirstChild("Events") and cr.Model.Events:FindFirstChild("DetectLight") then
							cr.Looking = true
							pcall(function() cr.Model.Events.DetectLight:FireServer(true) end)
						end
					end
				end
				for _, dw in ipairs(CollectionService:GetTagged("Dweller")) do
					local ev = dw:FindFirstChild("Events") and dw.Events:FindFirstChild("RemoteEvent")
					if ev and dw:GetAttribute("State") ~= "Scared" then
						pcall(function() ev:FireServer(nil, true, false) end)
					end
				end
				if mc.LocalSquiddles and #(mc.LocalSquiddles.ActiveSquiddles or {}) > 0 then
					for _, sq in ipairs(mc.LocalSquiddles.ActiveSquiddles) do
						if sq.Looking or sq.Growl then
							sq.Looking, sq.Growl, sq.GrowlBuildUp = false, false, nil
							if Events and Events:FindFirstChild("Squiddle") then
								pcall(function() Events.Squiddle:FireServer(sq.Model, false) end)
							end
						end
					end
					mc.LocalSquiddles.BuildUp = 0
					mc.LocalSquiddles.TargetSquiddle = nil
				end
				if mc.SkinlessClient and mc.SkinlessClient.Spawned then
					mc.SkinlessClient.OnLineOfSight = false
					mc.SkinlessClient.Chase = false
					mc.SkinlessClient.JumpscareTime = -1
				end
				if mc.LocalEntities and mc.LocalEntities.ActiveEntities and mc.LocalEntities.ActiveEntities.A200 then
					mc.LocalEntities.ActiveEntities.A200.CanDetect = false
				end
			end
		end

		if Config.autoQTE and mc and (now - lastQteTick) >= 0.25 then
			if mc.InMinigame and mc.FixMiniGame and mc.FixMiniGame.SavedModel then
				local gm = mc.FixMiniGame.SavedModel
				local ptr = gm:FindFirstChild("Pointer")
				local ind = gm:FindFirstChild("SuccessIndicator")
				local rem = gm:FindFirstChild("RemoteEvent")
				if ptr and ptr.PrimaryPart and ind and ind.PrimaryPart and rem then
					if ptr.PrimaryPart.CFrame.UpVector:Dot(ind.PrimaryPart.CFrame.UpVector) > 0.93 then
						lastQteTick = now
						pcall(function() rem:FireServer(true) end)
					end
				end
			end
			if mc.RadioMiniGame and mc.RadioMiniGame.InRadio and mc.RadioMiniGame.SavedModel then
				local rad = mc.RadioMiniGame.SavedModel
				local tp = rad:GetAttribute("Chan_P")
				local rem = rad:FindFirstChild("RemoteEvent")
				if typeof(tp) == "Instance" and tp:IsA("BasePart") and rad:FindFirstChild("Notch") and rem then
					lastQteTick = now
					rad.Notch.CFrame = tp.CFrame
					pcall(function() rem:FireServer(tp.CFrame) end)
				end
			end
			if mc.BigTopperLocal and mc.BigTopperLocal.Playing then
				for _, ch in ipairs(Workspace:GetChildren()) do
					if ch.Name == "Ring" and ch:IsA("Model") then
						local tc = ch:FindFirstChild("Target")
						if tc and tc:IsA("Model") and tc.PrimaryPart and Workspace.CurrentCamera then
							tc:PivotTo(CFrame.lookAlong(tc.PrimaryPart.Position, Workspace.CurrentCamera.CFrame.LookVector))
						end
					end
				end
			end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if pg and pg:FindFirstChild("NotebookUI") then
				lastQteTick = now
				for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
					if inst:GetAttribute("InteractionType") == "Notebook" and inst:FindFirstChild("ValidateMathProblem") then
						local c = inst:GetAttribute("CorrectChoice")
						if c then pcall(function() inst.ValidateMathProblem:FireServer(c) end) end
					end
				end
			end
		end

		-- Auto Open Doors & Auto Collect Loot (every 0.16s)
		if hrp and (Config.autoDoors or Config.autoLoot) and (now - lastDoorLootTick) >= 0.16 then
			lastDoorLootTick = now
			if Config.autoDoors then
				for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
					tryOpenDoorInstance(inst, hrp.Position, 12)
				end
			end
			if Config.autoLoot then
				tryCollectNearbyLoot(hrp.Position, Config.autoLootRange)
			end
		end

		-- Monster Evasion (Auto Hide / Sky Safe Zone)
		if (Config.autoHideLocker or Config.avoidSkyZone) and hrp and char and mc and not mc.PlayerDead and not mc.IsGhost then
			local refOrigin = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position)
				or (State.lastGroundedCF and State.lastGroundedCF.Position)
				or hrp.Position

			local nearestDist = math.huge
			for _, ch in ipairs(Workspace:GetChildren()) do
				if isRushingMonster(ch) then State.activeRushers[ch] = true end
			end
			for inst in pairs(State.activeRushers) do
				if inst and inst.Parent then
					local mp = getEntityPos(inst)
					if mp then nearestDist = math.min(nearestDist, (refOrigin - mp).Magnitude) end
				else
					State.activeRushers[inst] = nil
				end
			end
			local gf = Workspace:FindFirstChild("GameplayFolder")
			local mons = gf and gf:FindFirstChild("Monsters")
			if mons then
				for _, m in ipairs(mons:GetChildren()) do
					if isRushingMonster(m) then
						local mp = getEntityPos(m)
						if mp then nearestDist = math.min(nearestDist, (refOrigin - mp).Magnitude) end
					end
				end
			end

			if nearestDist <= Config.triggerDist then
				if Config.autoHideLocker and not mc.LockerState and not State.isAvoiding then
					local locker, prompt, startPart = findNearestSafeLocker(160)
					if locker and prompt and startPart then
						char:PivotTo(startPart.CFrame)
						if Events and Events:FindFirstChild("SyncedPivot") then
							task.spawn(function() pcall(function() Events.SyncedPivot:InvokeServer(startPart.CFrame) end) end)
						end
						if fireproximityprompt then pcall(fireproximityprompt, prompt) end
						State.autoHidLocker = locker
					elseif Config.avoidSkyZone then
						State.avoidSession = State.avoidSession + 1
						State.isReturning = false
						State.isAvoiding = true
						State.avoidSavedCF = State.lastGroundedCF or hrp.CFrame
					end
				elseif Config.avoidSkyZone and not mc.LockerState and not State.isAvoiding then
					State.avoidSession = State.avoidSession + 1
					State.isReturning = false
					State.isAvoiding = true
					State.avoidSavedCF = State.lastGroundedCF or hrp.CFrame
				end

				if State.isAvoiding and State.avoidSavedCF then
					local safeCF = State.avoidSavedCF + Vector3.new(0, Config.safeHeight, 0)
					if not (State.safePad and State.safePad.Parent) then
						local pad = Instance.new("Part")
						pad.Name = "CsPressureSafePad"
						pad.Size = Vector3.new(26, 2, 26)
						pad.Transparency = 0.65
						pad.Color = Color3.fromRGB(80, 240, 150)
						pad.Material = Enum.Material.ForceField
						pad.Anchored = true
						pad.CanCollide = true
						pad.Parent = Workspace
						State.safePad = pad
					end
					State.safePad.CFrame = safeCF * CFrame.new(0, -3.5, 0)

					-- Server-replicated hover (hrp.Anchored = false + BodyVelocity)
					hrp.Anchored = false
					setSafeStabilizer(hrp, true)
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					char:PivotTo(safeCF)

					if (now - lastSafeSyncTick) >= 0.25 and Events and Events:FindFirstChild("SyncedPivot") then
						lastSafeSyncTick = now
						local sess = State.avoidSession
						task.spawn(function()
							if State.isAvoiding and State.avoidSession == sess then
								pcall(function() Events.SyncedPivot:InvokeServer(safeCF) end)
							end
						end)
					end
				end
			elseif nearestDist > (Config.triggerDist + 80) then
				if State.autoHidLocker and mc.LockerState and mc.Locker and not mc.Locker.CantExit then
					State.autoHidLocker = nil
					task.spawn(function() pcall(mc.Locker.Exit) end)
				end
				if State.isAvoiding then
					returnFromSafeZone(State.avoidSavedCF or State.lastGroundedCF)
				end
			end
		end
	end))
end

-- === 4-STAR (350%+) AUTO ROOM RUNNER ===
task.spawn(function()
	while not State.unloaded do
		if not Config.autoRoomRush or not isInRun() then
			task.wait(0.25)
		else
			local mc = resolveMainClient()
			local char, hrp = getRoot()
			if not (char and hrp and mc and not mc.PlayerDead and not mc.IsGhost) then
				task.wait(0.3)
			elseif State.isAvoiding or State.isReturning then
				task.wait(0.2)
			else
				-- Check if a rushing monster is active -> wait in Sky Safe Zone if enabled
				local hasRusher = false
				for inst in pairs(State.activeRushers) do
					if inst and inst.Parent then hasRusher = true break end
				end
				if hasRusher and Config.rushSafeZone then
					if not State.isAvoiding then
						State.avoidSavedCF = State.lastGroundedCF or hrp.CFrame
						State.isAvoiding = true
					end
					task.wait(0.2)
				else
					-- Find next unopened progression door (preferring the lowest room number / furthest forward door)
					local targetDoor, targetPart, needsUnlockItem = nil, nil, false
					local bestDoorScore = math.huge

					for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
						if inst:IsDescendantOf(Workspace) then
							local it = inst:GetAttribute("InteractionType")
							if it == "DoorBase" or it == "DoubleDoor" or it == "LargeRoundDoor" then
								local ov = inst:FindFirstChild("OpenValue")
								if not (ov and ov.Value) then
									local part = inst:FindFirstChild("Root") or inst:FindFirstChild("TouchPart") or getAnyPart(inst)
									if part then
										local roomNum = tonumber(inst:GetAttribute("RoomNumber")) or 9999
										local d = (hrp.Position - part.Position).Magnitude
										local score = (roomNum < 9999) and (roomNum * 100 + d * 0.01) or (50000 + d)
										if score < bestDoorScore then
											bestDoorScore = score
											targetDoor = inst
											targetPart = part
											needsUnlockItem = (inst:GetAttribute("Locked") == true)
										end
									end
								end
							end
						end
					end

					-- If the door is locked and we don't have the code/keycard yet, grab KeyCard / CodeBreacher / PasswordPaper first
					if targetDoor and needsUnlockItem then
						local code = localPlayer:GetAttribute("Code")
						local pf = localPlayer:FindFirstChild("PlayerFolder")
						local inv = pf and pf:FindFirstChild("Inventory")
						local hasKey = (code ~= nil) or (inv and (inv:FindFirstChild("NormalKeyCard") or inv:FindFirstChild("InnerKeyCard") or inv:FindFirstChild("CodeBreacher")))
						if not hasKey then
							for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
								local it = inst:GetAttribute("InteractionType")
								local dn = tostring(inst:GetAttribute("DisplayName") or inst.Name)
								if it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper" or dn == "CodeBreacher" then
									local kp = getAnyPart(inst)
									if kp then
										local destCF = CFrame.new(kp.Position + Vector3.new(0, 3, 0))
										char:PivotTo(destCF)
										if Events and Events:FindFirstChild("SyncedPivot") then
											pcall(function() Events.SyncedPivot:InvokeServer(destCF) end)
										end
										task.wait(0.12)
										tryCollectNearbyLoot(kp.Position, 12)
										break
									end
								end
							end
						end
					end

					if targetDoor and targetPart then
						local standCF = targetPart.CFrame * CFrame.new(0, 2.5, 3.2)
						char:PivotTo(standCF)
						hrp.AssemblyLinearVelocity = Vector3.zero
						if Events and Events:FindFirstChild("SyncedPivot") then
							pcall(function() Events.SyncedPivot:InvokeServer(standCF) end)
						end
						if Config.rushCollect then
							tryCollectNearbyLoot(targetPart.Position, 22)
						end
						tryOpenDoorInstance(targetDoor, targetPart.Position, 16)
					end

					task.wait(math.max(0.35, Config.rushDelaySec or 0.75))
				end
			end
		end
	end
end)

-- === PERIODIC ESP & RADAR HUD LOOP ===
task.spawn(function()
	local lastMonDist = nil
	while not State.unloaded do
		pcall(scanAndRefreshEsp)

		if not Config.radarHud then
			radarFrame.Visible = false
			lastMonDist = nil
		else
			radarFrame.Visible = true
			if not isInRun() then
				rRoomLbl.Text = T("hud_room") .. ": " .. T("hud_lobby")
				rThreatLbl.Text = T("hud_monster") .. ": " .. T("hud_safe")
				rThreatLbl.TextColor3 = Color3.fromRGB(115, 225, 145)
				rLockerLbl.Text = T("hud_locker") .. ": —"
				radarStroke.Color = Color3.fromRGB(52, 56, 68)
			else
				local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
				local doors = pf and pf:FindFirstChild("DoorsOpened")
				local rNum = doors and doors.Value or 0
				rRoomLbl.Text = string.format("%s: #%d", T("hud_room"), rNum)

				local _, hrp = getRoot()
				local nearestM, nearestD = nil, nil
				if hrp then
					for inst in pairs(State.activeRushers) do
						if inst and inst.Parent then
							local mp = getEntityPos(inst)
							if mp then
								local d = (hrp.Position - mp).Magnitude
								if not nearestD or d < nearestD then
									nearestD, nearestM = d, inst.Name
								end
							end
						end
					end
				end

				if nearestD and nearestM then
					local arrow = "•"
					if lastMonDist then
						if nearestD < lastMonDist - 1.5 then arrow = "▲"
						elseif nearestD > lastMonDist + 1.5 then arrow = "▼" end
					end
					lastMonDist = nearestD
					rThreatLbl.Text = string.format("%s: %s %dm %s", T("hud_monster"), nearestM, math.floor(nearestD + 0.5), arrow)
					rThreatLbl.TextColor3 = Color3.fromRGB(255, 80, 80)
					radarStroke.Color = Color3.fromRGB(255, 80, 80)
				else
					lastMonDist = nil
					rThreatLbl.Text = T("hud_monster") .. ": " .. T("hud_safe")
					rThreatLbl.TextColor3 = Color3.fromRGB(115, 225, 145)
					radarStroke.Color = Color3.fromRGB(52, 56, 68)
				end

				local _, _, _, lDist = findNearestSafeLocker(250)
				if lDist < 250 then
					rLockerLbl.Text = string.format("%s: %dm", T("hud_locker"), math.floor(lDist + 0.5))
				else
					rLockerLbl.Text = T("hud_locker") .. ": —"
				end
			end
		end

		task.wait(0.25)
	end
end)

-- === CONFIG SYSTEM (CsPressurePublic/configs) ===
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
		return string.sub(raw:gsub("[^%w%-%_]", ""), 1, 24)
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
			if fn and fn:sub(-5) == ".json" then table.insert(out, fn:sub(1, -6)) end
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
		setGodMode(Config.godMode)
		setEnemyImmunity(Config.enemyImmunity)
		setNoEyefestation(Config.noEyefestation)
		setNoSearchlights(Config.noSearchlights)
		setInfOxygen(Config.infOxygen)
		setInstantPrompts(Config.instantPrompts)
		setFullbright(Config.fullbright)
		radarFrame.Visible = Config.radarHud
		scanAndRefreshEsp()
		if WindUI and type(WindUI.SetTheme) == "function" then
			pcall(function() WindUI:SetTheme(Config.uiTheme) end)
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

	local function load(rawName, isAuto, rebuildFn)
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
		applyAll()
		if type(dec.hud) == "table" and not (isAuto and State.hasSavedLayoutFile) then
			applyHudLayout(dec.hud)
		end
		if rebuildFn then task.defer(rebuildFn) end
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

local function parseKeybindArg(val)
	if typeof(val) == "EnumItem" then return val end
	if type(val) == "string" and val ~= "" and val ~= "None" then
		local ok, kc = pcall(function() return Enum.KeyCode[val] end)
		if ok and kc then return kc end
	end
	return nil
end

rebuildWindUI = function(silent)
	if State.unloaded or not WindUI then return end
	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
	end

	local Window = WindUI:CreateWindow({
		Title = "Hadal Pressure",
		Icon = "compass",
		Author = "9icon & dirol014",
		Folder = PUBLIC_DIR,
		Size = UDim2.fromOffset(600, 440),
		Transparent = true,
		Theme = Config.uiTheme or "Dark",
		Resizable = true,
		SideBarWidth = 175,
		ToggleKey = Config.menuKey or Enum.KeyCode.RightShift,
		OpenButton = {
			Title = "Hadal Pressure",
			Icon = "compass",
			CornerRadius = UDim.new(0, 12),
			StrokeThickness = 1.5,
			Draggable = true,
			OnlyMobile = false,
			Enabled = true,
		},
	})
	activeWindow = Window
	windOpenHint = true
	pcall(function()
		if type(Window.SetToggleKey) == "function" then Window:SetToggleKey(Config.menuKey or Enum.KeyCode.RightShift) end
		if type(Window.OnOpen) == "function" then Window:OnOpen(function() windOpenHint = true end) end
		if type(Window.OnClose) == "function" then Window:OnClose(function() windOpenHint = false end) end
		if type(Window.OnDestroy) == "function" then Window:OnDestroy(function() windOpenHint = false end) end
		Window:Tag({ Title = "v1.0 Public", Color = Color3.fromHex("#30ff6a") })
	end)

	-- 1. VISUALS (ESP)
	local tabEsp = Window:Tab({ Title = T("tab_visuals"), Icon = "eye" })
	do
		local secMain = tabEsp:Section({ Title = T("sec_esp_main"), Opened = true })
		secMain:Toggle({
			Title = T("opt_esp_master"),
			Value = Config.espEnabled,
			Callback = function(v) Config.espEnabled = v scanAndRefreshEsp() end,
		})
		secMain:Toggle({
			Title = T("opt_esp_dist"),
			Value = Config.espShowDist,
			Callback = function(v) Config.espShowDist = v scanAndRefreshEsp() end,
		})
		secMain:Toggle({
			Title = T("opt_esp_chams"),
			Value = Config.espChams,
			Callback = function(v) Config.espChams = v scanAndRefreshEsp() end,
		})
		secMain:Slider({
			Title = T("opt_esp_maxdist"),
			Step = 25,
			Value = { Min = 50, Max = 1000, Default = Config.espMaxDist },
			Callback = function(v) Config.espMaxDist = v scanAndRefreshEsp() end,
		})

		local secCats = tabEsp:Section({ Title = T("sec_esp_cats"), Opened = true })
		secCats:Toggle({ Title = T("opt_esp_monsters"), Value = Config.espMonsters, Callback = function(v) Config.espMonsters = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_keys"), Value = Config.espKeys, Callback = function(v) Config.espKeys = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_traps"), Value = Config.espTraps, Callback = function(v) Config.espTraps = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_lockers"), Value = Config.espLockers, Callback = function(v) Config.espLockers = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_doors"), Value = Config.espDoors, Callback = function(v) Config.espDoors = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_research"), Value = Config.espResearch, Callback = function(v) Config.espResearch = v scanAndRefreshEsp() end })
		secCats:Toggle({ Title = T("opt_esp_items"), Value = Config.espItems, Callback = function(v) Config.espItems = v scanAndRefreshEsp() end })
	end

	-- 2. SAFETY & GOD
	local tabSafe = Window:Tab({ Title = T("tab_safety"), Icon = "shield" })
	do
		local secSurv = tabSafe:Section({ Title = T("sec_survival"), Opened = true })
		secSurv:Toggle({ Title = T("opt_godmode"), Value = Config.godMode, Callback = function(v) setGodMode(v) end })
		secSurv:Toggle({ Title = T("opt_autoresist"), Value = Config.autoResist, Callback = function(v) Config.autoResist = v end })
		secSurv:Toggle({ Title = T("opt_immunity"), Value = Config.enemyImmunity, Callback = function(v) setEnemyImmunity(v) end })
		secSurv:Toggle({ Title = T("opt_noeyefest"), Value = Config.noEyefestation, Callback = function(v) setNoEyefestation(v) end })
		secSurv:Toggle({ Title = T("opt_nosearch"), Value = Config.noSearchlights, Callback = function(v) setNoSearchlights(v) end })
		secSurv:Toggle({ Title = T("opt_infoxygen"), Value = Config.infOxygen, Callback = function(v) setInfOxygen(v) end })

		local secEv = tabSafe:Section({ Title = T("sec_evasion"), Opened = true })
		secEv:Toggle({ Title = T("opt_mon_alert"), Value = Config.monsterAlert, Callback = function(v) Config.monsterAlert = v end })
		secEv:Toggle({ Title = T("opt_autohide"), Value = Config.autoHideLocker, Callback = function(v) Config.autoHideLocker = v end })
		secEv:Toggle({
			Title = T("opt_avoid_sky"),
			Value = Config.avoidSkyZone,
			Callback = function(v)
				Config.avoidSkyZone = v
				if not v and State.isAvoiding then returnFromSafeZone(State.avoidSavedCF) end
			end,
		})
		secEv:Slider({
			Title = T("opt_trigger_dist"),
			Step = 10,
			Value = { Min = 100, Max = 600, Default = Config.triggerDist },
			Callback = function(v) Config.triggerDist = v end,
		})
		secEv:Slider({
			Title = T("opt_safe_height"),
			Step = 10,
			Value = { Min = 80, Max = 300, Default = Config.safeHeight },
			Callback = function(v) Config.safeHeight = v end,
		})
		secEv:Button({
			Title = T("opt_unstuck_btn"),
			Icon = "corner-down-left",
			Callback = function()
				returnFromSafeZone(getSafeRoomCFrame())
				notifyUser("Hadal Pressure", T("unstuck_ok"), "check", 2.5)
			end,
		})
	end

	-- 3. AUTOMATION & 4-STAR RUSH
	local tabAuto = Window:Tab({ Title = T("tab_auto"), Icon = "zap" })
	do
		local secDL = tabAuto:Section({ Title = T("sec_doors_loot"), Opened = true })
		secDL:Toggle({ Title = T("opt_inst_prompts"), Value = Config.instantPrompts, Callback = function(v) setInstantPrompts(v) end })
		secDL:Toggle({ Title = T("opt_auto_doors"), Value = Config.autoDoors, Callback = function(v) Config.autoDoors = v end })
		secDL:Toggle({ Title = T("opt_auto_loot"), Value = Config.autoLoot, Callback = function(v) Config.autoLoot = v end })
		secDL:Slider({
			Title = T("opt_loot_range"),
			Step = 1,
			Value = { Min = 6, Max = 30, Default = Config.autoLootRange },
			Callback = function(v) Config.autoLootRange = v end,
		})

		local secQ = tabAuto:Section({ Title = T("sec_qte"), Opened = true })
		secQ:Toggle({ Title = T("opt_auto_qte"), Value = Config.autoQTE, Callback = function(v) Config.autoQTE = v end })

		local secRush = tabAuto:Section({ Title = T("sec_speedrun"), Opened = true })
		secRush:Toggle({
			Title = T("opt_auto_rush"),
			Value = Config.autoRoomRush,
			Callback = function(v)
				Config.autoRoomRush = v
				if not v and State.isAvoiding and not Config.avoidSkyZone then
					returnFromSafeZone(State.avoidSavedCF)
				end
			end,
		})
		secRush:Slider({
			Title = T("opt_rush_delay"),
			Step = 0.05,
			Value = { Min = 0.35, Max = 2.5, Default = Config.rushDelaySec },
			Callback = function(v) Config.rushDelaySec = v end,
		})
		secRush:Toggle({ Title = T("opt_rush_collect"), Value = Config.rushCollect, Callback = function(v) Config.rushCollect = v end })
		secRush:Toggle({ Title = T("opt_rush_safe"), Value = Config.rushSafeZone, Callback = function(v) Config.rushSafeZone = v end })
	end

	-- 4. MOVEMENT & WORLD
	local tabMove = Window:Tab({ Title = T("tab_move"), Icon = "gauge" })
	do
		local secM = tabMove:Section({ Title = T("sec_movement"), Opened = true })
		secM:Toggle({ Title = T("opt_walkspeed"), Value = Config.walkSpeedBoost, Callback = function(v) Config.walkSpeedBoost = v end })
		secM:Slider({
			Title = T("opt_walk_val"),
			Step = 1,
			Value = { Min = 16, Max = 50, Default = Config.walkSpeedVal },
			Callback = function(v) Config.walkSpeedVal = v end,
		})
		secM:Toggle({ Title = T("opt_swimspeed"), Value = Config.swimSpeedBoost, Callback = function(v) Config.swimSpeedBoost = v end })
		secM:Slider({
			Title = T("opt_swim_val"),
			Step = 2,
			Value = { Min = 18, Max = 110, Default = Config.swimSpeedVal },
			Callback = function(v) Config.swimSpeedVal = v end,
		})
		secM:Toggle({ Title = T("opt_noclip"), Value = Config.noClip, Callback = function(v) Config.noClip = v end })

		local secW = tabMove:Section({ Title = T("sec_world_hud"), Opened = true })
		secW:Toggle({ Title = T("opt_fullbright"), Value = Config.fullbright, Callback = function(v) setFullbright(v) end })
		secW:Toggle({
			Title = T("opt_radar_hud"),
			Value = Config.radarHud,
			Callback = function(v) Config.radarHud = v radarFrame.Visible = v end,
		})
	end

	-- 5. GUIDE
	local tabGuide = Window:Tab({ Title = T("tab_guide"), Icon = "book-open" })
	for _, topic in ipairs(GuideTopics) do
		tabGuide:Paragraph({
			Title = topic.title[CurrentLang] or topic.title.en,
			Desc = topic.body[CurrentLang] or topic.body.en,
		})
	end

	-- 6. SETTINGS
	local tabSet = Window:Tab({ Title = T("tab_settings"), Icon = "settings" })
	do
		local secApp = tabSet:Section({ Title = T("sec_appearance"), Opened = true })
		local langLabels = {}
		local curLangLbl = "English"
		for _, e in ipairs(LangChoices) do
			table.insert(langLabels, e.label)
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
				local kc = parseKeybindArg(v)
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
			table.insert(disp, lbl)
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
			for _, n in ipairs(l) do table.insert(d, (a == n) and (n .. " ★") or n) end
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
			Title = T("opt_scanner"),
			Icon = "terminal",
			Callback = function()
				scanWin.Visible = not scanWin.Visible
				if scanWin.Visible then runPressureScan() end
			end,
		})
		secTools:Button({
			Title = T("opt_resetui"),
			Icon = "rotate-ccw",
			Callback = function()
				for k, pos in pairs(defaultHudPos) do
					if managedHud[k] then managedHud[k].Position = pos end
				end
				saveHudLayout()
				notifyUser("Hadal Pressure", T("opt_resetui"), "check", 2.5)
			end,
		})
		secTools:Button({
			Title = T("opt_unload"),
			Icon = "power",
			Callback = function()
				if _G.__CsPressureCleanup then pcall(_G.__CsPressureCleanup) end
			end,
		})
	end

	-- 7. CREDITS
	local tabCred = Window:Tab({ Title = T("tab_credits"), Icon = "heart" })
	do
		tabCred:Paragraph({
			Title = T("cred_by") .. ": 9icon & dirol014",
			Desc = table.concat({ T("cred_l1"), T("cred_l2"), T("cred_l3"), "", T("cred_l4"), T("cred_l5") }, "\n"),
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

	pcall(function() tabEsp:Select() end)
	if not silent then
		local kl = Config.menuKey and Config.menuKey.Name or "RightShift"
		notifyUser("Hadal Pressure", T("wind_loaded") .. kl, "compass", 4)
	end
end

-- === CLEAN UNLOAD ===
_G.__CsPressureCleanup = function()
	State.unloaded = true
	Config.autoRoomRush = false
	Config.avoidSkyZone = false
	Config.autoHideLocker = false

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

	clearAllEsp()
	setGodMode(false)
	setEnemyImmunity(false)
	setInfOxygen(false)
	setFullbright(false)
	setInstantPrompts(false)

	local _, hrp = getRoot()
	setSafeStabilizer(hrp, false)
	if State.safePad and State.safePad.Parent then pcall(function() State.safePad:Destroy() end) end
	for p, orig in pairs(State.savedCollide) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
	end
	table.clear(State.savedCollide)

	local mc = resolveMainClient()
	if mc then
		mc.CantOverrideCFrame = false
		if State.origHooks.eyefest and mc.LocalEntities and mc.LocalEntities.List and mc.LocalEntities.List.Eyefestation then
			mc.LocalEntities.List.Eyefestation.new = State.origHooks.eyefest
		end
		if State.origHooks.eden and mc.LocalEdentree then mc.LocalEdentree.raycastEdentree = State.origHooks.eden end
		if State.origHooks.fish and mc.LocalFish then mc.LocalFish.AttackFunction = State.origHooks.fish end
		if State.origHooks.atmos and mc.AtmosphereManage then mc.AtmosphereManage.ChangeAtmosphere = State.origHooks.atmos end
	end

	for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
	table.clear(State.connections)
	if screenGui and screenGui.Parent then screenGui:Destroy() end
end

do
	local autoName = CfgSys.getAuto()
	if autoName and autoName ~= "" then
		CfgSys.load(autoName, true, nil)
	end
	rebuildWindUI(false)
end

print("[Hadal Pressure v1.0 | WindUI] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
