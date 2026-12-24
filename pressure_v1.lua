local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__CsPressureCleanup then
	pcall(ENV.__CsPressureCleanup)
end
if _G ~= ENV then
	if _G.__CsPressureCleanup then
		pcall(_G.__CsPressureCleanup)
		_G.__CsPressureCleanup = nil
	end
	_G.__CsPressureNcHandler = nil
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
local SoundService = game:GetService("SoundService")
local LogService = game:GetService("LogService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")

local GetAttribute = game.GetAttribute
local FindFirstChild = game.FindFirstChild
local IsA = game.IsA
local IsDescendantOf = game.IsDescendantOf

local GUI_NAME = "CsPressurePublicHud"
local PUBLIC_DIR = "CsPressurePublic"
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

local Events = ReplicatedStorage:FindFirstChild("Events")

local IGNORE_WS = {
	Camera = true, Terrain = true, GameplayFolder = true, AddTempStuffHere = true,
	EntrySubmarine = true, VisualWaypoints = true, VoxelParticles = true,
	CsPressureSafePad = true,
}

-- === RESOLVE MAINCLIENT + LAZY RE-HOOK ON RESPAWN/REVIVE (NEVER STAYS STUCK ON DEAD MAINCLIENT!) ===
local MainClient = nil
local MainClientMod = nil
local onMainClientResolved = nil
local function resolveMainClient(forceRefresh)
	if not forceRefresh and MainClient then
		-- If PlayerGui.Main was destroyed & recreated on respawn/revive, invalidate stale MainClient!
		if MainClientMod ~= nil and (not MainClientMod.Parent or not IsDescendantOf(MainClientMod, localPlayer)) then
			MainClient = nil
			MainClientMod = nil
		else
			if onMainClientResolved then onMainClientResolved(MainClient, false) end
			return MainClient
		end
	end
	if forceRefresh then
		MainClient = nil
		MainClientMod = nil
	end
	pcall(function()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local mainGui = pg and pg:FindFirstChild("Main")
		local cl = mainGui and mainGui:FindFirstChild("Client")
		local mod = cl and cl:FindFirstChild("MainClient")
		if mod and mod:IsA("ModuleScript") then
			MainClientMod = mod
			MainClient = require(mod)
		end
	end)
	if not MainClient and getrenv then
		pcall(function()
			local r = getrenv()
			MainClient = (r and r.MainClient) or _G.MainClient
		end)
	end
	if MainClient and onMainClientResolved then
		onMainClientResolved(MainClient, true)
	end
	return MainClient
end
resolveMainClient()

-- === CACHED INTERACT / DOOR / PUZZLE TAG SETS (ZERO REPEATED SCANS OR ALLOCATIONS!) ===
local InteractSet = {}
local DoorSet = {}
local PuzzleSet = {}
local function classifyInteractInst(inst)
	if not (inst and inst.Parent) then return false end
	local it = inst:GetAttribute("InteractionType")
	if it == nil then return false end
	if it == "BoardPuzzle" then
		PuzzleSet[inst] = true
	elseif it == "DoorBase" or it == "DoubleDoor" or it == "DoubleDoorSide" or it == "BigDoor" or it == "LargeRoundDoor" or it == "InnerLock"
		or (type(it) == "string" and (string.lower(it):find("door", 1, true) ~= nil or (string.lower(it):find("lock", 1, true) ~= nil and not string.lower(it):find("locker", 1, true)))) then
		DoorSet[inst] = true
	end
	return true
end
local function trackInteractInst(inst)
	if not inst then return end
	InteractSet[inst] = true
	if not classifyInteractInst(inst) then
		local c
		c = inst:GetAttributeChangedSignal("InteractionType"):Connect(function()
			if classifyInteractInst(inst) or not inst.Parent then
				if c then c:Disconnect() end
			end
		end)
	end
end
for _, inst in ipairs(CollectionService:GetTagged("Interact")) do
	trackInteractInst(inst)
end
local function getInteractList()
	local out = {}
	for inst in pairs(InteractSet) do
		if inst and inst.Parent then
			out[#out + 1] = inst
		else
			InteractSet[inst] = nil
		end
	end
	return out
end

local LOBBY_PLACE_ID = 12411473842
local function isInRun()
	local gf = Workspace:FindFirstChild("GameplayFolder")
	if gf and gf:FindFirstChild("Rooms") then
		return true
	end
	if game.PlaceId == 12552538292 then
		return true
	end
	if gf and game.PlaceId ~= LOBBY_PLACE_ID then
		return true
	end
	return false
end

local function isInLobby()
	return not isInRun()
end

-- === COLOR PALETTE FOR ESP ===
local EspPalette = {
	{ Key = "col_red", Col = Color3.fromRGB(255, 65, 65) },
	{ Key = "col_green", Col = Color3.fromRGB(80, 255, 145) },
	{ Key = "col_cyan", Col = Color3.fromRGB(70, 225, 255) },
	{ Key = "col_yellow", Col = Color3.fromRGB(255, 220, 65) },
	{ Key = "col_orange", Col = Color3.fromRGB(255, 135, 45) },
	{ Key = "col_pink", Col = Color3.fromRGB(255, 95, 215) },
	{ Key = "col_purple", Col = Color3.fromRGB(185, 125, 255) },
	{ Key = "col_white", Col = Color3.fromRGB(245, 245, 250) },
}

-- === ITEM IGNORE LIST OPTIONS (BLOCKS ESP + AUTO-LOOT + MANUAL 'E' PICKUP) ===
local ALL_LIGHTS_LABELS = {
	ru = "Все фонари и лампы (All Lights)",
	en = "All Lights (Flashlights / Lamps)",
	uk = "Усі ліхтарі та лампи (All Lights)",
}

local function isAllLightsKey(k)
	if type(k) ~= "string" then return false end
	return k == "All Lights (Все фонари/лампы)"
		or k == ALL_LIGHTS_LABELS.ru
		or k == ALL_LIGHTS_LABELS.en
		or k == ALL_LIGHTS_LABELS.uk
end

local IgnorableItemsBase = {
	"Flashlight",
	"Lantern",
	"FlashBeacon",
	"Gummylight",
	"Splorglight",
	"Blacklight",
	"HandCrankFlashlight",
	"WindupLight",
	"Necrobloxicon",
	"Defibrillator",
	"Medkit",
	"Bandage",
	"HealthBoost",
	"SPRINT",
	"NeoStyk",
	"Battery",
	"CodeBreacher",
	"NormalKeyCard",
	"RidgeKeyCard",
	"InnerKeyCard",
	"PasswordPaper",
	"ToyRemote",
	"BlueToyRemote",
	"DwellerChunk",
}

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

local function getIgnorableItemsList()
	local out = { ALL_LIGHTS_LABELS[CurrentLang] or ALL_LIGHTS_LABELS.en }
	for _, v in ipairs(IgnorableItemsBase) do
		table.insert(out, v)
	end
	return out
end

local LangData = {
	ru = {
		tab_visuals = "Визуал (ESP)",
		tab_safety = "Защита и Бог",
		tab_auto = "Автоматизация",
		tab_move = "Движение и Мир",
		tab_guide = "Гайд",
		tab_settings = "Настройки",
		tab_credits = "Авторы",

		sec_esp_lobby = "Лобби: Keychains / Keycharms (Ежедневные)",
		sec_esp_main = "Общие настройки ESP (Забег)",
		sec_esp_enemies = "Монстры, Кролики и Выход Босса",
		sec_esp_objects = "Двери, Генераторы, Ключи и Лут",
		sec_survival = "Неуязвимость и Иммунитет",
		sec_evasion = "Уклонение от монстров и A-200",
		sec_items_use = "Предметы, Медкиты и Шприцы",
		sec_autoloot = "Мгновенный Авто-сбор и Анти-подбор",
		sec_afk_bot = "АФК Бот (Полный Авто-фарм по кнопке)",
		sec_doors_qte = "Двери, Вентиляция, Турели и QTE",
		sec_movement = "Полёт (Fly), Скорость и Ноуклип",
		sec_world_audio = "Освещение, Звуки и Радар",
		sec_appearance = "Внешний вид и язык",
		sec_configs = "Сетапы (Конфиги)",
		sec_tools = "Диагностика, Консоль и Выход",

		opt_esp_master = "Включить ESP",
		opt_esp_fade = "Тускнеть вдали",
		opt_esp_nofade_imp = "Не тускнеть и не резать дальность: Ключи, Коды и Закр. двери",
		opt_esp_text_size = "Размер шрифта ESP (общий)",
		opt_esp_dot_size = "Размер точек ESP (общий, px)",
		opt_esp_keys_text = "Размер шрифта: Ключи, Коды и CodeBreacher",
		opt_esp_keys_dot = "Размер точек: Ключи, Коды и CodeBreacher (px)",
		opt_esp_doors_text = "Размер шрифта: Двери (Открытые и Закрытые)",
		opt_esp_doors_dot = "Размер точек: Двери (px)",
		opt_esp_res_text = "Размер шрифта: Материалы (Research $)",
		opt_esp_res_dot = "Размер точек: Материалы (Research $, px)",
		opt_esp_maxdist = "Макс. дальность (1000 = ∞)",
		sub_dot = "Точка",
		sub_name = "Название",
		sub_dist = "Метраж",
		sub_chams = "Контур (Highlight)",
		sub_color = "Цвет",

		esp_cat_monsters = "Монстры и Угрозы",
		esp_cat_bunnies = "Deep Sea Bunnies (Кролики)",
		esp_cat_bossexit = "Реальный выход Босса (Зелёный маяк)",
		esp_cat_generators = "Генераторы (Непочиненные)",
		esp_cat_keys = "Ключ-карты, Коды и Breacher",
		esp_cat_doors = "Дверь в след. комнату (Открытая — лети насквозь)",
		esp_cat_locked_doors = "Закрытая дверь (Нужен ключ / код / Breacher)",
		opt_esp_doors_side = "Двери • Показывать боковые / офисные двери",
		esp_cat_traps = "Фейк-двери и Ловушки",
		esp_cat_lockers = "Безопасные шкафы и Кровати",
		esp_cat_research = "Валюта (Research $)",
		esp_cat_documents = "Документы (Себастьяна / Лор)",
		esp_cat_items = "Предметы и Батарейки",
		esp_cat_gifts = "Подарки и Ивент (Gifts / Xmas)",
		esp_cat_keychains = "Keychains / Keycharms (Лобби ESP — работает сразу)",
		opt_lobby_all_pickups = "Также подсвечивать неизвестные находки (Prompt/Click) в лобби",
		opt_lobby_tp_keychain = "Телепорт к ближайшему Keychain / находке",
		opt_lobby_rescan = "Обновить скан лобби сейчас",
		lobby_not_in = "Эта кнопка работает только в Лобби.",
		lobby_kc_none = "Keychain / находки пока не найдены. Нажми SCAN NOW в Настройках и скинь лог!",
		lobby_kc_tp = "Телепорт выполнен к: ",
		lobby_kc_found = "Найдено в лобби: ",
		hud_mode = "РЕЖИМ",
		hud_keychains = "KEYCHAINS",
		hud_nearest = "БЛИЖАЙШИЙ",

		opt_godmode = "Режим Бога (God Mode)",
		opt_antivoid = "Анти-смерть при падении в бездну",
		opt_autoresist = "Авто-отпор (Призрак / Dozer / Паразиты)",
		opt_immunity = "Заморозка Статуй, Сквидлов и Двеллеров",
		opt_noturrets = "Анти-обнаружение от Турелей",
		opt_noeyefest = "Анти-Eyefestation (без притягивания)",
		opt_nosearch = "Анти-Searchlights (стелс от лучей)",
		opt_noimag = "Удалять Imaginary Friends (экран + звук + пульт)",
		opt_infoxygen = "Бесконечный кислород",

		opt_mon_alert = "Уведомления о монстрах",
		opt_autohide = "Авто-шкаф (A-200 или без сейв-зоны)",
		opt_a200_dist = "Дистанция входа в шкаф (студы)",
		opt_avoid_sky = "Небесная сейв-зона (от обычных рашеров)",
		opt_trigger_dist = "Дистанция сейв-зоны (студы)",
		opt_safe_height = "Высота сейв-зоны",
		opt_speedfly_guard = "Защита при флае: взлёт только на фронт-спавн (≤220м)",
		opt_front_spawn_dist = "Дистанция фронт-спавна при флае (студы)",
		opt_auto_fix_cam = "Авто-восстановление камеры и ходьбы (Wall Dweller / баги)",
		opt_fix_cam_btn = "Починить камеру и ходьбу сейчас (Fix Camera)",
		cam_fixed = "Камера и управление восстановлены.",
		opt_bypass_hotpotato = "Обход Hot Potato (скрытый присяд + обычная камера)",
		opt_bypass_restless = "Обход Restless Dreams (убрать весь туман, частицы и блюр)",
		opt_unstuck_btn = "Вернуться на пол комнаты (Unstuck)",

		opt_inst_med_syr = "Мгновенные Медкиты и Шприцы",
		opt_painless_syr = "Безболезненный Шприц (без урона 1–6 HP)",
		opt_give_item = "Подобрать предмет с карты",
		opt_give_btn = "Получить выбранный предмет",

		opt_inst_prompts = "Мгновенное нажатие (Hold = 0)",
		opt_auto_loot = "Авто-сбор лута (без переполнения стопок)",
		opt_loot_range = "Радиус авто-сбора (студы)",
		opt_loot_research = "Собирать весь Research ($5–$500 + Blueprint)",
		opt_loot_keys = "Собирать ключи и пароли (без дублей)",
		opt_loot_documents = "Собирать уникальные Документы (бесплатные)",
		opt_smart_flash = "Умная замена фонарика (только если заряд выше)",
		opt_item_blacklist = "Анти-подбор и скрытие ESP (блок даже на E)",

		opt_auto_doors = "Мгновенное открытие дверей, замков и карт",
		opt_auto_switches = "Авто-нажатие рубильников турелей, вентиляции и кранов",
		opt_auto_qte = "Авто-решение всех QTE и генераторов",
		opt_auto_pipes = "Авто-решение головоломок с трубами (1→1 и 1→4 выхода)",
		opt_solve_pipes_btn = "Решить трубы рядом сейчас",
		opt_afk_bot = "Запустить АФК-фарм бота (ON / OFF)",
		opt_bot_key = "Клавиша старта/стопа АФК-бота",
		opt_bot_autosetup = "Авто-включать защиту при старте (Бог + Сейв-зона + Анти-монстры)",
		opt_bot_autostart = "Авто-старт бота при входе в забег (для Auto-Execute цикла)",
		opt_bot_loot_res = "Собирать материалы (Research $)",
		opt_bot_min_res = "Мин. Research для сбора ($)",
		opt_bot_loot_docs = "Собирать Документы (бесплатные)",
		opt_bot_loot_cb = "Собирать CodeBreacher (до 3 шт.)",
		opt_bot_delay = "Задержка сбора (мс — ниже = быстрее)",
		opt_bot_room_delay = "Пауза спавна новой комнаты (мс — от пропажи ключей)",
		opt_bot_stuck = "Таймаут застревания (сек -> суицид/рестарт)",
		opt_bot_stop_door = "Лимит комнат (0 = ∞ / кэшаут на комнате #N)",
		opt_bot_autosuicide = "Авто-суицид при застревании (забрать валюту)",
		opt_bot_autorestart = "Авто-перезапуск после смерти (PlayAgain)",
		opt_bot_cashout_btn = "Кэшаут сейчас (Суицид -> Выдача валюты -> PlayAgain)",
		bot_started = "АФК Бот запущен! Нажми клавишу снова для остановки.",
		bot_stopped = "АФК Бот остановлен.",
		opt_auto_skip_start = "Авто-скип стартового магазина и двери (PreRoundShop + Подлодка)",
		opt_skip_cutscenes = "Авто-скип катсцен боссов (Abomination / Searchlights / Подлодка)",
		opt_skip_cutscene_btn = "Скипнуть катсцену / разлочить камеру сейчас",

		opt_fly = "Полёт (Fly — WASD + Space / Ctrl)",
		opt_fly_key = "Клавиша быстрого полёта",
		opt_fly_speed = "Скорость полёта",
		opt_fly_flat = "Плоский WASD в полёте (высота только Space / Ctrl)",
		opt_walkspeed = "Ускорение ходьбы",
		opt_walk_val = "Скорость ходьбы",
		opt_crouchspeed = "Ускорение в присяде",
		opt_crouch_val = "Скорость в присяде",
		opt_swimspeed = "Ускорение плавания",
		opt_swim_val = "Скорость плавания",
		opt_noclip = "Ноуклип (сквозь стены)",
		opt_third_person = "Вид от 3-го лица (Third Person)",
		opt_third_person_dist = "Дистанция камеры 3-го лица (студы)",

		opt_fullbright = "Полная яркость + Без тумана",
		opt_mute_music = "Убрать музыку и эмбиент игры",
		opt_mute_loot_sfx = "Глушить звуки подбора (Research, карты, NeoStyk, лут)",
		opt_mute_imag_sfx = "Глушить звуки Imaginary Friends (друзей)",
		opt_mute_all_nomon = "Убрать ВСЕ звуки игры (оставить только монстров)",
		opt_radar_hud = "HUD Радар (Комната / Угроза / Шкаф)",
		opt_mon_audio_boost = "Усиление и дальность звуков нод-монстров",
		opt_mon_vol_pct = "Громкость звуков монстров (%)",
		opt_mon_hear_dist = "Дальность слышимости монстров (студы)",
		opt_mon_alert_beep = "Звуковой сигнал (2D) при спавне монстра",
		opt_mon_alert_snd = "Звук сигнала тревоги",
		opt_mon_alert_vol = "Громкость сигнала тревоги (%)",

		opt_language = "Язык интерфейса",
		opt_theme = "Тема оформления",
		opt_menukey = "Клавиша меню",
		opt_scanner = "Встроенный LIVE-сканер действий",
		opt_devconsole = "Открыть консоль Roblox (без F9)",
		opt_resetui = "Сбросить позиции окон",
		opt_unload = "Выгрузить скрипт",

		cfg_title = "СЕТАПЫ (КОНФИГИ)",
		cfg_placeholder = "Имя сетапа...",
		cfg_select = "Выбрать сетап",
		cfg_save = "Сохранить",
		cfg_load = "Загрузить",
		cfg_autoload = "Переключить автозагрузку (★)",
		cfg_copy = "Копировать JSON",
		cfg_import_ph = "Вставь JSON сетапа (или оставь пустым -> из буфера)...",
		cfg_import = "Импорт JSON (применить и сохранить)",
		cfg_imported = "JSON сетап импортирован: ",
		sec_cfg_danger = "Опасная зона (Удаление / Бэкап сетапа)",
		cfg_del = "Удалить выбранный сетап (2 клика)",
		cfg_del_confirm = "Точно удалить «%s»? Нажми ещё раз в течение 4 сек!",
		cfg_restore_last = "Восстановить последний удалённый сетап",
		cfg_restored = "Восстановлено из бэкапа: ",
		cfg_no_backup = "Нет сохранённого бэкапа удалённого сетапа",
		cfg_copied = "Конфиг скопирован в буфер!",
		cfg_empty = "Пока нет сохранённых сетапов",
		cfg_nofs = "Экзекутор не поддерживает файлы",
		cfg_saved = "Сохранено: ",
		cfg_loaded = "Загружено: ",
		cfg_deleted = "Удалено: ",
		cfg_auto_on = "Автозагрузка: ",
		cfg_auto_off = "Автозагрузка снята",

		col_red = "Красный",
		col_green = "Зелёный",
		col_cyan = "Голубой",
		col_yellow = "Жёлтый",
		col_orange = "Оранжевый",
		col_pink = "Розовый",
		col_purple = "Фиолетовый",
		col_white = "Белый",

		lbl_none = "Нет",
		wind_loaded = "Hadal Pressure v4.7.9 загружен! Меню: ",
		hud_room = "КОМНАТА",
		hud_monster = "УГРОЗА",
		hud_locker = "ШКАФ",
		hud_safe = "Чисто",
		hud_lobby = "ЛОББИ",
		alert_mon = "ВНИМАНИЕ: МОНСТР!",
		unstuck_ok = "Возврат на безопасный пол выполнен.",
		void_rescued = "Анти-смерть: возврат из бездны!",

		cred_by = "Разработчик",
		cred_l1 = "Скрипт создан с нуля разработчиком 9icon.",
		cred_l2 = "Сделано для комфортного прохождения и анти-смерти в Pressure.",
		cred_l3 = "Буду рад вашим отзывам и баг-репортам в Telegram!",
		cred_l4 = "Спасибо dirol014 за поддержку и то, что ты рядом!",
		cred_copy_tg = "Скопировать Telegram (@mi_sonik)",
		cred_copied = "Скопировано: ",
	},

	en = {
		tab_visuals = "Visuals (ESP)",
		tab_safety = "Safety & God",
		tab_auto = "Automation",
		tab_move = "Movement & World",
		tab_guide = "Guide",
		tab_settings = "Settings",
		tab_credits = "Credits",

		sec_esp_lobby = "Lobby: Keychains / Keycharms (Daily)",
		sec_esp_main = "Master ESP Controls (In-Run)",
		sec_esp_enemies = "Monsters, Bunnies & Boss Exit",
		sec_esp_objects = "Doors, Generators, Keys & Loot",
		sec_survival = "Survival & Immunities",
		sec_evasion = "Monster Evasion & A-200",
		sec_items_use = "Items, Medkits & Syringes",
		sec_autoloot = "Instant Auto-Loot & Hard Ignore",
		sec_afk_bot = "AFK Bot (Full One-Key Auto-Farm)",
		sec_doors_qte = "Doors, Vents, Turrets & QTEs",
		sec_movement = "Fly, Speed & NoClip",
		sec_world_audio = "Lighting, Audio & Radar",
		sec_appearance = "Appearance & Language",
		sec_configs = "Configs (Setups)",
		sec_tools = "Diagnostics, Console & Exit",

		opt_esp_master = "Enable ESP",
		opt_esp_fade = "Fade When Far",
		opt_esp_nofade_imp = "Keep Keys, Codes & Locked Doors Full Bright + Infinite Range",
		opt_esp_text_size = "Global ESP Font Size",
		opt_esp_dot_size = "Global ESP Dot Size (px)",
		opt_esp_keys_text = "Keys / Codes / CodeBreacher Font Size",
		opt_esp_keys_dot = "Keys / Codes / CodeBreacher Dot Size (px)",
		opt_esp_doors_text = "Doors (Open & Locked) Font Size",
		opt_esp_doors_dot = "Doors Dot Size (px)",
		opt_esp_res_text = "Research ($) Font Size",
		opt_esp_res_dot = "Research ($) Dot Size (px)",
		opt_esp_maxdist = "Max Distance (1000 = ∞)",
		sub_dot = "Dot",
		sub_name = "Name",
		sub_dist = "Distance",
		sub_chams = "Glow (Highlight)",
		sub_color = "Color",

		esp_cat_monsters = "Monsters & Threats",
		esp_cat_bunnies = "Deep Sea Bunnies",
		esp_cat_bossexit = "Boss Real Exit (Green Beacon)",
		esp_cat_generators = "Generators (Unrepaired)",
		esp_cat_keys = "Keycards, Codes & Breachers",
		esp_cat_doors = "Next-Room Door (Open — Fly Straight Through)",
		esp_cat_locked_doors = "Locked Door (Needs Key / Code / Breacher)",
		opt_esp_doors_side = "Doors • Also Show Side / Staff Doors",
		esp_cat_traps = "Fake Doors & Traps",
		esp_cat_lockers = "Safe Lockers & Beds",
		esp_cat_research = "Currency (Research $)",
		esp_cat_documents = "Documents (Lore / Unique)",
		esp_cat_items = "Items & Batteries",
		esp_cat_gifts = "Christmas Gifts & Event Loot",
		esp_cat_keychains = "Keychains / Keycharms (Lobby ESP — Active Immediately)",
		opt_lobby_all_pickups = "Also Highlight Unknown Collectible Prompts/Clicks in Lobby",
		opt_lobby_tp_keychain = "Teleport to Nearest Keychain / Collectible",
		opt_lobby_rescan = "Force Rescan Lobby Now",
		lobby_not_in = "This button only works in the Lobby.",
		lobby_kc_none = "No Keychains / collectibles found yet. Run SCAN NOW in Settings to inspect!",
		lobby_kc_tp = "Teleported to: ",
		lobby_kc_found = "Found in Lobby: ",
		hud_mode = "MODE",
		hud_keychains = "KEYCHAINS",
		hud_nearest = "NEAREST",

		opt_godmode = "God Mode",
		opt_antivoid = "Anti-Void / Fall Rescue",
		opt_autoresist = "Auto Resist (Ghost / Dozer / Parasites)",
		opt_immunity = "Freeze Statues, Squiddles & Dwellers",
		opt_noturrets = "Turret Anti-Detection",
		opt_noeyefest = "No Eyefestation (Block Gaze Pull)",
		opt_nosearch = "No Searchlights (Beam Stealth)",
		opt_noimag = "Remove Imaginary Friends (Visual + Audio + Remote)",
		opt_infoxygen = "Infinite Oxygen",

		opt_mon_alert = "Monster Spawn Alerts",
		opt_autohide = "Auto Locker Hide (A-200 or No Sky Zone)",
		opt_a200_dist = "Locker Trigger Distance (studs)",
		opt_avoid_sky = "Sky Safe Zone (Standard Rushers)",
		opt_trigger_dist = "Safe Zone Trigger Distance",
		opt_safe_height = "Safe Zone Height",
		opt_speedfly_guard = "Fly Guard: Lift ONLY on Front-Spawn (≤220 studs)",
		opt_front_spawn_dist = "Fly Front-Spawn Distance (studs)",
		opt_auto_fix_cam = "Auto Camera & Movement Recovery (Wall Dweller / Grab Fix)",
		opt_fix_cam_btn = "Fix Camera & Movement Now",
		cam_fixed = "Camera & movement restored.",
		opt_bypass_hotpotato = "Bypass Hot Potato (Virtual Crouch + Standing Camera)",
		opt_bypass_restless = "Bypass Restless Dreams (Remove All Fog, Particles & Blur)",
		opt_unstuck_btn = "Return to Room Floor (Unstuck)",

		opt_inst_med_syr = "Instant Medkits & Syringes",
		opt_painless_syr = "Painless Syringe (No 1–6 HP Self-Damage)",
		opt_give_item = "Grab / Pull Item From Map",
		opt_give_btn = "Get Selected Item",

		opt_inst_prompts = "Instant Prompts (Hold = 0)",
		opt_auto_loot = "Auto-Loot (Stack & Duplicate Safe)",
		opt_loot_range = "Auto-Loot Radius (studs)",
		opt_loot_research = "Collect All Research ($5–$500 + Blueprint)",
		opt_loot_keys = "Collect Keys & Passwords (No Dupes)",
		opt_loot_documents = "Collect Unique Documents (Free Lore)",
		opt_smart_flash = "Smart Flashlight Upgrade (Only Higher %)",
		opt_item_blacklist = "Hard Ignore (Hide ESP + Block Even on E)",

		opt_auto_doors = "Instant Open Doors, Locks & Keycards",
		opt_auto_switches = "Auto Flip Turret Controls, Vents & Valves",
		opt_auto_qte = "Auto-Solve All QTEs & Generators",
		opt_auto_pipes = "Auto-Solve Pipe Puzzles (1→1 & Multi-Exit Boards)",
		opt_solve_pipes_btn = "Solve Nearby Pipe Board Now",
		opt_afk_bot = "Run AFK Auto-Farm Bot (ON / OFF)",
		opt_bot_key = "AFK Bot Start/Stop Hotkey",
		opt_bot_autosetup = "Auto-Enable Protections on Start (God + SkyZone + Anti-Monsters)",
		opt_bot_autostart = "Auto-Start Bot on Run Join (For Infinite Auto-Execute Loop)",
		opt_bot_loot_res = "Collect Research ($)",
		opt_bot_min_res = "Min Research Value to Collect ($)",
		opt_bot_loot_docs = "Collect Free Documents",
		opt_bot_loot_cb = "Collect CodeBreachers (up to 3)",
		opt_bot_delay = "Loot Pickup Delay (ms — lower = faster)",
		opt_bot_room_delay = "New Room Spawn Wait (ms — prevents missing keycards)",
		opt_bot_stuck = "Stuck Watchdog Timeout (sec -> cashout/restart)",
		opt_bot_stop_door = "Target Room Limit (0 = ∞ / cashout at Room #N)",
		opt_bot_autosuicide = "Auto-Suicide When Stuck (Cash Out Kroner)",
		opt_bot_autorestart = "Auto-Restart After Death (PlayAgain)",
		opt_bot_cashout_btn = "Cash Out Now (Clean Suicide -> Payout -> PlayAgain)",
		bot_started = "AFK Bot started! Press hotkey again to stop.",
		bot_stopped = "AFK Bot stopped.",
		opt_auto_skip_start = "Auto-Skip Pre-Round Shop & Start Gate (Instant Start)",
		opt_skip_cutscenes = "Auto-Skip Boss Cutscenes (Abomination / Searchlights / Sub)",
		opt_skip_cutscene_btn = "Skip Cutscene / Unlock Camera Now",

		opt_fly = "Fly (WASD + Space / Ctrl)",
		opt_fly_key = "Quick Fly Toggle Key",
		opt_fly_speed = "Fly Speed",
		opt_fly_flat = "Horizontal-Only WASD Fly (Space / Ctrl for Height)",
		opt_walkspeed = "WalkSpeed Boost",
		opt_walk_val = "WalkSpeed",
		opt_crouchspeed = "Crouch Speed Boost",
		opt_crouch_val = "Crouch Speed",
		opt_swimspeed = "Swim Speed Boost",
		opt_swim_val = "Swim Speed",
		opt_noclip = "NoClip (Through Walls)",
		opt_third_person = "Third-Person Camera",
		opt_third_person_dist = "Third-Person Distance (studs)",

		opt_fullbright = "Fullbright + No Fog",
		opt_mute_music = "Mute Game Music & Ambience",
		opt_mute_loot_sfx = "Mute Pickup Sounds (Research, Cards, NeoStyk, Loot)",
		opt_mute_imag_sfx = "Mute Imaginary Friends Sounds",
		opt_mute_all_nomon = "Mute ALL Game Audio (Keep Only Monsters)",
		opt_radar_hud = "HUD Radar (Room / Threat / Locker)",
		opt_mon_audio_boost = "Boost Node Monster Volume & Hear Range",
		opt_mon_vol_pct = "Node Monster Sound Volume (%)",
		opt_mon_hear_dist = "Monster Hearing Distance (studs)",
		opt_mon_alert_beep = "2D Audio Alert Ping on Monster Spawn",
		opt_mon_alert_snd = "Alert Sound Style",
		opt_mon_alert_vol = "Alert Ping Volume (%)",

		opt_language = "Interface Language",
		opt_theme = "UI Theme",
		opt_menukey = "Menu Hotkey",
		opt_scanner = "Built-in LIVE Action Scanner",
		opt_devconsole = "Open Roblox DevConsole (No F9 Needed)",
		opt_resetui = "Reset HUD Positions",
		opt_unload = "Unload Script",

		cfg_title = "CONFIGS (SETUPS)",
		cfg_placeholder = "Setup name...",
		cfg_select = "Select Setup",
		cfg_save = "Save",
		cfg_load = "Load",
		cfg_autoload = "Toggle Auto-Load (★)",
		cfg_copy = "Copy JSON",
		cfg_import_ph = "Paste setup JSON here (or leave blank -> from clipboard)...",
		cfg_import = "Import JSON (Apply & Save)",
		cfg_imported = "JSON setup imported: ",
		sec_cfg_danger = "Danger Zone (Delete / Restore Backup)",
		cfg_del = "Delete Selected Setup (2 Clicks)",
		cfg_del_confirm = "Delete '%s'? Click Delete again within 4s to confirm!",
		cfg_restore_last = "Restore Last Deleted Setup",
		cfg_restored = "Restored from backup: ",
		cfg_no_backup = "No deleted setup backup found",
		cfg_copied = "Config copied to clipboard!",
		cfg_empty = "No saved setups yet",
		cfg_nofs = "Executor does not support file saving",
		cfg_saved = "Saved: ",
		cfg_loaded = "Loaded: ",
		cfg_deleted = "Deleted: ",
		cfg_auto_on = "Auto-load: ",
		cfg_auto_off = "Auto-load cleared",

		col_red = "Red",
		col_green = "Green",
		col_cyan = "Cyan",
		col_yellow = "Yellow",
		col_orange = "Orange",
		col_pink = "Pink",
		col_purple = "Purple",
		col_white = "White",

		lbl_none = "None",
		wind_loaded = "Hadal Pressure v4.7.9 loaded! Menu: ",
		hud_room = "ROOM",
		hud_monster = "THREAT",
		hud_locker = "LOCKER",
		hud_safe = "Clear",
		hud_lobby = "LOBBY",
		alert_mon = "MONSTER ALERT!",
		unstuck_ok = "Returned safely to room floor.",
		void_rescued = "Anti-Void: rescued back to floor!",

		cred_by = "Developer",
		cred_l1 = "Built from scratch by 9icon.",
		cred_l2 = "Designed for smooth runs and anti-void safety in Pressure.",
		cred_l3 = "Feedback and bug reports are always welcome on Telegram!",
		cred_l4 = "Thanks to dirol014 for the support and being there!",
		cred_copy_tg = "Copy Telegram (@mi_sonik)",
		cred_copied = "Copied: ",
	},

	uk = {
		tab_visuals = "Візуал (ESP)",
		tab_safety = "Захист і Бог",
		tab_auto = "Автоматизація",
		tab_move = "Рух і Світ",
		tab_guide = "Гайд",
		tab_settings = "Налаштування",
		tab_credits = "Автори",

		sec_esp_lobby = "Лобі: Keychains / Keycharms (Щоденні)",
		sec_esp_main = "Загальні налаштування ESP (Забіг)",
		sec_esp_enemies = "Монстри, Кролики та Вихід Боса",
		sec_esp_objects = "Двері, Генератори, Ключі та Лут",
		sec_survival = "Невразливість та Імунітет",
		sec_evasion = "Ухилення від монстрів і A-200",
		sec_items_use = "Предмети, Медкіти та Шприци",
		sec_autoloot = "Миттєвий Авто-збір і Анти-підбір",
		sec_afk_bot = "АФК Бот (Повний Авто-фарм по кнопці)",
		sec_doors_qte = "Двері, Вентиляція, Турелі та QTE",
		sec_movement = "Політ (Fly), Швидкість і Ноукліп",
		sec_world_audio = "Освітлення, Звуки та Радар",
		sec_appearance = "Вигляд і мова",
		sec_configs = "Сетапи (Конфіги)",
		sec_tools = "Діагностика, Консоль і Вихід",

		opt_esp_master = "Увімкнути ESP",
		opt_esp_fade = "Тьмяніти вдалині",
		opt_esp_nofade_imp = "Не тьмяніти й без ліміту дальності: Ключі, Коди та Закр. двері",
		opt_esp_text_size = "Розмір шрифту ESP (загальний)",
		opt_esp_dot_size = "Розмір крапок ESP (загальний, px)",
		opt_esp_keys_text = "Розмір шрифту: Ключі, Коди та CodeBreacher",
		opt_esp_keys_dot = "Розмір крапок: Ключі, Коди та CodeBreacher (px)",
		opt_esp_doors_text = "Розмір шрифту: Двері (Відкриті й Закриті)",
		opt_esp_doors_dot = "Розмір крапок: Двері (px)",
		opt_esp_res_text = "Розмір шрифту: Матеріали (Research $)",
		opt_esp_res_dot = "Розмір крапок: Матеріали (Research $, px)",
		opt_esp_maxdist = "Макс. дальність (1000 = ∞)",
		sub_dot = "Крапка",
		sub_name = "Назва",
		sub_dist = "Метраж",
		sub_chams = "Контур (Highlight)",
		sub_color = "Колір",

		esp_cat_monsters = "Монстри та Загрози",
		esp_cat_bunnies = "Deep Sea Bunnies (Кролики)",
		esp_cat_bossexit = "Реальний вихід Боса (Зелений маяк)",
		esp_cat_generators = "Генератори (Неполагоджені)",
		esp_cat_keys = "Ключ-карти, Коди та Breacher",
		esp_cat_doors = "Двері в наст. кімнату (Відкриті)",
		esp_cat_locked_doors = "Закриті двері (Потрібен ключ / код / Breacher)",
		opt_esp_doors_side = "Двері • Показувати бокові / офісні двері",
		esp_cat_traps = "Фейк-двері та Пастки",
		esp_cat_lockers = "Безпечні шафи та Ліжка",
		esp_cat_research = "Валюта (Research $)",
		esp_cat_documents = "Документи (Лор / Унікальні)",
		esp_cat_items = "Предмети та Батарейки",
		esp_cat_gifts = "Подарунки та Івент (Gifts / Xmas)",
		esp_cat_keychains = "Keychains / Keycharms (Лобі ESP — працює одразу)",
		opt_lobby_all_pickups = "Також підсвічувати невідомі знахідки (Prompt/Click) у лобі",
		opt_lobby_tp_keychain = "Телепорт до найближчого Keychain / знахідки",
		opt_lobby_rescan = "Оновити скан лобі зараз",
		lobby_not_in = "Ця кнопка працює лише в Лобі.",
		lobby_kc_none = "Keychain / знахідки поки не знайдені. Натисни SCAN NOW в Налаштуваннях!",
		lobby_kc_tp = "Телепорт виконано до: ",
		lobby_kc_found = "Знайдено в лобі: ",
		hud_mode = "РЕЖИМ",
		hud_keychains = "KEYCHAINS",
		hud_nearest = "НАЙБЛИЖЧИЙ",

		opt_godmode = "Режим Бога (God Mode)",
		opt_antivoid = "Анти-смерть при падінні в безодню",
		opt_autoresist = "Авто-відсіч (Привид / Dozer / Паразити)",
		opt_immunity = "Заморозка Статуй, Сквідлів і Двеллерів",
		opt_noturrets = "Анти-виявлення від Турелей",
		opt_noeyefest = "Анти-Eyefestation (без притягування)",
		opt_nosearch = "Анти-Searchlights (стелс від променів)",
		opt_noimag = "Видаляти Imaginary Friends (екран + звук + пульт)",
		opt_infoxygen = "Нескінченний кисень",

		opt_mon_alert = "Сповіщення про монстрів",
		opt_autohide = "Авто-шафа (A-200 або без сейв-зони)",
		opt_a200_dist = "Дистанція входу в шафу (студи)",
		opt_avoid_sky = "Небесна сейв-зона (від звичайних рашерів)",
		opt_trigger_dist = "Дистанція сейв-зони (студи)",
		opt_safe_height = "Висота сейв-зони",
		opt_speedfly_guard = "Захист при флаї: зліт лише на фронт-спавн (≤220м)",
		opt_front_spawn_dist = "Дистанція фронт-спавну при флаї (студи)",
		opt_auto_fix_cam = "Авто-відновлення камери й ходьби (Wall Dweller / баги)",
		opt_fix_cam_btn = "Полагодити камеру і ходьбу зараз (Fix Camera)",
		cam_fixed = "Камеру та керування відновлено.",
		opt_bypass_hotpotato = "Обхід Hot Potato (прихований присід + звичайна камера)",
		opt_bypass_restless = "Обхід Restless Dreams (прибрати весь туман, частинки й блюр)",
		opt_unstuck_btn = "Повернутися на підлогу кімнати (Unstuck)",

		opt_inst_med_syr = "Миттєві Медкіти та Шприци",
		opt_painless_syr = "Безболісний Шприц (без шкоди 1–6 HP)",
		opt_give_item = "Підібрати предмет з мапи",
		opt_give_btn = "Отримати обраний предмет",

		opt_inst_prompts = "Миттєве натискання (Hold = 0)",
		opt_auto_loot = "Авто-збір луту (без переповнення стопок)",
		opt_loot_range = "Радіус авто-збору (студи)",
		opt_loot_research = "Збирати весь Research ($5–$500 + Blueprint)",
		opt_loot_keys = "Збирати ключі та паролі (без дублів)",
		opt_loot_documents = "Збирати унікальні Документи (безкоштовні)",
		opt_smart_flash = "Розумна заміна ліхтарика (тільки якщо заряд вищий)",
		opt_item_blacklist = "Анти-підбір і приховування ESP (блок навіть на E)",

		opt_auto_doors = "Миттєве відкриття дверей, замків і карт",
		opt_auto_switches = "Авто-натискання рубильників турелей, вентиляції та кранів",
		opt_auto_qte = "Авто-рішення всіх QTE і генераторів",
		opt_auto_pipes = "Авто-рішення головоломок із трубами (1→1 і 1→4 виходи)",
		opt_solve_pipes_btn = "Вирішити труби поруч зараз",
		opt_afk_bot = "Запустити АФК-фарм бота (ON / OFF)",
		opt_bot_key = "Клавіша старту/стопу АФК-бота",
		opt_bot_autosetup = "Авто-вмикати захист при старті (Бог + Сейв-зона + Анти-монстри)",
		opt_bot_autostart = "Авто-старт бота при вході в забіг (для Auto-Execute циклу)",
		opt_bot_loot_res = "Збирати матеріали (Research $)",
		opt_bot_min_res = "Мін. Research для збору ($)",
		opt_bot_loot_docs = "Збирати Документи (безкоштовні)",
		opt_bot_loot_cb = "Збирати CodeBreacher (до 3 шт.)",
		opt_bot_delay = "Затримка збору (мс — нижче = швидше)",
		opt_bot_room_delay = "Пауза спавну нової кімнати (мс — від зникнення ключів)",
		opt_bot_stuck = "Таймаут застрягання (сек -> суїцид/рестарт)",
		opt_bot_stop_door = "Ліміт кімнат (0 = ∞ / кешаут на кімнаті #N)",
		opt_bot_autosuicide = "Авто-суїцид при застряганні (забрати валюту)",
		opt_bot_autorestart = "Авто-перезапуск після смерті (PlayAgain)",
		opt_bot_cashout_btn = "Кешаут зараз (Суїцид -> Видача валюти -> PlayAgain)",
		bot_started = "АФК Бот запущено! Натисни клавішу знову для зупинки.",
		bot_stopped = "АФК Бот зупинено.",
		opt_auto_skip_start = "Авто-скіп стартового магазину та дверей (PreRoundShop + Субмарина)",
		opt_skip_cutscenes = "Авто-скіп катсцен босів (Abomination / Searchlights / Субмарина)",
		opt_skip_cutscene_btn = "Скіпнути катсцену / розлочити камеру зараз",

		opt_fly = "Політ (Fly — WASD + Space / Ctrl)",
		opt_fly_key = "Клавіша швидкого польоту",
		opt_fly_speed = "Швидкість польоту",
		opt_fly_flat = "Плоский WASD у польоті (висота лише Space / Ctrl)",
		opt_walkspeed = "Прискорення ходьби",
		opt_walk_val = "Швидкість ходьби",
		opt_crouchspeed = "Прискорення в присяді",
		opt_crouch_val = "Швидкість у присяді",
		opt_swimspeed = "Прискорення плавання",
		opt_swim_val = "Швидкість плавання",
		opt_noclip = "Ноукліп (крізь стіни)",
		opt_third_person = "Вигляд від 3-ї особи (Third Person)",
		opt_third_person_dist = "Дистанція камери 3-ї особи (студи)",

		opt_fullbright = "Повна яскравість + Без тумана",
		opt_mute_music = "Прибрати музику та ембієнт гри",
		opt_mute_loot_sfx = "Глушити звуки підбору (Research, карти, NeoStyk, лут)",
		opt_mute_imag_sfx = "Глушити звуки Imaginary Friends (друзів)",
		opt_mute_all_nomon = "Прибрати ВСІ звуки гри (залишити лише монстрів)",
		opt_radar_hud = "HUD Радар (Кімната / Загроза / Шкаф)",
		opt_mon_audio_boost = "Підсилення і дальність звуків нод-монстрів",
		opt_mon_vol_pct = "Гучність звуків монстрів (%)",
		opt_mon_hear_dist = "Дальність чутності монстрів (студи)",
		opt_mon_alert_beep = "Звуковий сигнал (2D) при спавні монстра",
		opt_mon_alert_snd = "Звук сигналу тривоги",
		opt_mon_alert_vol = "Гучність сигналу тривоги (%)",

		opt_language = "Мова інтерфейсу",
		opt_theme = "Тема оформлення",
		opt_menukey = "Клавіша меню",
		opt_scanner = "Вбудований LIVE-сканер дій",
		opt_devconsole = "Відкрити консоль Roblox (без F9)",
		opt_resetui = "Скинути позиції вікон",
		opt_unload = "Вивантажити скрипт",

		cfg_title = "СЕТАПИ (КОНФІГИ)",
		cfg_placeholder = "Назва сетапу...",
		cfg_select = "Обрати сетап",
		cfg_save = "Зберегти",
		cfg_load = "Завантажити",
		cfg_autoload = "Автозавантаження (★)",
		cfg_copy = "Копіювати JSON",
		cfg_import_ph = "Встав JSON сетапу сюди (або порожньо -> з буфера)...",
		cfg_import = "Імпорт JSON (застосувати й зберегти)",
		cfg_imported = "JSON сетап імпортовано: ",
		sec_cfg_danger = "Небезпечна зона (Видалення / Бекап сетапу)",
		cfg_del = "Видалити обраний сетап (2 кліки)",
		cfg_del_confirm = "Точно видалити «%s»? Натисни ще раз протягом 4 сек!",
		cfg_restore_last = "Відновити останній видалений сетап",
		cfg_restored = "Відновлено з бекапу: ",
		cfg_no_backup = "Немає збереженого бекапу видаленого сетапу",
		cfg_copied = "Конфіг скопійовано в буфер!",
		cfg_empty = "Поки немає збережених сетапів",
		cfg_nofs = "Екзекутор не підтримує файли",
		cfg_saved = "Збережено: ",
		cfg_loaded = "Завантажено: ",
		cfg_deleted = "Видалено: ",
		cfg_auto_on = "Автозавантаження: ",
		cfg_auto_off = "Автозавантаження знято",

		col_red = "Червоний",
		col_green = "Зелений",
		col_cyan = "Блакитний",
		col_yellow = "Жовтий",
		col_orange = "Помаранчевий",
		col_pink = "Рожевий",
		col_purple = "Фіолетовый",
		col_white = "Білий",

		lbl_none = "Нічого",
		wind_loaded = "Hadal Pressure v4.7.9 завантажено! Меню: ",
		hud_room = "КІМНАТА",
		hud_monster = "ЗАГРОЗА",
		hud_locker = "ШАФА",
		hud_safe = "Чисто",
		hud_lobby = "ЛОБІ",
		alert_mon = "УВАГА: МОНСТР!",
		unstuck_ok = "Повернення на безпечну підлогу виконано.",
		void_rescued = "Анти-смерть: повернення з безодні!",

		cred_by = "Розробник",
		cred_l1 = "Скрипт створено з нуля розробником 9icon.",
		cred_l2 = "Зроблено для комфортного проходження та анти-смерті в Pressure.",
		cred_l3 = "Буду радий вашим відгукам і баг-репортам у Telegram!",
		cred_l4 = "Дякую dirol014 за підтримку і те, що ти поруч!",
		cred_copy_tg = "Скопіювати Telegram (@mi_sonik)",
		cred_copied = "Скопійовано: ",
	},
}

local GuideTopics = {
	{
		id = "g_quickstart",
		title = {
			ru = "1. Быстрый старт и рекомендуемые пресеты",
			en = "1. Quick Start & Recommended Presets",
			uk = "1. Швидкий старт і рекомендовані пресети",
		},
		body = {
			ru = "• Меню открывается и закрывается клавишей RightShift (можно сменить в Настройках) или кнопкой «Hadal Pressure» сверху.\n• Пока меню открыто, курсор автоматически разблокирован; как только меню закрывается — камера снова управляется мышью.\n• Пресет «Чистая основа / своя музыка»: включи «Включить ESP» (оставь Ключи, Документы, Двери, Монстры и Кролики) + «Удалять Imaginary Friends» + «Убрать музыку и эмбиент игры» (или «Убрать ВСЕ звуки игры — оставить только монстров»). Никакого вмешательства в физику или сетевые вызовы.\n• Пресет «Комфортный забег»: ESP + Авто-отпор + Заморозка Статуй/Сквидлов/Двеллеров + Анти-Eyefestation + Анти-Searchlights + Авто-сбор (Research + Ключи + Документы) + Мгновенные двери и рубильники + Ускорение ходьбы/присяда/плавания.\n• Пресет «Высокие модификаторы»: Режим Бога (включая защиту от мин и растяжек) + Анти-смерть + Небесная сейв-зона + Авто-шкаф (для A-200) + Авто-QTE.",
			en = "• Open/close the menu with RightShift (rebindable in Settings) or the top 'Hadal Pressure' button.\n• While the menu is open, your cursor is unlocked automatically; closing it immediately restores camera look.\n• 'Legit / Own Music' preset: Enable ESP (Keys, Documents, Doors, Monsters, Bunnies) + Remove Imaginary Friends + Mute Game Music & Ambience (or Mute ALL Game Audio — Keep Only Monsters). Zero physics or network tampering.\n• 'Smooth Run' preset: ESP + Auto Resist + Freeze Statues/Squiddles/Dwellers + No Eyefestation + No Searchlights + Auto-Loot (Research + Keys + Documents) + Instant Doors & Switches + Walk/Crouch/Swim Speed.\n• 'High Modifiers' preset: God Mode (incl. mines/tripwires/explosions) + Anti-Void + Sky Safe Zone + Auto Locker (for A-200) + Auto-QTE.",
			uk = "• Меню відкривається і закривається клавішею RightShift (змінюється в Налаштуваннях) або кнопкою «Hadal Pressure» зверху.\n• Поки меню відкрите, курсор автоматично розблокований; після закриття камера знову керується мишею.\n• Пресет «Чиста основа / своя музика»: увімкни ESP (Ключі, Документи, Двері, Монстри й Кролики) + Видаляти Imaginary Friends + Прибрати музику та ембієнт (або Прибрати ВСІ звуки гри — залишити лише монстрів).\n• Пресет «Комфортний забіг»: ESP + Авто-відсіч + Заморозка Статуй/Сквідлів/Двеллерів + Анти-Eyefestation + Анти-Searchlights + Авто-збір (Research + Ключі + Документи) + Миттєві двері й рубильники + Прискорення.\n• Пресет «Високі модифікатори»: Режим Бога (включно з мінами/розтяжками) + Анти-смерть + Небесна сейв-зона + Авто-шафа (для A-200) + Авто-QTE.",
		},
	},
	{
		id = "g_esp",
		title = {
			ru = "2. Визуал (ESP) — 11 категорий и тонкая настройка",
			en = "2. Visuals (ESP) — 11 Categories & Customization",
			uk = "2. Візуал (ESP) — 11 категорій і тонке налаштування",
		},
		body = {
			ru = "• Каждая из 11 категорий настраивается независимо: Вкл/Выкл, Точка (Dot), Название (Name), Метраж (Dist), Контур (Highlight) и Цвет из 8 оттенков.\n• Можно оставить чистую точку (Dot) без текста и контура — например, для Дверей или Research, чтобы не захламлять экран.\n• Категории:\n  — Монстры и Угрозы: ВСЕ нод-монстры и варианты Angler (Angler, Blitz, Pinkie, Froger, Chainsmoker, Ridge-варианты, Pandemonium, Harbinger / Death Angel, Pipsqueak, A-60 / Multi-Monster, A-200, A-80, Rusher, Ambuscade, Mirage, LightsOut, WitchingHour, Bleach, Rebound и любые новые сущности с BreakLightsChance), а также Wall Dweller, Eyefestation, Searchlights, Squiddle, Статуи и активные Турели.\n  — Deep Sea Bunnies (Кролики): находит все модели SeaBunny в комнатах кроликов.\n  — Реальный выход Босса: ищет зелёный маяк (ExitDoor / FinalAreaDoors) на финальном Searchlights.\n  — Документы (Себастьяна / Лор): подсвечивает все уникальные одноразовые документы в комнатах (Jetsuit, ThePainter, LunarDock, ImaginaryFriend, LetVandZone, TheRidge и т.д.); после подбора метка исчезает сама.\n  — Генераторы: подсвечивает только непочиненные генераторы.\n  — Ключ-карты, Коды и Breacher: Normal/Ridge/Inner KeyCard, CodeBreacher и записки с паролем (показывает сам код прямо на метке!).\n  — Прогресс-двери: оранжевые (Orange Door), обычные (Door), красные (Red Door) и фиолетовые боковые (Inner Door). Открытые двери скрываются.\n  — Фейк-двери и Ловушки: Trickster (Good People), Void Locker, растяжки (Tripwire) и мины (Landmine).\n  — Шкафы/Кровати, Research ($) и Предметы.\n• Макс. дальность 1000 = неограниченно (∞). «Тускнеть вдали» плавно приглушает далёкие метки.",
			en = "• Each of the 11 categories has independent toggles: Enable, Dot, Name, Distance, Glow (Highlight), and Color (8 choices).\n• Dot-only mode (Name/Dist/Glow off) keeps your screen clean on Doors or Research.\n• Categories:\n  — Monsters & Threats: ALL node monsters & Angler variants (Angler, Blitz, Pinkie, Froger, Chainsmoker, Ridge variants, Pandemonium, Harbinger / Death Angel, Pipsqueak, A-60 / Multi-Monster, A-200, A-80, Rusher, Ambuscade, Mirage, LightsOut, WitchingHour, Bleach, Rebound, plus any future entity with BreakLightsChance), plus Wall Dweller, Eyefestation, Searchlights, Squiddle, Statues, and active Turrets.\n  — Deep Sea Bunnies: tracks every SeaBunny model inside bunny rooms.\n  — Boss Real Exit: highlights the green exit beacon (ExitDoor / FinalAreaDoors) in Searchlights.\n  — Documents (Lore / Unique): highlights all one-time collectible lore documents across rooms (Jetsuit, ThePainter, LunarDock, ImaginaryFriend, LetVandZone, TheRidge, etc.) and auto-hides once collected.\n  — Generators: tracks only unrepaired generators.\n  — Keycards, Codes & Breachers: Normal/Ridge/Inner KeyCards, CodeBreachers, and PasswordPapers (displays the actual keypad code!).\n  — Progression Doors: Orange, Normal, Red, and purple Inner Doors (opened doors auto-hide).\n  — Fake Doors & Traps: Trickster (Good People), Void Lockers, Tripwires, and Landmines.\n  — Lockers/Beds, Research ($), and Items.\n• Max Distance at 1000 = unlimited (∞). 'Fade When Far' scales and dims distant markers.",
			uk = "• Кожна з 11 категорій налаштовується окремо: Увімк/Вимк, Крапка (Dot), Назва, Метраж, Контур (Highlight) і Колір.\n• Категорії:\n  — Монстри та Загрози: УСІ нод-монстри та варіанти Angler (включно з Ridge, Pandemonium, Harbinger / Death Angel, Pipsqueak, A-60 / Multi-Monster, A-200, Rusher, Ambuscade та будь-якими новими сутностями з BreakLightsChance), Wall Dweller, Eyefestation, Searchlights, Squiddle, Статуї, активні Турелі.\n  — Deep Sea Bunnies, Реальний вихід Боса, Унікальні Документи (лор), Генератори, Ключ-карти/Коди/Breacher, Прогрес-двері, Фейк-двері/Пастки, Шафи/Ліжка, Research ($) і Предмети.\n• Макс. дальність 1000 = без обмежень (∞).",
		},
	},
	{
		id = "g_safety",
		title = {
			ru = "3. Защита, Бог (мины/взрывы), Анти-смерть и Уклонение",
			en = "3. Safety, God Mode (Mines/Explosions), Anti-Void & Evasion",
			uk = "3. Захист, Бог (міни/вибухи), Анти-смерть і Ухилення",
		},
		body = {
			ru = "• Режим Бога использует предкэшированный zero-recursion перехват дамажащих вызовов (без вызовов методов внутри хука -> без C stack overflow и багов камеры).\n• Режим Бога (God Mode): нативный DamageImunity + тег GodMode + защита от мин (Landmine), растяжек (Tripwire), взрывов (нулевое откидывание BlastPressure=0), авто-обезвреживание растяжек рядом и отключение касаний DamagePart (пар/ток).\n• Анти-смерть при падении (Anti-Void): мгновенно возвращает на пол комнаты, если под тобой нет пола на 260 студов и ты падаешь ниже 32 студов (срабатывает раньше зелёного Mr. Lopee и killplane), и автоматически паузится только в Abomination и Firewall.\n• Авто-отпор: сам побеждает Redeemer/Hanger, Dozer, сбрасывает паразитов, чистит попапы p.AI.nter, вырывается из BottomFeeder и Void Locker.\n• Заморозка врагов: удерживает Статуи/Candlebearers, сбрасывает Сквидлов, отпугивает Wall Dweller и убирает фейк-двери Trickster.\n• Анти-Eyefestation / Анти-Searchlights (принудительный лок DisabledEyes даже после катсцен) / Анти-Турели / Бесконечный кислород.\n• Удалять Imaginary Friends: полностью убирает спавн, визуал и голос друзей, но НЕ мешает подбирать пульты, если ты сам не добавил их в чёрный список.\n• Уклонение: синхронное обнаружение монстров за <1 кадр! «Небесная сейв-зона» поднимает от обычных рашеров; «Авто-шкаф» прячет от A-200/A-80 (или от всех рашеров, если сейв-зона выключена). Кнопка «Unstuck» вернёт на пол текущей комнаты.",
			en = "• God Mode uses a pre-cached zero-recursion damage filter (table-lookup only -> zero C stack overflows and zero camera/body glitches).\n• God Mode: native DamageImunity + GodMode tag + full immunity to Landmines, Tripwires, Explosion knockback (BlastPressure=0), auto-disarming nearby Tripwires, and disabling DamagePart touches (steam/electricity).\n• Anti-Void: catches falls (>32 studs down with no floor below within 260 studs) BEFORE Mr. Lopee or the killplane triggers, pausing only during Abomination & Firewall.\n• Auto Resist: auto-beats Redeemer/Hanger, Dozer, shakes off parasites, clears p.AI.nter popups, and escapes BottomFeeder & Void Lockers.\n• Freeze Enemies: freezes Statues/Candlebearers, resets Squiddles, scares Wall Dwellers, and disarms Trickster fake doors.\n• No Eyefestation / No Searchlights (locks DisabledEyes even after boss cutscenes) / No Turrets / Infinite Oxygen.\n• Remove Imaginary Friends: blocks spawn, visuals & chatter without blocking ToyRemote pickups unless you add them to Hard Ignore.\n• Evasion: synchronous <1-frame monster detection! 'Sky Safe Zone' lifts above rushers; 'Auto Locker' hides from A-200/A-80 (or all rushers when Sky Zone is off). 'Unstuck' returns you to the floor anytime.",
			uk = "• Режим Бога використовує предкешований zero-recursion перехват викликів шкоди (без C stack overflow і багів камери).\n• Режим Бога: DamageImunity + захист від мін (Landmine), розтяжок (Tripwire), відкидання вибухами та DamagePart (пара/струм).\n• Анти-смерть: ловить падіння у порожнечу до спрацювання Mr. Lopee (пауза лише в Abomination та Firewall).\n• Авто-відсіч, Заморозка ворогів, Анти-Eyefestation, Анти-Searchlights (лок DisabledEyes після катсцен), Анти-Турелі, Нескінченний кисень, Видалення Imaginary Friends.\n• Ухилення: миттєве виявлення всіх нод-монстрів за <1 кадр, Небесна сейв-зона + Авто-шафа + Unstuck.",
		},
	},
	{
		id = "g_auto",
		title = {
			ru = "4. Предметы, Документы, Авто-сбор, Двери и QTE",
			en = "4. Items, Documents, Auto-Loot, Doors & QTEs",
			uk = "4. Предмети, Документи, Авто-збір, Двері та QTE",
		},
		body = {
			ru = "• Мгновенные Медкиты и Шприцы + Безболезненный Шприц: ускоряет использование Medkit, Bandage, NeoStyk, SPR-INT (SPRINT) и Cocktail 'Perithesene' (HealthBoost) и убирает само-урон 1–6 HP от шприцов.\n• Мгновенное нажатие (Hold = 0): убирает удержание E на дверях, замках, ящиках и луте.\n• Авто-сбор лута (автоматически останавливается при смерти, без спама по трупу):\n  — Весь Research ($5–$500, колбы $50, Blueprint $75).\n  — Уникальные Документы (бесплатные документы в комнатах; платный документ за $1000 у Себастьяна не трогает).\n  — Ключи и пароли: Normal/Ridge/Inner KeyCard (включая бесплатную карту у Себастьяна!), записки с паролями (по коду конкретной записки — работает даже рядом с ключ-картой) и CodeBreacher (до 3 шт.).\n  — Жёсткие лимиты стопок: Батарейки 5/5, NeoStyk 5/5, SPRINT 5/5, Медкиты 2/2 (без спама даже если из контейнера Firewall вышло 3).\n  — Умная замена фонарика: меняет только на более высокий заряд.\n• Жёсткий Анти-подбор (Hard Ignore): выбранные предметы или «Все фонари и лампы» скрываются из ESP, пропускаются авто-сбором и физически отключают кнопку E.\n• Двери, рубильники и QTE: мгновенно открывает обычные/двойные/круглые двери, свайпает карты (строго нужного типа — без ложных срабатываний на красных дверях под CodeBreacher, редкой оранжевой двери с красным кодом после 100 и фиолетовых InnerLock без фиолетовой карты!), нажимает рубильники турелей/вентиляции/кранов и решает все QTE.",
			en = "• Instant Medkits & Syringes + Painless Syringe: speeds up Medkit, Bandage, NeoStyk, SPR-INT (SPRINT), and Cocktail 'Perithesene' (HealthBoost) animations and removes syringe self-damage.\n• Instant Prompts (Hold = 0): removes hold time on doors, locks, drawers, and pickups.\n• Auto-Loot (auto-pauses when dead — zero dead-body spam):\n  — All Research ($5–$500, $50 vials, $75 Blueprints).\n  — Unique Documents (all free room lore documents; never buys Sebastian's $1000 paid document).\n  — Keys & Passwords: Normal/Ridge/Inner KeyCards (incl. Sebastian's free progression card!), PasswordPapers (matches each paper's exact code so it works alongside KeyCards), and CodeBreachers (stacks up to 3).\n  — Strict Stack Caps: Batteries 5/5, NeoStyk 5/5, SPRINT 5/5, Medkits 2/2 (no spam even with 3 from Firewall crate).\n  — Smart Flashlight Upgrade: swaps only for higher charge.\n• Hard Ignore: checked items or 'All Lights (Flashlights / Lamps)' hide from ESP, skip Auto-Loot, and disable E.\n• Doors, Switches & QTEs: opens doors/airlocks, swipes only matching cards (never triggers CodeBreacher-only red doors, rare post-100 orange red-code doors, or purple InnerLocks without an InnerKeyCard), flips turret switches/vents/valves, and solves all QTEs.",
			uk = "• Миттєві Медкіти та Шприци + Безболісний Шприц: працює для Medkit, Bandage, NeoStyk, SPR-INT (SPRINT) та Cocktail 'Perithesene' (HealthBoost).\n• Авто-збір (не спамить після смерті): весь Research, унікальні безкоштовні Документи, ключі (включно з безкоштовною картою у Себастьяна), паролі та CodeBreacher (до 3), зі строгими лімітами стопок (Батарейки 5/5, NeoStyk 5/5, SPRINT 5/5, Медкіти 2/2).\n• Жорсткий Анти-підбір: ховає обрані предмети або «Усі ліхтарі та лампи» з ESP і вимикає кнопку E.\n• Двері, рубильники й QTE: відкриває двері, не чіпає червоні двері під CodeBreacher і фіолетові без InnerKeyCard, перемикає турелі/вентиляцію та вирішує QTE.",
		},
	},
	{
		id = "g_move_audio",
		title = {
			ru = "5. Движение (вода / Firewall), Звуки и Радар",
			en = "5. Movement (Water / Firewall), Audio Muting & Radar",
			uk = "5. Рух (вода / Firewall), Звуки та Радар",
		},
		body = {
			ru = "• Полёт (Fly): WASD + Space (вверх) / Ctrl или C (вниз), быстрая клавиша X. Автоматически отключает сопротивление воды (Swimming.BodyVel), чтобы свободно летать даже в затопленных комнатах!\n• Ускорение ходьбы / присяда / плавания: работает через нативные CameraModule.WalkSpeed, CrouchWalkSpeed и Swimming.SwimmingSpeed + CurrentSwimSpeed. Во время Firewall перезапись скорости автоматически ставится на паузу, чтобы не ломать скорость костюма.\n• Ноуклип (NoClip): проходит сквозь все стены и двери (включая обычные водные/затопленные комнаты и Trench) и возвращается сразу после выхода; ставится на паузу строго на время погони Abomination/глайдера.\n• Полная яркость + Без тумана: убирает темноту и атмосферный туман.\n• Управление звуком (0 утечек памяти — слабые ссылки):\n  — Убрать музыку и эмбиент игры: глушит всю музыку, включая RegSearchlightsIntro/Outro, FireWallMusic, r100Intro/Cinematic, эмбиент комнат, лампы, воду, грибы и лифт.\n  — Глушить звуки подбора поинтов / Imaginary Friends.\n  — Убрать ВСЕ звуки игры (оставить только монстров): глушит всё, включая звуки плавания и костюма паркура, но ВСЕГДА оставляет слышимыми реальных монстров (все рашеры, Ridge-варианты и Wall Dweller) — идеально для игры под свою музыку.\n• HUD Радар: перетаскиваемое окно (позиция сохраняется), показывает комнату, монстра + направление (▲/▼) и ближайший шкаф.",
			en = "• Fly: WASD + Space (up) / Ctrl or C (down), quick key X. Automatically overrides water LinearVelocity so you can fly cleanly through flooded/underwater rooms!\n• Walk / Crouch / Swim Speed: uses native CameraModule.WalkSpeed, CrouchWalkSpeed, and Swimming.SwimmingSpeed + CurrentSwimSpeed. Automatically pauses during Firewall so jet-suit speed works properly.\n• NoClip: works through walls, doors, Trench, and normal flooded/underwater rooms (only pauses during Abomination glider chase, and cleanly restores afterward).\n• Fullbright + No Fog: removes darkness and fog.\n• Audio Muting (zero memory leaks — weak-keyed locks):\n  — Mute Game Music & Ambience: silences all music (incl. RegSearchlightsIntro/Outro, FireWallMusic, r100Intro/Cinematic), room ambience, neon buzz, water, fungi, and elevator.\n  — Mute Research & Loot Pickup Sounds / Imaginary Friends Sounds.\n  — Mute ALL Game Audio (Keep Only Monsters): mutes everything (incl. swim & parkour SFX) while ALWAYS keeping real monsters audible — ideal for playing with your own music.\n• HUD Radar: draggable overlay showing Room #, Threat distance/direction (▲/▼), and nearest Locker.",
			uk = "• Політ (Fly): WASD + Space / Ctrl або C, клавіша X. Автоматично вимикає опір води, щоб літати навіть у затоплених кімнатах!\n• Прискорення ходьби / присяду / плавання (SwimmingSpeed + CurrentSwimSpeed). Під час Firewall автоматично стає на паузу, щоб не збивати швидкість костюма.\n• Ноукліп: працює у звичайних водних кімнатах і Trench, пауза лише під час Abomination/глайдера.\n• Звуки (0 витоків пам'яті): прибирає всю музику (включно з r100, Searchlights, Firewall), ембієнт, підбір луту та звуки води/паркуру, залишаючи чутними лише реальних монстрів.\n• HUD Радар: показує кімнату, загрозу (▲/▼) і найближчу шафу.",
		},
	},
	{
		id = "g_configs_scanner",
		title = {
			ru = "6. Сетапы (Конфиги), LIVE-сканер и Выгрузка",
			en = "6. Configs (Setups), LIVE Scanner & Unload",
			uk = "6. Сетапи (Конфіги), LIVE-сканер і Вивантаження",
		},
		body = {
			ru = "• Сетапы (Конфиги): введи имя и нажми «Сохранить» — сохраняются все тумблеры, цвета ESP, чёрный список, язык и позиции окон.\n• «Загрузить» применяет выбранный сетап на месте без закрытия меню и сразу обновляет все метки ESP (включая Dot-режим).\n• «Автозагрузка (★)» помечает сетап звёздочкой — при следующем запуске скрипта он загрузится сам до открытия окна.\n• Встроенный LIVE-сканер: не блокирует камеру! «SCAN NOW» делает снимок (инвентарь, играющие звуки, ошибки консоли), «START LIVE» пишет события без дублей ([xN]) и авто-сохраняет в workspace/pressure_diag.txt. Чтобы скопировать лог в забеге, нажми RightShift → «COPY LOG».\n• «Открыть консоль Roblox» открывает DevConsole без F9. «Выгрузить скрипт» полностью очищает окна, ESP, звуки и соединения.",
			en = "• Configs (Setups): type a name and click Save — stores all toggles, ESP colors, blacklist, language, and HUD positions.\n• Load applies the setup in-place without closing the menu and refreshes all ESP markers (including Dot-only mode) immediately.\n• Auto-Load (★) marks a setup to load automatically before the window builds on next launch.\n• Built-in LIVE Scanner: keeps your camera completely free! 'SCAN NOW' takes an instant snapshot (inventory, playing sounds, console errors); 'START LIVE' records deduplicated events ([xN]) and auto-saves to workspace/pressure_diag.txt. Press RightShift → 'COPY LOG' anytime.\n• 'Open Roblox DevConsole' opens the console without F9. 'Unload Script' cleanly restores audio, lighting, ESP, and disconnects everything.",
			uk = "• Сетапи (Конфіги): зберігає всі перемикачі, кольори ESP, чорний список, мову й позиції вікон. «Завантажити» застосовує сетап без закриття меню.\n• «Автозавантаження (★)» автоматично підвантажує сетап при старті.\n• LIVE-сканер не блокує камеру: «SCAN NOW» робить знімок, «START LIVE» записує події без дублів ([xN]) у workspace/pressure_diag.txt.\n• «Вивантажити скрипт» повністю прибирає всі елементи, ESP і відновлює звуки.",
		},
	},
}

local function T(key)
	local pack = LangData[CurrentLang] or LangData.en
	return pack[key] or LangData.en[key] or key
end

-- === CONFIG & STATE ===
local Config = {
	espEnabled = false,
	espFade = true,
	espNoFadeImportant = true,
	espTextSize = 13,
	espDotSize = 9,
	espKeysTextSize = 17,
	espKeysDotSize = 14,
	espDoorsTextSize = 15,
	espDoorsDotSize = 11,
	espResearchTextSize = 13,
	espResearchDotSize = 9,
	espMaxDist = 500,

	espMonstersEnabled = true, espMonstersDot = true, espMonstersName = true, espMonstersDist = true, espMonstersChams = true, espMonstersColor = 1,
	espBunniesEnabled = true, espBunniesDot = true, espBunniesName = true, espBunniesDist = true, espBunniesChams = false, espBunniesColor = 6,
	espBossExitEnabled = true, espBossExitDot = true, espBossExitName = true, espBossExitDist = true, espBossExitChams = true, espBossExitColor = 2,
	espGeneratorsEnabled = true, espGeneratorsDot = true, espGeneratorsName = true, espGeneratorsDist = true, espGeneratorsChams = false, espGeneratorsColor = 4,
	espKeysEnabled = true, espKeysDot = true, espKeysName = true, espKeysDist = true, espKeysChams = true, espKeysColor = 2,
	espDoorsEnabled = true, espDoorsSideRooms = false, espDoorsDot = false, espDoorsName = true, espDoorsDist = true, espDoorsChams = false, espDoorsColor = 5,
	espLockedDoorsEnabled = true, espLockedDoorsDot = true, espLockedDoorsName = true, espLockedDoorsDist = true, espLockedDoorsChams = false, espLockedDoorsColor = 1,
	espTrapsEnabled = true, espTrapsDot = true, espTrapsName = true, espTrapsDist = true, espTrapsChams = false, espTrapsColor = 1,
	espLockersEnabled = false, espLockersDot = true, espLockersName = false, espLockersDist = true, espLockersChams = false, espLockersColor = 3,
	espResearchEnabled = false, espResearchDot = true, espResearchName = false, espResearchDist = true, espResearchChams = false, espResearchColor = 4,
	espDocumentsEnabled = true, espDocumentsDot = true, espDocumentsName = true, espDocumentsDist = true, espDocumentsChams = true, espDocumentsColor = 3,
	espItemsEnabled = false, espItemsDot = true, espItemsName = true, espItemsDist = true, espItemsChams = false, espItemsColor = 7,
	espGiftsEnabled = true, espGiftsDot = true, espGiftsName = true, espGiftsDist = true, espGiftsChams = true, espGiftsColor = 1,
	espKeychainsEnabled = true, espKeychainsDot = true, espKeychainsName = true, espKeychainsDist = true, espKeychainsChams = true, espKeychainsColor = 4,
	espLobbyAllPickups = true,

	godMode = false,
	antiVoid = true,
	autoResist = true,
	enemyImmunity = false,
	noTurrets = false,
	noEyefestation = false,
	noSearchlights = false,
	noImaginary = false,
	infOxygen = false,

	monsterAlert = true,
	autoHideLocker = false,
	a200LockerDist = 65,
	avoidSkyZone = false,
	speedFlyGuard = false,
	frontSpawnDist = 220,
	triggerDist = 320,
	safeHeight = 220,
	autoFixCamera = true,
	bypassHotPotato = false,
	bypassRestlessDreams = false,

	instantMedSyringe = false,
	painlessSyringe = true,
	selectedGiveItem = "Medkit",

	instantPrompts = false,
	autoLoot = false,
	autoLootRange = 13,
	lootResearch = true,
	lootKeys = true,
	lootDocuments = true,
	smartFlashlightSwap = true,
	itemBlacklist = {},

	autoDoors = false,
	autoSwitches = false,
	autoQTE = false,
	autoPipePuzzle = false,
	autoSkipStart = false,
	skipBossCutscenes = false,
	afkBotEnabled = false,
	botKey = Enum.KeyCode.F6,
	botAutoSetup = true,
	botAutoStartOnRun = false,
	botCollectResearch = true,
	botMinResearch = 15,
	botCollectDocuments = true,
	botCollectCodeBreacher = true,
	botLootDelay = 0.13,
	botRoomDelay = 0.45,
	botStuckTimeout = 50,
	botStopDoor = 0,
	botAutoSuicide = true,
	botAutoRestart = true,

	flyEnabled = false,
	flyKey = Enum.KeyCode.X,
	flySpeed = 55,
	flyFlatMove = false,
	walkSpeedBoost = false,
	walkSpeedVal = 24,
	crouchSpeedBoost = false,
	crouchSpeedVal = 20,
	swimSpeedBoost = false,
	swimSpeedVal = 48,
	noClip = false,
	thirdPerson = false,
	thirdPersonDist = 10,

	fullbright = false,
	muteMusic = false,
	muteLootSfx = false,
	muteImagSfx = false,
	muteAllNoMonsters = false,
	monsterAudioBoost = false,
	monsterVolumePct = 150,
	monsterHearDist = 1200,
	monsterAlertBeep = false,
	monsterAlertSound = "Beep",
	monsterAlertVol = 100,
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
	lobbyKeychains = {},
	lastLobbyScanAt = 0,
	isRunActive = isInRun(),
	origBoundKeysObj = nil,
	origBoundKeysVal = nil,
	lastMenuToggleAt = 0,
	modifiedPrompts = {},
	blockedPrompts = {},
	suppressPickupSfxUntil = 0,
	origSoundVol = setmetatable({}, { __mode = "k" }),
	damageRemotes = {},
	genFailRemotes = {},
	changeHealthRemotes = {},
	dwellerRemotes = setmetatable({}, { __mode = "k" }),
	crouchRemotes = setmetatable({}, { __mode = "k" }),
	startShopSkipped = false,
	solvingPipeBoard = false,
	solvedPipeBoards = setmetatable({}, { __mode = "k" }),
	pipeBoardCooldown = setmetatable({}, { __mode = "k" }),
	botPuzzleFails = setmetatable({}, { __mode = "k" }),
	botSession = 0,
	botHoldPos = nil,
	botBV = nil,
	botStatus = "OFF",
	botSuiciding = false,
	botSuppressPassiveDoors = false,
	botLastProgressAt = 0,
	botLastRoomAdvanceAt = 0,
	botRoomDodgeBonus = 0,
	botNoDoorSince = 0,
	botProbeIdx = 0,
	botLastRoomSeq = 0,
	botLastDoors = 0,
	botSoftUnstuckDone = false,
	botSeenFrontierDoors = setmetatable({}, { __mode = "k" }),
	roomSpawnBatch = setmetatable({}, { __mode = "k" }),
	lopeeShieldUntil = 0,
	lopeeLastRecoveryAt = 0,
	botDeathSeenAt = nil,
	botLastPlayAgainAt = 0,
	botLastSkipBtnAt = 0,
	botPlayAgainTries = 0,
	botWatchedRooms = nil,
	roomSeqCounter = 0,
	roomSpawnSeq = setmetatable({}, { __mode = "k" }),
	roomSpawnedAt = setmetatable({}, { __mode = "k" }),
	botOpenedDoors = setmetatable({}, { __mode = "k" }),
	botFarmedRooms = setmetatable({}, { __mode = "k" }),
	botSkippedItems = setmetatable({}, { __mode = "k" }),
	mutedLocalSounds = setmetatable({}, { __mode = "k" }),
	monOrigAudio = setmetatable({}, { __mode = "k" }),
	endingCutsceneUntil = 0,
	abomEventUntil = 0,
	origSwimSpeed = nil,
	flyPausedMovers = {},
	normalCamType = nil,
	thirdPersonWasOn = false,
	ncHookActive = false,
	hookedMainClients = {},
	activeLocalEntObjs = setmetatable({}, { __mode = "k" }),
	avoidStartedAt = 0,
	botDodgeStartedAt = 0,
	liveConfirmUntil = 0,
	pendingNcLogs = {},
	genWatched = {},
	soundPlayLocks = setmetatable({}, { __mode = "k" }),
	imagHooksInstalled = false,
	lockCooldown = {},
	failedKeypadCodes = {},
	failedKeypadCounts = {},
	lastCbEquipAt = 0,
	switchCooldown = {},
	pickupCooldown = {},
	syncGuardUntil = 0,
	lastToyRemoteAt = 0,
	knownMonsters = {},
	activeRushers = {},
	activeA200 = {},
	rusherInfo = {},
	standingCamRelY = 1.55,
	hotPotatoLastPulse = 0,
	origRestlessObjs = setmetatable({}, { __mode = "k" }),
	origAtmosMap = setmetatable({}, { __mode = "k" }),
	fogPropLocks = setmetatable({}, { __mode = "k" }),
	lastCamRecoveryAt = 0,
	lastGroundedCF = nil,
	avoidSavedCF = nil,
	avoidWasFlying = false,
	avoidMinUntil = 0,
	avoidLastSync = 0,
	isAvoiding = false,
	isReturning = false,
	avoidSession = 0,
	autoHidLocker = nil,
	autoHidUntil = 0,
	safePad = nil,
	safeZeroVel = nil,
	flyBV = nil,
	flyBG = nil,
	flyPos = nil,
	flyYawCF = CFrame.new(),
	savedCollide = {},
	noClipPauseUntil = 0,
	painlessUntil = 0,
	errorLog = {},
	errorCounts = {},
	liveLogs = {},
	liveIndexByKey = {},
	liveCounts = {},
	liveDupesTotal = 0,
	liveActive = false,
	liveConns = {},
	spyAllRemotes = false,
	spyConns = {},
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

local FnAudio, FnLoot, FnEsp, FnSafe, FnUI, FnBot = {}, {}, {}, {}, {}, {}

local function addConn(c)
	if c then table.insert(State.connections, c) end
	return c
end

addConn(CollectionService:GetInstanceAddedSignal("Interact"):Connect(function(inst)
	if not State.unloaded and inst then trackInteractInst(inst) end
end))
addConn(CollectionService:GetInstanceRemovedSignal("Interact"):Connect(function(inst)
	if inst then InteractSet[inst] = nil DoorSet[inst] = nil PuzzleSet[inst] = nil end
end))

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

local function getRoot()
	local char = localPlayer and localPlayer.Character
	if not char then return nil, nil, nil end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local function getInteractPart(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then return inst end
	local proxy = inst:FindFirstChild("ProxyPart")
	if proxy and proxy:IsA("BasePart") then return proxy end
	local hl = inst:FindFirstChild("HighLight")
	if hl then
		local hp = hl:FindFirstChild("ProxyPart") or hl:FindFirstChild("Main") or (hl:IsA("BasePart") and hl)
		if hp and hp:IsA("BasePart") then return hp end
	end
	local root = inst:FindFirstChild("Root") or inst:FindFirstChild("TouchPart") or inst:FindFirstChild("Main")
	if root and root:IsA("BasePart") then return root end
	if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
	return inst:FindFirstChildWhichIsA("BasePart", true)
end

local function getEntityPos(inst)
	local p = getInteractPart(inst)
	if p then return p.Position end
	if inst and inst:IsA("Model") then
		local ok, cf = pcall(function() return inst:GetPivot() end)
		if ok and typeof(cf) == "CFrame" then return cf.Position end
	end
	return nil
end

-- === CAPTURE CONSOLE ERRORS AUTOMATICALLY (DEDUPLICATED) ===
local liveLog
addConn(LogService.MessageOut:Connect(function(msg, msgType)
	if State.unloaded then return end
	if msgType == Enum.MessageType.MessageError or msgType == Enum.MessageType.MessageWarning then
		local kind = msgType == Enum.MessageType.MessageError and "ERR" or "WARN"
		local rawMsg = tostring(msg)
		local sig = kind .. ":" .. rawMsg:gsub(":%d+:", ":N:")
		if not State.errorCounts[sig] then
			State.errorCounts[sig] = 1
			table.insert(State.errorLog, string.format("[%.1f][%s] %s", os.clock() % 1000, kind, rawMsg))
		else
			State.errorCounts[sig] = State.errorCounts[sig] + 1
		end
		if State.liveActive and liveLog then
			liveLog(string.format("[%s] %s", kind, rawMsg), sig)
		end
	end
end))

-- === SCREEN GUI + RADAR HUD + BUILT-IN INFINITE LIVE SCANNER ===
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
radarFrame.Size = UDim2.fromOffset(224, 0)
radarFrame.AutomaticSize = Enum.AutomaticSize.Y
radarFrame.Position = UDim2.new(1, -238, 0, 56)
radarFrame.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
radarFrame.BackgroundTransparency = 0.12
radarFrame.BorderSizePixel = 0
radarFrame.Active = true
radarFrame.Visible = false
radarFrame.ZIndex = 60
radarFrame.Parent = screenGui

Instance.new("UICorner", radarFrame).CornerRadius = UDim.new(0, 8)
local RadarUI = {}
RadarUI.stroke = Instance.new("UIStroke", radarFrame)
RadarUI.stroke.Color = Color3.fromRGB(52, 56, 68)
RadarUI.stroke.Thickness = 1.4

RadarUI.pad = Instance.new("UIPadding", radarFrame)
RadarUI.pad.PaddingTop = UDim.new(0, 7)
RadarUI.pad.PaddingBottom = UDim.new(0, 8)
RadarUI.pad.PaddingLeft = UDim.new(0, 10)
RadarUI.pad.PaddingRight = UDim.new(0, 10)

RadarUI.list = Instance.new("UIListLayout", radarFrame)
RadarUI.list.Padding = UDim.new(0, 3)
RadarUI.list.SortOrder = Enum.SortOrder.LayoutOrder

RadarUI.room = Instance.new("TextLabel")
RadarUI.room.Size = UDim2.new(1, 0, 0, 18)
RadarUI.room.BackgroundTransparency = 1
RadarUI.room.Font = Enum.Font.GothamBold
RadarUI.room.TextSize = 12
RadarUI.room.TextXAlignment = Enum.TextXAlignment.Left
RadarUI.room.TextColor3 = Color3.fromRGB(245, 245, 250)
RadarUI.room.LayoutOrder = 1
RadarUI.room.Parent = radarFrame

RadarUI.threat = Instance.new("TextLabel")
RadarUI.threat.Size = UDim2.new(1, 0, 0, 18)
RadarUI.threat.BackgroundTransparency = 1
RadarUI.threat.Font = Enum.Font.GothamBold
RadarUI.threat.TextSize = 12
RadarUI.threat.TextXAlignment = Enum.TextXAlignment.Left
RadarUI.threat.TextColor3 = Color3.fromRGB(150, 155, 165)
RadarUI.threat.LayoutOrder = 2
RadarUI.threat.Parent = radarFrame

RadarUI.locker = Instance.new("TextLabel")
RadarUI.locker.Size = UDim2.new(1, 0, 0, 17)
RadarUI.locker.BackgroundTransparency = 1
RadarUI.locker.Font = Enum.Font.Gotham
RadarUI.locker.TextSize = 11
RadarUI.locker.TextXAlignment = Enum.TextXAlignment.Left
RadarUI.locker.TextColor3 = Color3.fromRGB(115, 200, 255)
RadarUI.locker.LayoutOrder = 3
RadarUI.locker.Parent = radarFrame

RadarUI.bot = Instance.new("TextLabel")
RadarUI.bot.Size = UDim2.new(1, 0, 0, 17)
RadarUI.bot.BackgroundTransparency = 1
RadarUI.bot.Font = Enum.Font.GothamBold
RadarUI.bot.TextSize = 11
RadarUI.bot.TextXAlignment = Enum.TextXAlignment.Left
RadarUI.bot.TextColor3 = Color3.fromRGB(255, 220, 90)
RadarUI.bot.LayoutOrder = 4
RadarUI.bot.Visible = false
RadarUI.bot.Parent = radarFrame

-- Built-in LIVE Action Scanner Window (NEVER locks camera!)
local scanWin = Instance.new("Frame")
scanWin.Name = "PressureScanner"
scanWin.Size = UDim2.fromOffset(460, 300)
scanWin.AnchorPoint = Vector2.new(0.5, 0)
scanWin.Position = UDim2.new(0.5, 0, 0, 68)
scanWin.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
scanWin.BorderSizePixel = 0
scanWin.Active = true
scanWin.Visible = false
scanWin.ZIndex = 130
scanWin.Parent = screenGui
Instance.new("UICorner", scanWin).CornerRadius = UDim.new(0, 8)
local ScanUI = {}
ScanUI.swStroke = Instance.new("UIStroke", scanWin)
ScanUI.swStroke.Color = Color3.fromRGB(235, 235, 245)
ScanUI.swStroke.Thickness = 1.2

ScanUI.swTop = Instance.new("Frame")
ScanUI.swTop.Size = UDim2.new(1, -16, 0, 28)
ScanUI.swTop.Position = UDim2.fromOffset(8, 8)
ScanUI.swTop.BackgroundTransparency = 1
ScanUI.swTop.ZIndex = 131
ScanUI.swTop.Parent = scanWin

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
	b.Parent = ScanUI.swTop
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

ScanUI.btnLive = mkScanBtn("START LIVE", 0, 0.22, Color3.fromRGB(40, 145, 75))
ScanUI.btnSpy = mkScanBtn("SPY: OFF", 0.22, 0.20, Color3.fromRGB(95, 55, 130))
ScanUI.btnCopy = mkScanBtn("COPY LOG", 0.42, 0.20, Color3.fromRGB(45, 105, 195))
ScanUI.btnScan = mkScanBtn("SCAN NOW", 0.62, 0.20, Color3.fromRGB(65, 65, 80))
ScanUI.btnMin = mkScanBtn("_", 0.82, 0.09, Color3.fromRGB(50, 50, 60))
ScanUI.btnClose = mkScanBtn("X", 0.91, 0.09, Color3.fromRGB(150, 45, 45))

ScanUI.status = Instance.new("TextLabel")
ScanUI.status.Size = UDim2.new(1, -16, 0, 18)
ScanUI.status.Position = UDim2.fromOffset(8, 40)
ScanUI.status.BackgroundTransparency = 1
ScanUI.status.Font = Enum.Font.Gotham
ScanUI.status.TextSize = 11
ScanUI.status.TextXAlignment = Enum.TextXAlignment.Left
ScanUI.status.TextColor3 = Color3.fromRGB(180, 225, 255)
ScanUI.status.Text = "[Hadal Pressure v4.7.9] Camera stays unlocked. Press START LIVE or SCAN NOW."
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
ScanUI.box.Text = "[Hadal Pressure v4.7.9] Click START LIVE before playing, then RightShift -> COPY LOG."
ScanUI.box.ZIndex = 132
ScanUI.box.Parent = ScanUI.scroll

ScanUI.compact = false
local function setScannerCompact(c)
	ScanUI.compact = c == true
	if ScanUI.compact then
		scanWin.Size = UDim2.fromOffset(410, 66)
		ScanUI.scroll.Visible = false
	else
		scanWin.Size = UDim2.fromOffset(460, 300)
		ScanUI.scroll.Visible = true
	end
end

local function fmtInstAttrs(inst)
	if not inst then return "" end
	local ok, a = pcall(function() return inst:GetAttributes() end)
	if not ok or type(a) ~= "table" then return "" end
	local parts = {}
	for k, v in pairs(a) do
		table.insert(parts, tostring(k) .. "=" .. tostring(v))
	end
	return #parts > 0 and (" {" .. table.concat(parts, ", ") .. "}") or ""
end

liveLog = function(msg, customSig)
	local text = tostring(msg)
	local sig = customSig or text:gsub("%d+%.?%d*", "N")
	local existingIdx = State.liveIndexByKey[sig]
	if existingIdx then
		State.liveCounts[sig] = (State.liveCounts[sig] or 1) + 1
		State.liveDupesTotal = State.liveDupesTotal + 1
		return
	end
	local entry = {
		t = string.format("%.1f", os.clock() % 10000),
		text = text,
		sig = sig,
	}
	table.insert(State.liveLogs, entry)
	State.liveIndexByKey[sig] = #State.liveLogs
	State.liveCounts[sig] = 1
end

local function stopRemoteSpy()
	State.spyAllRemotes = false
	for _, c in ipairs(State.spyConns) do pcall(function() c:Disconnect() end) end
	table.clear(State.spyConns)
	if ScanUI.btnSpy then
		ScanUI.btnSpy.Text = "SPY: OFF"
		ScanUI.btnSpy.BackgroundColor3 = Color3.fromRGB(95, 55, 130)
	end
end

local function stopLiveScanner()
	State.liveActive = false
	stopRemoteSpy()
	for _, c in ipairs(State.liveConns) do pcall(function() c:Disconnect() end) end
	table.clear(State.liveConns)
end

local function fmtSpyArg(v)
	local tv = typeof(v)
	if tv == "nil" then return "nil"
	elseif tv == "Instance" then return v:GetFullName()
	elseif tv == "string" then return string.format("%q", v)
	elseif tv == "table" then
		local parts = {}
		local cnt = 0
		for k, val in pairs(v) do
			cnt = cnt + 1
			if cnt > 8 then table.insert(parts, "...") break end
			local sv = (typeof(val) == "Instance") and val.Name or tostring(val)
			table.insert(parts, tostring(k) .. "=" .. sv)
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	else
		return tostring(v)
	end
end

local function startRemoteSpy()
	stopRemoteSpy()
	State.spyAllRemotes = true
	if ScanUI.btnSpy then
		ScanUI.btnSpy.Text = "SPY: ON"
		ScanUI.btnSpy.BackgroundColor3 = Color3.fromRGB(190, 45, 165)
	end
	liveLog("=== REMOTE SPY ENABLED (ALL FireServer / InvokeServer + Prompts + Modifier Attrs) ===", "SPY_START_" .. tostring(os.clock()))
	ScanUI.status.Text = "REMOTE SPY ON — press target button, then COPY LOG!"

	-- Capture ALL PromptTriggered even if START LIVE wasn't clicked separately (with full button attributes + child Remotes!)
	table.insert(State.spyConns, ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
		if not State.spyAllRemotes or plr ~= localPlayer then return end
		local parent = prompt.Parent
		local model = parent and parent:FindFirstAncestorOfClass("Model") or parent
		local target = model or parent
		local childrenInfo = {}
		if target then
			for _, ch in ipairs(target:GetDescendants()) do
				if ch:IsA("RemoteEvent") or ch:IsA("RemoteFunction") then
					table.insert(childrenInfo, ch.Name .. "[" .. ch.ClassName .. "]")
				elseif ch:IsA("ValueBase") and #childrenInfo < 12 then
					table.insert(childrenInfo, ch.Name .. "=" .. tostring(ch.Value))
				end
			end
		end
		local tName = target and target.Name or "?"
		local tAttrs = fmtInstAttrs(target)
		local pAttrs = fmtInstAttrs(prompt)
		liveLog(string.format("SPY_PROMPT: %s | Act='%s' Obj='%s'%s | Target=%s%s | Remotes/Vals=[%s]",
			prompt:GetFullName(), tostring(prompt.ActionText), tostring(prompt.ObjectText), pAttrs,
			tName, tAttrs, table.concat(childrenInfo, ", ")),
			"SPY_PR|" .. prompt:GetFullName() .. "|" .. tostring(os.clock()))
	end))

	-- Watch attribute changes on ReplicatedStorage, Workspace, GameplayFolder, LocalPlayer (catches modifier toggles!)
	local gfSpy = Workspace:FindFirstChild("GameplayFolder")
	for _, obj in ipairs({ ReplicatedStorage, Workspace, gfSpy, localPlayer }) do
		if obj then
			table.insert(State.spyConns, obj.AttributeChanged:Connect(function(attrName)
				if not State.spyAllRemotes then return end
				local val = tostring(obj:GetAttribute(attrName))
				liveLog(string.format("SPY_ATTR: %s.%s = %s", obj.Name, tostring(attrName), val),
					"SPY_ATTR|" .. obj.Name .. "|" .. tostring(attrName) .. "|" .. val)
			end))
		end
	end
end

local function fmtScalarTable(tbl)
	if type(tbl) ~= "table" then return "{}" end
	local items = {}
	for k, v in pairs(tbl) do
		local tv = typeof(v)
		if tv == "number" or tv == "boolean" or tv == "string" then
			table.insert(items, tostring(k) .. "=" .. tostring(v))
		elseif tv == "Instance" then
			table.insert(items, tostring(k) .. "=" .. v.Name .. "[" .. v.ClassName .. "]")
		end
	end
	table.sort(items)
	return "{" .. table.concat(items, ", ") .. "}"
end

local function buildSnapshotLines()
	local mc = resolveMainClient()
	local char, hrp = getRoot()
	local posStr = hrp and string.format("(%.1f, %.1f, %.1f)", hrp.Position.X, hrp.Position.Y, hrp.Position.Z) or "nil"
	local out = {
		"=== HADAL PRESSURE v4.7.9 DIAGNOSTIC (LOBBY KEYCHAINS + RUN SCANNER) ===",
		string.format("Mode=%s | PlaceId=%d | InRun=%s | MainClient=%s | NcHook=%s | Pos=%s | KillY=%.0f",
			isInLobby() and "LOBBY" or "RUN", game.PlaceId, tostring(isInRun()), tostring(mc ~= nil), tostring(State.ncHookActive), posStr, Workspace.FallenPartsDestroyHeight),
	}
	if mc then
		table.insert(out, string.format("Dead=%s | Ghost=%s | Locker=%s | Minigame=%s | Teleport=%s | Room=%s",
			tostring(mc.PlayerDead), tostring(mc.IsGhost), tostring(mc.LockerState), tostring(mc.InMinigame),
			tostring(mc.IsTeleporting), tostring(mc.Zones and mc.Zones.CurrentRoom)))
		if type(mc.CameraModule) == "table" then
			table.insert(out, "CameraModule: " .. fmtScalarTable(mc.CameraModule))
		end
		if type(mc.Swimming) == "table" then
			table.insert(out, "Swimming: " .. fmtScalarTable(mc.Swimming))
		end
		if type(mc.ChaseLocal) == "table" then
			table.insert(out, "ChaseLocal: " .. fmtScalarTable(mc.ChaseLocal))
		end
		if type(mc.ImaginaryFriend) == "table" then
			table.insert(out, "ImaginaryFriend: " .. fmtScalarTable(mc.ImaginaryFriend))
		end
		local mcMods = {}
		for k, v in pairs(mc) do
			if type(v) == "table" then mcMods[#mcMods + 1] = tostring(k) end
		end
		table.sort(mcMods)
		table.insert(out, "MainClient Tables: " .. table.concat(mcMods, ", "))
		if type(mc.LocalEntities) == "table" and type(mc.LocalEntities.List) == "table" then
			local leKeys = {}
			for k, v in pairs(mc.LocalEntities.List) do
				local info = tostring(k) .. ":" .. type(v)
				if type(v) == "table" then
					local sub = {}
					for sk, sv in pairs(v) do sub[#sub + 1] = tostring(sk) .. ":" .. type(sv) end
					table.sort(sub)
					info = info .. "{" .. table.concat(sub, ",") .. "}"
				end
				leKeys[#leKeys + 1] = info
			end
			table.sort(leKeys)
			table.insert(out, "LocalEntities.List: " .. table.concat(leKeys, " | "))
		end
		if type(mc.DistanceChecks) == "table" and type(mc.DistanceChecks.List) == "table" then
			local dcItems = {}
			for part, val in pairs(mc.DistanceChecks.List) do
				if #dcItems >= 15 then break end
				local pn = (typeof(part) == "Instance") and part:GetFullName() or tostring(part)
				dcItems[#dcItems + 1] = pn .. "=" .. type(val)
			end
			table.insert(out, "DistanceChecks.List: " .. table.concat(dcItems, " | "))
		end
		for _, modKey in ipairs({ "AtmosphereManage", "FixMiniGame", "LocalDamage", "SkinlessClient", "SlowDownParts", "CementShoesClient", "StatusEffects", "AttackedByGoodPeople" }) do
			if type(mc[modKey]) == "table" then
				local ks = {}
				for k, v in pairs(mc[modKey]) do
					ks[#ks + 1] = tostring(k) .. ":" .. type(v)
				end
				table.sort(ks)
				table.insert(out, modKey .. " Keys: {" .. table.concat(ks, ", ") .. "}")
			end
		end
	end

	-- Full PlayerFolder + Inventory + Backpack + Equipped dump
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	if pf then
		local pfVals = {}
		for _, ch in ipairs(pf:GetChildren()) do
			if ch:IsA("ValueBase") then
				table.insert(pfVals, ch.Name .. "=" .. tostring(ch.Value))
			end
		end
		table.sort(pfVals)
		table.insert(out, "[PlayerFolder] " .. table.concat(pfVals, " | "))
		local inv = pf:FindFirstChild("Inventory")
		if inv then
			local invItems = {}
			for _, ch in ipairs(inv:GetChildren()) do
				local valPart = ch:IsA("ValueBase") and ("=" .. tostring(ch.Value)) or ""
				table.insert(invItems, ch.Name .. "[" .. ch.ClassName .. "]" .. valPart .. fmtInstAttrs(ch))
			end
			table.insert(out, string.format("[PF.Inventory (%d)] %s", #invItems, table.concat(invItems, ", ")))
		end
	end
	local bpItems = {}
	local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
	if bp then
		for _, ch in ipairs(bp:GetChildren()) do
			table.insert(bpItems, ch.Name .. "[" .. ch.ClassName .. "]" .. fmtInstAttrs(ch))
		end
	end
	local eq = char and char:FindFirstChildOfClass("Tool")
	if eq then table.insert(bpItems, "EQUIPPED:" .. eq.Name .. fmtInstAttrs(eq)) end
	table.insert(out, string.format("[Backpack+Held (%d)] %s", #bpItems, table.concat(bpItems, ", ")))

	-- Lobby Mode Keychain / Collectible Audit
	if isInLobby() then
		local okT, allTags = pcall(function() return CollectionService:GetAllTags() end)
		if okT and type(allTags) == "table" then
			table.sort(allTags)
			table.insert(out, string.format("\n[Lobby CollectionService Tags (%d)] %s", #allTags, table.concat(allTags, ", ")))
		end
		local kcLines = {}
		for inst, info in pairs(State.lobbyKeychains) do
			if inst and inst.Parent then
				local p = info.part
				local ps = p and string.format("(%.0f,%.0f,%.0f)", p.Position.X, p.Position.Y, p.Position.Z) or "?"
				table.insert(kcLines, string.format("  KC: %s [%s] @ %s -> %s%s", info.label, inst.ClassName, ps, inst:GetFullName(), fmtInstAttrs(inst)))
			end
		end
		table.insert(out, string.format("[Detected Lobby Keychains/Pickups (%d)]", #kcLines))
		for i = 1, math.min(#kcLines, 35) do table.insert(out, kcLines[i]) end

		local pLines = {}
		for _, d in ipairs(Workspace:GetDescendants()) do
			if #pLines >= 45 then break end
			if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
				local ancP = d.Parent
				if ancP and not Players:GetPlayerFromCharacter(ancP:FindFirstAncestorOfClass("Model")) then
					if d:IsA("ProximityPrompt") then
						table.insert(pLines, string.format("  PROMPT[en=%s] act='%s' obj='%s' @ %s", tostring(d.Enabled), tostring(d.ActionText), tostring(d.ObjectText), ancP:GetFullName()))
					else
						table.insert(pLines, string.format("  CLICK @ %s", ancP:GetFullName()))
					end
				end
			end
		end
		table.insert(out, string.format("[Lobby Prompts & ClickDetectors Sample (%d)]", #pLines))
		for _, pl in ipairs(pLines) do table.insert(out, pl) end
	end

	-- Lighting & PostFX Audit (shows exact Atmosphere / FogEnd / Blur / DoF / Camera fog objects!)
	local lInfo = { string.format("Brightness=%.2f FogStart=%.0f FogEnd=%.0f Shadows=%s", Lighting.Brightness, Lighting.FogStart, Lighting.FogEnd, tostring(Lighting.GlobalShadows)) }
	for _, ch in ipairs(Lighting:GetChildren()) do
		if ch:IsA("Atmosphere") then
			table.insert(lInfo, string.format("Atmos:%s(Dens=%.2f Off=%.2f Haze=%.2f Glare=%.2f)", ch.Name, ch.Density, ch.Offset, ch.Haze, ch.Glare))
		elseif ch:IsA("PostEffect") then
			table.insert(lInfo, string.format("%s:%s(en=%s)", ch.ClassName, ch.Name, tostring(ch.Enabled)))
		elseif ch:IsA("Clouds") then
			table.insert(lInfo, string.format("Clouds:%s(en=%s cov=%.2f dens=%.2f)", ch.Name, tostring(ch.Enabled), ch.Cover, ch.Density))
		end
	end
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	if terr then
		for _, tc in ipairs(terr:GetChildren()) do
			if tc:IsA("Clouds") then
				table.insert(lInfo, string.format("TerrClouds:%s(en=%s cov=%.2f dens=%.2f)", tc.Name, tostring(tc.Enabled), tc.Cover, tc.Density))
			end
		end
	end
	local camSnap = Workspace.CurrentCamera
	if camSnap then
		for _, cc in ipairs(camSnap:GetChildren()) do
			table.insert(lInfo, "CamChild:" .. cc.Name .. "[" .. cc.ClassName .. "]")
			if cc:IsA("Folder") or cc:IsA("Model") then
				local subs = {}
				for _, d in ipairs(cc:GetDescendants()) do
					if #subs >= 25 then table.insert(subs, "...") break end
					local extra = d:IsA("BasePart") and string.format("(tr=%.2f sz=%.0fx%.0f)", d.Transparency, d.Size.X, d.Size.Y)
						or ((d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and string.format("(en=%s)", tostring(d.Enabled)) or "")
					table.insert(subs, d.Name .. "[" .. d.ClassName .. "]" .. extra)
				end
				table.insert(lInfo, "CamFolder[" .. cc.Name .. "]={" .. table.concat(subs, ", ") .. "}")
			end
		end
	end
	table.insert(out, "[Lighting & PostFX] " .. table.concat(lInfo, " | "))
	-- [Fog Hunter]: 1-shot check for non-Lighting volumetric fog (Workspace children, AddTempStuffHere, VoxelParticles, translucent parts/particles near camera, visible ScreenGuis)
	local fh = {}
	local skyObj = Lighting:FindFirstChildOfClass("Sky")
	if skyObj then table.insert(fh, "Sky:" .. skyObj.Name) end
	table.insert(fh, string.format("FogCol=(%.2f,%.2f,%.2f) Clock=%.1f Exp=%.2f EnvDiff=%.2f EnvSpec=%.2f", Lighting.FogColor.R, Lighting.FogColor.G, Lighting.FogColor.B, Lighting.ClockTime, Lighting.ExposureCompensation, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale))
	local wsList = {}
	for _, wch in ipairs(Workspace:GetChildren()) do
		if not IGNORE_WS[wch.Name] and #wsList < 20 then wsList[#wsList + 1] = wch.Name .. "[" .. wch.ClassName .. "]" end
	end
	table.insert(fh, "WS={" .. table.concat(wsList, ",") .. "}")
	for _, fnm in ipairs({ "AddTempStuffHere", "VoxelParticles" }) do
		local fObj = Workspace:FindFirstChild(fnm)
		if fObj then
			local fl = {}
			for _, d in ipairs(fObj:GetDescendants()) do
				if #fl >= 18 then fl[#fl + 1] = "..." break end
				fl[#fl + 1] = d.Name .. "[" .. d.ClassName .. "]" .. (d:IsA("BasePart") and string.format("(tr=%.2f)", d.Transparency) or (d:IsA("ParticleEmitter") and string.format("(en=%s,rate=%.0f)", tostring(d.Enabled), d.Rate) or ""))
			end
			table.insert(fh, fnm .. "={" .. table.concat(fl, ",") .. "}")
		end
	end
	if char then
		local cfx = {}
		for _, d in ipairs(char:GetDescendants()) do
			if (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Highlight") or (d:IsA("BasePart") and d.Transparency > 0 and d.Transparency < 1 and d.Size.Magnitude > 8)) and #cfx < 15 then
				cfx[#cfx + 1] = d.Name .. "[" .. d.ClassName .. "]@" .. (d.Parent and d.Parent.Name or "?")
			end
		end
		if #cfx > 0 then table.insert(fh, "CharFX={" .. table.concat(cfx, ",") .. "}") end
	end
	local pgF = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pgF then
		local visG = {}
		for _, g in ipairs(pgF:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "CsPressureCursorUnlocker" then
				local bigs = {}
				for _, ch in ipairs(g:GetChildren()) do
					if ch:IsA("GuiObject") and ch.Visible and ch.AbsoluteSize.X > 400 and ch.AbsoluteSize.Y > 300 and #bigs < 8 then
						local tr = ch:IsA("ImageLabel") and ch.ImageTransparency or ch.BackgroundTransparency
						bigs[#bigs + 1] = ch.Name .. "[" .. ch.ClassName .. string.format(",tr=%.2f]", tr)
					end
				end
				if #bigs > 0 then visG[#visG + 1] = g.Name .. ":{" .. table.concat(bigs, ",") .. "}" end
			end
		end
		if #visG > 0 then table.insert(fh, "VisGui={" .. table.concat(visG, "; ") .. "}") end
	end
	table.insert(out, "[Fog Hunter] " .. table.concat(fh, " | "))
	-- BoardPuzzle tile geometry dump (if inside a PipeBoardPuzzle room)
	local bpLines = {}
	for _, inst in ipairs(getInteractList()) do
		if inst:GetAttribute("InteractionType") == "BoardPuzzle" and inst:IsDescendantOf(Workspace) and #bpLines < 32 then
			local pt = getInteractPart(inst)
			local cf = pt and pt.CFrame or (inst:IsA("Model") and inst:GetPivot())
			local ps = cf and string.format("p=(%.1f,%.1f,%.1f) lv=(%.2f,%.2f,%.2f) rv=(%.2f,%.2f,%.2f)", cf.Position.X, cf.Position.Y, cf.Position.Z, cf.LookVector.X, cf.LookVector.Y, cf.LookVector.Z, cf.RightVector.X, cf.RightVector.Y, cf.RightVector.Z) or "?"
			local chNames = {}
			for _, c in ipairs(inst:GetChildren()) do chNames[#chNames + 1] = c.Name .. "[" .. c.ClassName .. "]" end
			table.insert(bpLines, string.format("  %s -> %s | %s%s | ch=[%s]", inst.Name, inst.Parent and inst.Parent:GetFullName() or "?", ps, fmtInstAttrs(inst), table.concat(chNames, ",")))
		end
	end
	if #bpLines > 0 then
		local bpMeta = {}
		local seenPF = {}
		for inst in pairs(PuzzleSet) do
			if inst and inst.Parent and inst:IsDescendantOf(Workspace) and not seenPF[inst.Parent] then
				seenPF[inst.Parent] = true
				local bm = inst.Parent.Parent or inst.Parent
				local gC, rC = 0, 0
				for _, d in ipairs(bm:GetDescendants()) do
					if d:IsA("BasePart") and (d.Material == Enum.Material.Neon or string.lower(d.Name):find("light", 1, true)) then
						if d.Color.G > d.Color.R + 0.14 and d.Color.G > 0.28 then gC = gC + 1
						elseif d.Color.R > d.Color.G + 0.14 and d.Color.R > 0.28 then rC = rC + 1 end
					end
				end
				bpMeta[#bpMeta + 1] = string.format("%s(G=%d,R=%d)", bm:GetFullName(), gC, rC)
			end
		end
		table.insert(out, string.format("[BoardPuzzle Tiles (%d) | Boards={%s}]\n%s", #bpLines, table.concat(bpMeta, ", "), table.concat(bpLines, "\n")))
	end
	local paRem = Events and Events:FindFirstChild("PlayAgain")
	local dBtns = {}
	if pgF then
		for _, g in ipairs(pgF:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "CsPressureCursorUnlocker" then
				for _, b in ipairs(g:GetDescendants()) do
					if b:IsA("GuiButton") and b.Visible and b.AbsoluteSize.X > 20 and #dBtns < 12 then
						local bt = b:IsA("TextButton") and b.Text or ""
						local bl = string.lower(b.Name .. " " .. bt)
						if bl:find("play", 1, true) or bl:find("again", 1, true) or bl:find("lobby", 1, true) or bl:find("revive", 1, true) or bl:find("skip", 1, true) or bl:find("retry", 1, true) then
							dBtns[#dBtns + 1] = b:GetFullName() .. "('" .. bt .. "')"
						end
					end
				end
			end
		end
	end
	table.insert(out, string.format("[PlayAgain Audit] Remote=%s | VisibleBtns={%s}", paRem and (paRem.Name .. "[" .. paRem.ClassName .. "]") or "nil", table.concat(dBtns, ", ")))
	if isInRun() and hrp then
		local nearDoors = {}
		for dInst in pairs(DoorSet) do
			if dInst and dInst.Parent and dInst:IsDescendantOf(Workspace) and not FnLoot.isDoorOpened(dInst) then
				local dp = getEntityPos(dInst)
				if dp then nearDoors[#nearDoors + 1] = { inst = dInst, dist = (hrp.Position - dp).Magnitude } end
			end
		end
		table.sort(nearDoors, function(a, b) return a.dist < b.dist end)
		local dAudit = {}
		for i = 1, math.min(3, #nearDoors) do
			local di = nearDoors[i].inst
			local pts = FnLoot.getDoorPoints(di)
			local lks = FnLoot.getAllDoorLocks(di)
			local pStrs, chStrs = {}, {}
			for _, pt in ipairs(pts) do pStrs[#pStrs + 1] = string.format("%s@(%.0f,%.0f,%.0f)", pt.part.Name, pt.pos.X, pt.pos.Y, pt.pos.Z) end
			for _, c in ipairs(di:GetChildren()) do if #chStrs < 12 then chStrs[#chStrs + 1] = c.Name .. "[" .. c.ClassName .. "]" end end
			dAudit[#dAudit + 1] = string.format("  %s(%s,%.0fm,locked=%s) pts(%d)=[%s] locks=%d ch=[%s]",
				di.Name, tostring(di:GetAttribute("InteractionType")), nearDoors[i].dist, tostring(FnLoot.isDoorLocked(di)),
				#pts, table.concat(pStrs, "; "), #lks, table.concat(chStrs, ","))
		end
		if #dAudit > 0 then table.insert(out, "[Door Audit]\n" .. table.concat(dAudit, "\n")) end
		local fDoor, fFarm, fEnter, fRooms = FnBot.findFrontierDoor()
		table.insert(out, string.format("[Bot Frontier Audit] Rooms=%d | NextDoor=%s(sign=%s,open=%s) | FarmRm=%s | EnterRm=%s | DodgeBonus=%.0fs | LopeeShield=%.1fs",
			fRooms and #fRooms or 0, fDoor and fDoor.Name or "nil", tostring(fDoor and FnLoot.getDoorSignNumber(fDoor)),
			tostring(fDoor and FnLoot.isDoorOpened(fDoor)), fFarm and fFarm.Name or "nil", fEnter and fEnter.Name or "nil",
			State.botRoomDodgeBonus or 0, math.max(0, (State.lopeeShieldUntil or 0) - os.clock())))
	end
	local eyeModels = {}
	for _, ch in ipairs(Workspace:GetChildren()) do
		if string.lower(ch.Name):find("eyefest", 1, true) then eyeModels[#eyeModels + 1] = "WS." .. ch.Name end
	end
	local hmEye = mc and State.hookedMainClients[mc] and State.hookedMainClients[mc].eyeEnts
	local hookedEyeList = {}
	if type(hmEye) == "table" then for k in pairs(hmEye) do hookedEyeList[#hookedEyeList + 1] = tostring(k) end end
	table.insert(out, string.format("[Eyefestation Audit] Active=%s | Count=%d | Hooked={%s} | ForceLook=(%.2f,%.2f) | WS={%s}",
		tostring(mc and mc.ActiveEyefestation), (mc and type(mc.Eyefestations) == "table") and #mc.Eyefestations or -1,
		table.concat(hookedEyeList, ","),
		(mc and mc.CameraModule and tonumber(mc.CameraModule.ForceLookX)) or 0,
		(mc and mc.CameraModule and tonumber(mc.CameraModule.ForceLookY)) or 0,
		table.concat(eyeModels, ",")))
	local hookedLe = {}
	if State.origHooks.localEntFns then
		for en, fns in pairs(State.origHooks.localEntFns) do
			local fl = {}
			for fn in pairs(fns) do fl[#fl + 1] = tostring(fn) end
			table.sort(fl)
			hookedLe[#hookedLe + 1] = tostring(en) .. "{" .. table.concat(fl, ",") .. "}"
		end
		table.sort(hookedLe)
	end
	local dmgHooks = {}
	if State.origHooks.localDmgFns then for k in pairs(State.origHooks.localDmgFns) do dmgHooks[#dmgHooks + 1] = tostring(k) end table.sort(dmgHooks) end
	local activeMons = {}
	for m in pairs(State.activeRushers) do
		if m and m.Parent then
			local rInfo = State.rusherInfo[m]
			activeMons[#activeMons + 1] = m.Name .. fmtInstAttrs(m) .. (rInfo and string.format("[stale=%s,rec=%s]", tostring(rInfo.stale), tostring(rInfo.receding)) or "")
		end
	end
	table.insert(out, string.format("[GodMode & Phase2 Audit] GodTag=%s | DmgImm=%s | PandeAttr=%s | DmgHooks={%s} | LocalEntHooks={%s} | ActiveRushers={%s}",
		tostring(localPlayer and CollectionService:HasTag(localPlayer, "GodMode")),
		tostring(mc and type(mc.LocalDamage) == "table" and mc.LocalDamage.DamageImunity),
		tostring(localPlayer and localPlayer:GetAttribute("PandeMinigame")),
		table.concat(dmgHooks, ","), table.concat(hookedLe, " | "), table.concat(activeMons, " ; ")))

	-- SoundService Groups & Sounds
	local sgList = {}
	for _, d in ipairs(SoundService:GetDescendants()) do
		if d:IsA("SoundGroup") then
			table.insert(sgList, string.format("Group:%s(vol=%.2f)", d:GetFullName(), d.Volume))
		elseif d:IsA("Sound") and (d.IsPlaying or d.Volume > 0) then
			table.insert(sgList, string.format("Snd:%s(id=%s play=%s v=%.2f grp=%s)",
				d.Name, tostring(d.SoundId), tostring(d.IsPlaying), d.Volume, d.SoundGroup and d.SoundGroup.Name or "nil"))
		end
	end
	table.insert(out, string.format("\n[SoundService (%d)] %s", #sgList, table.concat(sgList, " | ")))

	-- ALL Currently Playing Audible Sounds across Game (just like Hell on Earth!)
	local playing = {}
	local seenSnd = {}
	local sndRoots = {}
	local function addSndRoot(x) if x then sndRoots[#sndRoots + 1] = x end end
	addSndRoot(SoundService)
	addSndRoot(Workspace.CurrentCamera)
	addSndRoot(Workspace:FindFirstChild("GameplayFolder"))
	addSndRoot(localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui"))
	for _, root in ipairs(sndRoots) do
		if root then
			for _, s in ipairs(root:GetDescendants()) do
				if s:IsA("Sound") and s.IsPlaying and not seenSnd[s] then
					seenSnd[s] = true
					table.insert(playing, string.format("  PLAYING: %s | id=%s v=%.2f loop=%s grp=%s",
						s:GetFullName(), tostring(s.SoundId), s.Volume, tostring(s.Looped), s.SoundGroup and s.SoundGroup.Name or "nil"))
				end
			end
		end
	end
	for _, ch in ipairs(Workspace:GetChildren()) do
		if ch:IsA("Sound") and ch.IsPlaying and not seenSnd[ch] then
			seenSnd[ch] = true
			table.insert(playing, string.format("  PLAYING: %s | id=%s v=%.2f loop=%s grp=%s",
				ch:GetFullName(), tostring(ch.SoundId), ch.Volume, tostring(ch.Looped), ch.SoundGroup and ch.SoundGroup.Name or "nil"))
		end
	end
	table.insert(out, string.format("\n[Currently Playing Sounds (%d)]", #playing))
	for _, pl in ipairs(playing) do table.insert(out, pl) end

	-- Active Modifiers / Game State Attributes Snapshot
	local modDump = {}
	local gfSnap = Workspace:FindFirstChild("GameplayFolder")
	for _, holder in ipairs({ ReplicatedStorage, Workspace, gfSnap }) do
		if holder then
			local at = fmtInstAttrs(holder)
			if at ~= "" then table.insert(modDump, holder.Name .. at) end
		end
	end
	for _, root in ipairs({ ReplicatedStorage, gfSnap }) do
		if root then
			for _, ch in ipairs(root:GetChildren()) do
				local cl = string.lower(ch.Name)
				if cl:find("modif", 1, true) or cl:find("chaos", 1, true) or cl:find("mutat", 1, true) then
					local sub = {}
					for _, m in ipairs(ch:GetChildren()) do
						local vp = m:IsA("ValueBase") and ("=" .. tostring(m.Value)) or ""
						table.insert(sub, m.Name .. vp .. fmtInstAttrs(m))
					end
					table.insert(modDump, ch:GetFullName() .. fmtInstAttrs(ch) .. " [" .. table.concat(sub, ", ") .. "]")
				end
			end
		end
	end
	if #modDump > 0 then
		table.insert(out, "\n[Modifiers / State Attrs]\n  " .. table.concat(modDump, "\n  "))
	end

	-- ReplicatedStorage.Events Remote Names
	if Events then
		local evNames = {}
		for _, ch in ipairs(Events:GetChildren()) do
			if ch:IsA("RemoteEvent") or ch:IsA("RemoteFunction") then
				table.insert(evNames, ch.Name .. (State.damageRemotes[ch] and "[DMG]" or (State.changeHealthRemotes[ch] and "[HP]" or "")))
			end
		end
		table.sort(evNames)
		table.insert(out, string.format("\n[Events Remotes (%d)] %s", #evNames, table.concat(evNames, ", ")))
	end

	-- Interactable Samples
	local seenTypes = {}
	table.insert(out, "\n[Interact Samples]")
	for _, inst in ipairs(getInteractList()) do
		local it = tostring(inst:GetAttribute("InteractionType") or "nil")
		if it ~= "nil" then
			local key = it .. ":" .. inst.Name
			if not seenTypes[key] then
				seenTypes[key] = true
				table.insert(out, "  " .. it .. ": " .. inst:GetFullName() .. fmtInstAttrs(inst))
			end
		end
	end
	if #State.errorLog > 0 then
		table.insert(out, "\n[Console Warnings/Errors (" .. #State.errorLog .. " unique)]")
		for _, line in ipairs(State.errorLog) do table.insert(out, "  " .. line) end
	end
	return out
end

local function buildFullDiagnosticText()
	local lines = buildSnapshotLines()
	if #State.liveLogs > 0 then
		table.insert(lines, string.format("\n=== LIVE RECORDING (%d unique | %d dupes removed) ===", #State.liveLogs, State.liveDupesTotal))
		for _, entry in ipairs(State.liveLogs) do
			local cnt = State.liveCounts[entry.sig] or 1
			if cnt > 1 then
				table.insert(lines, string.format("[%s] %s [x%d]", entry.t, entry.text, cnt))
			else
				table.insert(lines, string.format("[%s] %s", entry.t, entry.text))
			end
		end
	end
	return table.concat(lines, "\n"), #lines
end

local function runPressureScan()
	local full, lineCount = buildFullDiagnosticText()
	ScanUI.box.Text = #full > 12000 and ("...(preview shows tail; full " .. lineCount .. " lines in clipboard & pressure_diag.txt)...\n" .. string.sub(full, -11500)) or full
	ScanUI.status.Text = string.format("Ready: %d unique (%d dupes cut) -> COPY LOG", #State.liveLogs, State.liveDupesTotal)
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
		if not okS or type(rawSrc) ~= "string" then
			return nil, tostring(rawSrc)
		end
		local fn, err = loadstring(rawSrc)
		if type(fn) ~= "function" then
			return nil, tostring(err)
		end
		winduiFactory = fn
	end
	local okW, lib = pcall(winduiFactory)
	if not okW or type(lib) ~= "table" then
		return nil, tostring(lib)
	end
	WindUI = lib
	return WindUI
end

do
	local lib, err = loadFreshWindUI()
	if not lib then
		warn("[Hadal Pressure] Failed to load WindUI:", tostring(err))
		return
	end
end

local function isUiSyncGuarded()
	return isSyncingUI or (os.clock() < State.syncGuardUntil)
end

local function syncWindUIFromConfig()
	if isSyncingUI or State.unloaded then return end
	isSyncingUI = true
	State.syncGuardUntil = os.clock() + 0.65
	task.spawn(function()
		for idx, fn in ipairs(uiSyncers) do
			if State.unloaded then break end
			State.syncGuardUntil = os.clock() + 0.35
			pcall(fn)
			if idx % 14 == 0 then task.wait() end
		end
		isSyncingUI = false
	end)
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

-- === LOBBY SHIFTLOCK GUARD + GUARANTEED MENU HOTKEY (FIXES RightShift IN LOBBY!) ===
local function stripMenuKeyFromBoundKeys(bk)
	if not (bk and bk:IsA("StringValue")) then return false end
	if not State.origBoundKeysObj then
		State.origBoundKeysObj = bk
		State.origBoundKeysVal = bk.Value
		addConn(bk:GetPropertyChangedSignal("Value"):Connect(function()
			if State.unloaded then return end
			local kn = Config.menuKey and Config.menuKey.Name or "RightShift"
			if bk.Value:find(kn, 1, true) then stripMenuKeyFromBoundKeys(bk) end
		end))
	end
	local kn = Config.menuKey and Config.menuKey.Name or "RightShift"
	local baseVal = State.origBoundKeysVal or bk.Value
	local kept = {}
	for part in string.gmatch(baseVal, "[^,%s]+") do
		if part ~= kn then kept[#kept + 1] = part end
	end
	local targetVal = table.concat(kept, ",")
	if bk.Value ~= targetVal then bk.Value = targetVal end
	return true
end

local function syncShiftLockGuard()
	local found = false
	pcall(function()
		local ps = localPlayer and (localPlayer:FindFirstChildOfClass("PlayerScripts") or localPlayer:FindFirstChild("PlayerScripts"))
		if not ps then return end
		local bk = ps:FindFirstChild("BoundKeys", true)
		if bk and bk:IsA("StringValue") then found = stripMenuKeyFromBoundKeys(bk) end
	end)
	return found
end

task.spawn(function()
	local ps = localPlayer and (localPlayer:FindFirstChildOfClass("PlayerScripts") or localPlayer:WaitForChild("PlayerScripts", 15))
	if ps and not State.unloaded then
		addConn(ps.DescendantAdded:Connect(function(d)
			if not State.unloaded and d.Name == "BoundKeys" and d:IsA("StringValue") then
				task.defer(stripMenuKeyFromBoundKeys, d)
			end
		end))
	end
	for _ = 1, 20 do
		if State.unloaded then break end
		if syncShiftLockGuard() then break end
		task.wait(0.5)
	end
end)

-- Fallback Menu Hotkey: handles RightShift even if Roblox Lobby ShiftLock / CoreGui marks gp=true!
addConn(UIS.InputBegan:Connect(function(inp, gp)
	if State.unloaded or not activeWindow or UIS:GetFocusedTextBox() then return end
	if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local targetKey = Config.menuKey or Enum.KeyCode.RightShift
	if inp.KeyCode ~= targetKey then return end
	local now = os.clock()
	if (now - (State.lastMenuToggleAt or 0)) < 0.18 then return end
	local wasOpen = isWindWindowOpen()
	if gp then
		State.lastMenuToggleAt = now
		setMenuOpen(not wasOpen)
	else
		-- Let WindUI toggle first; if it did not respond within 0.05s, toggle directly!
		task.delay(0.05, function()
			if State.unloaded or not activeWindow then return end
			if isWindWindowOpen() == wasOpen and (os.clock() - (State.lastMenuToggleAt or 0)) >= 0.04 then
				State.lastMenuToggleAt = os.clock()
				setMenuOpen(not wasOpen)
			end
		end)
	end
end))

local function startLiveScanner()
	stopLiveScanner()
	table.clear(State.liveLogs)
	table.clear(State.liveIndexByKey)
	table.clear(State.liveCounts)
	State.liveDupesTotal = 0
	State.liveActive = true
	setScannerCompact(true)
	setMenuOpen(false)
	ScanUI.status.Text = "LIVE ON (Infinite + Auto-Dedup) | 0 events"



	table.insert(State.liveConns, ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
		if not State.liveActive or plr ~= localPlayer then return end
		local parent = prompt.Parent
		local model = parent and parent:FindFirstAncestorOfClass("Model") or parent
		local target = model or parent
		local childrenInfo = {}
		if target then
			for _, ch in ipairs(target:GetChildren()) do
				if ch:IsA("ValueBase") then
					table.insert(childrenInfo, ch.Name .. "=" .. tostring(ch.Value))
				elseif ch:IsA("RemoteEvent") or ch:IsA("RemoteFunction") then
					table.insert(childrenInfo, ch.Name .. "[" .. ch.ClassName:sub(1, 2) .. "]")
				end
			end
		end
		local tName = target and target.Name or "?"
		local tAttrs = fmtInstAttrs(target)
		local sig = string.format("PTRIG|%s|%s|%s|%s", tostring(prompt.ActionText), tostring(prompt.ObjectText), tName, tAttrs)
		liveLog(string.format("PROMPT_TRIG: %s | Act='%s' Obj='%s' | Target=%s%s | Children=[%s]",
			prompt:GetFullName(), tostring(prompt.ActionText), tostring(prompt.ObjectText),
			tName, tAttrs, table.concat(childrenInfo, ", ")), sig)
	end))

	table.insert(State.liveConns, ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, plr)
		if not State.liveActive or plr ~= localPlayer then return end
		local target = prompt.Parent and (prompt.Parent:FindFirstAncestorOfClass("Model") or prompt.Parent)
		local tName = target and target.Name or "?"
		local tAttrs = fmtInstAttrs(target)
		local sig = string.format("PHOLD|%.1f|%s|%s|%s", prompt.HoldDuration, tostring(prompt.ActionText), tName, tAttrs)
		liveLog(string.format("PROMPT_HOLD(%.1fs): %s | Target=%s%s",
			prompt.HoldDuration, prompt:GetFullName(), tName, tAttrs), sig)
	end))

	local function watchLiveSound(snd)
		if not (snd and snd:IsA("Sound")) then return end
		local grpName = snd.SoundGroup and snd.SoundGroup.Name or "nil"
		local sig = "SND|" .. snd.Name .. "|" .. tostring(snd.SoundId) .. "|" .. grpName
		if snd.IsPlaying then
			liveLog(string.format("SOUND: %s | id=%s vol=%.2f grp=%s", snd:GetFullName(), tostring(snd.SoundId), snd.Volume, grpName), sig)
		end
		table.insert(State.liveConns, snd.Played:Connect(function()
			if State.liveActive then
				local gn = snd.SoundGroup and snd.SoundGroup.Name or "nil"
				liveLog(string.format("SOUND_PLAY: %s | id=%s vol=%.2f grp=%s", snd:GetFullName(), tostring(snd.SoundId), snd.Volume, gn), sig)
			end
		end))
	end
	for _, root in ipairs({ Workspace, SoundService, Workspace.CurrentCamera, localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui") }) do
		if root then
			table.insert(State.liveConns, root.DescendantAdded:Connect(function(d)
				if State.liveActive and d:IsA("Sound") then watchLiveSound(d) end
			end))
		end
	end
	-- Hook already-existing sounds in SoundService / PlayerGui / CurrentCamera
	for _, root in ipairs({ SoundService, Workspace.CurrentCamera, localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui") }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Sound") then watchLiveSound(d) end
			end
		end
	end
	-- Watch PlayerFolder & Inventory changes (shows exact names/values of KeyCards, CodeBreacher, Batteries, NeoStyk)
	local pfLive = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	if pfLive then
		local invLive = pfLive:FindFirstChild("Inventory")
		if invLive then
			table.insert(State.liveConns, invLive.ChildAdded:Connect(function(ch)
				if State.liveActive then
					local vp = ch:IsA("ValueBase") and ("=" .. tostring(ch.Value)) or ""
					liveLog("INV_ADD: " .. ch.Name .. "[" .. ch.ClassName .. "]" .. vp .. fmtInstAttrs(ch), "INVADD|" .. ch.Name .. vp)
				end
			end))
		end
		for _, ch in ipairs(pfLive:GetChildren()) do
			if ch:IsA("IntValue") or ch:IsA("NumberValue") then
				table.insert(State.liveConns, ch.Changed:Connect(function(nv)
					if State.liveActive then
						liveLog(string.format("PF_VAL: %s=%s", ch.Name, tostring(nv)), "PFVAL|" .. ch.Name .. "|" .. tostring(nv))
					end
				end))
			end
		end
	end
	-- Watch Abomination / Chase / Water / Sound remotes
	if Events then
		for _, evName in ipairs({ "Chase", "ChaseFunction", "InWater", "ForceUnswim", "PlaySound", "ReplicateSound", "AmbienceSound", "Ambience" }) do
			local ev = Events:FindFirstChild(evName)
			if ev and ev:IsA("RemoteEvent") then
				table.insert(State.liveConns, ev.OnClientEvent:Connect(function(a1, a2)
					if State.liveActive then
						liveLog(string.format("EVT_%s: %s | %s", evName, tostring(a1), tostring(a2)), "EVT|" .. evName .. "|" .. tostring(a1))
					end
				end))
			end
		end
	end

	local crouchVal = localPlayer and localPlayer:FindFirstChild("Crouching")
	if crouchVal and crouchVal:IsA("BoolValue") then
		table.insert(State.liveConns, crouchVal:GetPropertyChangedSignal("Value"):Connect(function()
			if State.liveActive then
				local _, _, hum = getRoot()
				local mc = resolveMainClient()
				local ws = hum and math.floor(hum.WalkSpeed * 10 + 0.5) / 10 or -1
				local cws = mc and mc.CameraModule and mc.CameraModule.CrouchWalkSpeed or -1
				local sig = string.format("CROUCH|%s|%.1f|%s", tostring(crouchVal.Value), ws, tostring(cws))
				liveLog(string.format("CROUCH=%s | HumWS=%.1f | CrouchWalkSpeed=%s", tostring(crouchVal.Value), ws, tostring(cws)), sig)
			end
		end))
	end

	table.insert(State.liveConns, CollectionService:GetInstanceAddedSignal("Interact"):Connect(function(inst)
		if State.liveActive then
			local at = fmtInstAttrs(inst)
			local sig = "INT|" .. inst.Name .. "|" .. at
			liveLog("NEW_INTERACT: " .. inst:GetFullName() .. at, sig)
		end
	end))
	table.insert(State.liveConns, Workspace.ChildAdded:Connect(function(ch)
		if State.liveActive and not IGNORE_WS[ch.Name] then
			local at = fmtInstAttrs(ch)
			local sig = "WSSPAWN|" .. ch.ClassName .. "|" .. ch.Name .. "|" .. at
			liveLog("WS_SPAWN: " .. ch.Name .. " [" .. ch.ClassName .. "]" .. at, sig)
		end
	end))
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local roomsFolder = gf and gf:FindFirstChild("Rooms")
	if roomsFolder then
		table.insert(State.liveConns, roomsFolder.ChildAdded:Connect(function(rm)
			if State.liveActive then
				local at = fmtInstAttrs(rm)
				liveLog("ROOM_ADDED: " .. rm.Name .. at, "ROOM|" .. rm.Name .. "|" .. at)
			end
		end))
	end
	if localPlayer then
		table.insert(State.liveConns, localPlayer.AttributeChanged:Connect(function(attrName)
			if State.liveActive then
				local val = tostring(localPlayer:GetAttribute(attrName))
				liveLog(string.format("LP_ATTR: %s=%s", attrName, val), "LPATTR|" .. attrName .. "|" .. val)
			end
		end))
	end

	task.spawn(function()
		local lastFlush = os.clock()
		while State.liveActive and not State.unloaded do
			ScanUI.status.Text = string.format("LIVE ON | Unique: %d (Dupes cut: %d) | RightShift->COPY", #State.liveLogs, State.liveDupesTotal)
			if writefile and (os.clock() - lastFlush) >= 15 then
				lastFlush = os.clock()
				local full = buildFullDiagnosticText()
				pcall(writefile, "pressure_diag.txt", full)
			end
			task.wait(0.6)
		end
	end)
end

addConn(ScanUI.btnLive.MouseButton1Click:Connect(function()
	local now = os.clock()
	if (State.liveActive or #State.liveLogs > 0) and now >= State.liveConfirmUntil then
		State.liveConfirmUntil = now + 3.5
		ScanUI.btnLive.Text = "SURE? WIPE"
		ScanUI.btnLive.BackgroundColor3 = Color3.fromRGB(205, 115, 30)
		ScanUI.status.Text = "Press START LIVE again within 3s to wipe & restart (or press COPY LOG!)"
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
		local prevFull = buildFullDiagnosticText()
		pcall(writefile, "pressure_diag_backup.txt", prevFull)
	end
	startLiveScanner()
end))
addConn(ScanUI.btnSpy.MouseButton1Click:Connect(function()
	if State.spyAllRemotes then
		stopRemoteSpy()
		ScanUI.status.Text = string.format("SPY OFF | Captured: %d unique -> COPY LOG", #State.liveLogs)
	else
		startRemoteSpy()
		setScannerCompact(true)
	end
end))
addConn(ScanUI.btnScan.MouseButton1Click:Connect(function()
	stopLiveScanner()
	setScannerCompact(false)
	runPressureScan()
end))
addConn(ScanUI.btnCopy.MouseButton1Click:Connect(function()
	stopLiveScanner()
	setScannerCompact(false)
	local full = runPressureScan()
	local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if clip then pcall(clip, full) end
	if writefile then pcall(writefile, "pressure_diag.txt", full) end
end))
addConn(ScanUI.btnMin.MouseButton1Click:Connect(function() setScannerCompact(not ScanUI.compact) end))
addConn(ScanUI.btnClose.MouseButton1Click:Connect(function()
	stopLiveScanner()
	scanWin.Visible = false
end))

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

-- === CURSOR UNLOCKER (ONLY WHEN WINDUI MENU IS OPEN) ===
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
	local want = isWindWindowOpen()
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

-- === FLY ENGINE (CLEAN — NEVER CORRUPTS Swimming.BodyGyro OR WATER/GLIDER PHYSICS!) ===
local function restoreLandPhysics(hrp, hum, mc)
	local stillSwimming = mc and type(mc.Swimming) == "table" and (mc.Swimming.State == true or mc.Swimming.Glider == true or mc.Swimming.GliderActive == true)
	if hrp and hrp.Parent and not stillSwimming then
		pcall(function()
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			if hrp.CFrame.UpVector.Y < 0.85 then
				local lv = hrp.CFrame.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				hrp.CFrame = flat.Magnitude > 0.01 and CFrame.lookAt(hrp.Position, hrp.Position + flat) or CFrame.new(hrp.Position)
			end
		end)
	end
	if hum and hum.Parent and not stillSwimming then
		pcall(function()
			hum.PlatformStand = false
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.Physics then
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end
		end)
	end
end

local function restorePausedFlyMovers(stillSwimmingOrGlider)
	for mover, saved in pairs(State.flyPausedMovers) do
		if mover and mover.Parent then
			pcall(function()
				if saved.kind == "enabled" then
					mover.Enabled = stillSwimmingOrGlider == true
				elseif saved.kind == "maxforce" then
					mover.MaxForce = stillSwimmingOrGlider and saved.val or Vector3.zero
				elseif saved.kind == "maxtorque" then
					mover.MaxTorque = stillSwimmingOrGlider and saved.val or Vector3.zero
				end
			end)
		end
	end
	table.clear(State.flyPausedMovers)
end

local function pauseMoverForFly(mover)
	if not (mover and mover.Parent) then return end
	if mover == State.flyBV or mover == State.botBV or mover == State.safeZeroVel then return end
	if mover:IsA("LinearVelocity") or mover:IsA("AlignOrientation") or mover:IsA("AlignPosition") or mover:IsA("VectorForce") then
		if mover.Enabled then
			if not State.flyPausedMovers[mover] then
				State.flyPausedMovers[mover] = { kind = "enabled" }
			end
			mover.Enabled = false
		end
	elseif mover:IsA("BodyVelocity") then
		if mover.MaxForce.Magnitude > 0 then
			if not State.flyPausedMovers[mover] then
				State.flyPausedMovers[mover] = { kind = "maxforce", val = mover.MaxForce }
			end
			mover.MaxForce = Vector3.zero
		end
	elseif mover:IsA("BodyGyro") then
		if mover.MaxTorque.Magnitude > 0 then
			if not State.flyPausedMovers[mover] then
				State.flyPausedMovers[mover] = { kind = "maxtorque", val = mover.MaxTorque }
			end
			mover.MaxTorque = Vector3.zero
		end
	end
end

local function stopFly()
	State.flyPos = nil
	if State.flyBV and State.flyBV.Parent then pcall(function() State.flyBV:Destroy() end) end
	if State.flyBG and State.flyBG.Parent then pcall(function() State.flyBG:Destroy() end) end
	State.flyBV, State.flyBG = nil, nil
	local mc = resolveMainClient()
	local char, hrp, hum = getRoot()
	local hasGliderObj = false
	if char then
		for _, ch in ipairs(char:GetChildren()) do
			if string.lower(ch.Name):find("glider", 1, true) then hasGliderObj = true break end
		end
	end
	local stillSwimming = hasGliderObj or (mc and type(mc.Swimming) == "table" and (mc.Swimming.State == true or mc.Swimming.Glider == true or mc.Swimming.GliderActive == true))
	if State.flyPausedSwimVel and State.flyPausedSwimVel.Parent then
		pcall(function() State.flyPausedSwimVel.Enabled = stillSwimming end)
	end
	State.flyPausedSwimVel = nil
	restorePausedFlyMovers(stillSwimming)
	restoreLandPhysics(hrp, hum, mc)
end

local function setFlyEnabled(enabled)
	Config.flyEnabled = enabled == true
	if not Config.flyEnabled or not isInRun() then
		stopFly()
	else
		local _, hrp = getRoot()
		if hrp then
			State.flyPos = hrp.Position
			local lv = hrp.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			if flat.Magnitude > 0.05 then State.flyYawCF = CFrame.lookAt(Vector3.zero, flat) end
		end
	end
end

do
	local flyWallRay = RaycastParams.new()
	flyWallRay.FilterType = Enum.RaycastFilterType.Exclude
	flyWallRay.IgnoreWater = true

	-- Kinematic Zero-Inertia CFrame Fly (runs RIGHT BEFORE CameraModule -> 0 slide, 0 drift, 0 camera-pitch launch!)
	bindStep("CsPressureFlyLoop", Enum.RenderPriority.Camera.Value - 5, function(dt)
		if State.unloaded or not Config.flyEnabled then return end
		if not isInRun() then
			if State.flyBV or State.flyBG or State.flyPos then stopFly() end
			return
		end
		local char, hrp, hum = getRoot()
		local cam = Workspace.CurrentCamera
		if not (char and hrp and cam) then State.flyPos = nil return end

		local mc = resolveMainClient()
		if (Config.afkBotEnabled and State.botHoldPos and not State.botSuiciding) or State.isAvoiding or State.isReturning or (mc and (mc.LockerState or mc.IsTeleporting)) or FnSafe.isEffectivelyDead(mc) then
			State.flyPos = nil
			if State.flyBV and State.flyBV.Parent then State.flyBV.Velocity = Vector3.zero end
			return
		end

		-- Non-destructively pause Pressure's Swimming & Glider movers while Fly is active (cleanly restored when Fly turns OFF!)
		if mc and type(mc.Swimming) == "table" then
			if typeof(mc.Swimming.BodyVel) == "Instance" then pauseMoverForFly(mc.Swimming.BodyVel) end
			if typeof(mc.Swimming.BodyGyro) == "Instance" then pauseMoverForFly(mc.Swimming.BodyGyro) end
		end
		for _, ch in ipairs(hrp:GetChildren()) do
			if ch ~= State.flyBV and ch ~= State.botBV and ch ~= State.safeZeroVel then
				pauseMoverForFly(ch)
			end
		end

		-- Pure gravity-cancel lock ONLY (Velocity is ALWAYS Vector3.zero -> zero inertia, zero BodyGyro torque!)
		if State.flyBG and State.flyBG.Parent then pcall(function() State.flyBG:Destroy() end) State.flyBG = nil end
		if not (State.flyBV and State.flyBV.Parent == hrp) then
			if State.flyBV and State.flyBV.Parent then pcall(function() State.flyBV:Destroy() end) end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "CsPressureFlyHold"
			bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
			bv.P = 1e6
			bv.Velocity = Vector3.zero
			bv.Parent = hrp
			State.flyBV = bv
		else
			State.flyBV.Velocity = Vector3.zero
		end

		if hrp.Anchored and not Workspace:FindFirstChild("EntrySubmarine") then
			hrp.Anchored = false
		end
		if hum then hum.PlatformStand = true end

		-- Sync target position on first frame or after any external teleport (Safe Zone / Unstuck / Room warp)
		if not State.flyPos or (hrp.Position - State.flyPos).Magnitude > 22 then
			State.flyPos = hrp.Position
		end

		-- Compute stable upright yaw (ignores extreme up/down pitch so looking straight down at a card NEVER flips!)
		local camLook = cam.CFrame.LookVector
		local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
		if flatLook.Magnitude > 0.15 then
			State.flyYawCF = CFrame.lookAt(Vector3.zero, flatLook)
		end
		local camRight = cam.CFrame.RightVector
		local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
		local rightDir = flatRight.Magnitude > 0.05 and flatRight.Unit or State.flyYawCF.RightVector
		local fwdDir = Config.flyFlatMove and State.flyYawCF.LookVector or camLook

		local move = Vector3.zero
		if not UIS:GetFocusedTextBox() then
			if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + fwdDir end
			if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - fwdDir end
			if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + rightDir end
			if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - rightDir end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) then
				move = move - Vector3.new(0, 1, 0)
			end
		end

		if move.Magnitude > 0.01 then
			local step = move.Unit * (Config.flySpeed * math.min(dt or 0.016, 0.05))
			if not Config.noClip then
				local gf = Workspace:FindFirstChild("GameplayFolder")
				local charsF = gf and gf:FindFirstChild("Characters")
				flyWallRay.FilterDescendantsInstances = charsF and { char, charsF } or { char }
				local hit = Workspace:Raycast(State.flyPos, step.Unit * (step.Magnitude + 1.35), flyWallRay)
				if hit and hit.Instance and hit.Instance.CanCollide then
					local into = step:Dot(hit.Normal)
					if into < 0 then step = step - hit.Normal * into end
				end
			end
			State.flyPos = State.flyPos + step
		end

		local targetCF = CFrame.new(State.flyPos) * State.flyYawCF
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCF
	end)
end

addConn(UIS.InputBegan:Connect(function(inp, gp)
	if gp or State.unloaded or not isInRun() or UIS:GetFocusedTextBox() then return end
	if inp.UserInputType == Enum.UserInputType.Keyboard then
		if Config.flyKey and inp.KeyCode == Config.flyKey then
			setFlyEnabled(not Config.flyEnabled)
			notifyUser("Fly", Config.flyEnabled and "ON" or "OFF", "wind", 2)
		elseif Config.botKey and inp.KeyCode == Config.botKey then
			FnBot.setEnabled(not Config.afkBotEnabled)
			syncWindUIFromConfig()
		end
	end
end))

-- === COMPLETE NODE MONSTER / RUSHER DETECTION (MAIN + RIDGE + ENDLESS + RAVEYARD + BREAKLIGHTSCHANCE!) ===
local RUSHER_NAMES = {
	Angler = true, Blitz = true, Pinkie = true, Froger = true, Chainsmoker = true,
	RidgeAngler = true, RidgeBlitz = true, RidgePinkie = true, RidgeFroger = true, RidgeChainsmoker = true,
	Pandemonium = true, Harbinger = true, DeathAngel = true, Pipsqueak = true,
	A60 = true, ["A-60"] = true, MultiMonster = true, ["Multi-Monster"] = true,
	A200 = true, ["A-200"] = true, A80 = true, ["A-80"] = true,
	Rusher = true, Ambuscade = true, Ambush = true, Rebound = true, Runner = true,
	Bleach = true, Mirage = true, LightsOut = true, WitchingHour = true, LegacyAngler = true,
	Anglemonium = true, Blitzemonium = true, Frogermonium = true, Pinkimonium = true, Pandesmoker = true,
	Skelepede = true, Bouncer = true, Witch = true, Rebarb = true,
}

local function isA200Monster(inst)
	if not inst then return false end
	local low = string.lower(inst.Name)
	return low:find("a200", 1, true) ~= nil or low:find("a-200", 1, true) ~= nil
		or low:find("a80", 1, true) ~= nil or low:find("a-80", 1, true) ~= nil
end

local function isSightBasedNodeMonster(inst)
	if not inst then return false end
	local low = string.lower(inst.Name)
	return low:find("pandemonium", 1, true) ~= nil or low:find("monium", 1, true) ~= nil
		or low:find("pandesmoker", 1, true) ~= nil or low:find("harbinger", 1, true) ~= nil
		or low:find("deathangel", 1, true) ~= nil or low:find("death angel", 1, true) ~= nil
		or low:find("pipsqueak", 1, true) ~= nil
end

local triggerInstantSkyAvoid = nil

local function isRushingMonster(inst)
	if not inst or not inst.Parent or IGNORE_WS[inst.Name] then return false end
	if inst:IsA("Sound") or inst:IsA("Explosion") or inst.Name == "NewDeathCutsceneModel" then return false end
	if State.activeRushers[inst] then return true end
	-- 100% future-proof: EVERY node monster/rusher in Pressure (incl. Harbinger, Death Angel, Pipsqueak, Ridge*, Rusher, Ambuscade, A-60, A-200) carries BreakLightsChance or ClientNodeMonster!
	if inst:GetAttribute("BreakLightsChance") ~= nil then return true end
	if CollectionService:HasTag(inst, "ClientNodeMonster") then return true end
	if RUSHER_NAMES[inst.Name] then return true end
	local low = string.lower(inst.Name)
	if low:find("deathangel", 1, true) or low:find("death angel", 1, true) or low:find("harbinger", 1, true)
		or low:find("multimonster", 1, true) or low:find("multi-monster", 1, true)
		or low:find("ambuscade", 1, true) or low:find("pipsqueak", 1, true) then
		return true
	end
	for k in pairs(RUSHER_NAMES) do
		if string.find(inst.Name, k, 1, true) then return true end
	end
	return false
end

local MonAudio = {
	IDS = {
		Beep = "rbxassetid://94201020635639",
		Alert = "rbxassetid://103546344428364",
		Siren = "rbxassetid://18221493164",
	},
}

function MonAudio.playBeep()
	if State.unloaded or not Config.monsterAlertBeep then return end
	local id = MonAudio.IDS[Config.monsterAlertSound] or MonAudio.IDS.Beep
	local vol = math.clamp((tonumber(Config.monsterAlertVol) or 100) / 100, 0.05, 3)
	pcall(function()
		local s = Instance.new("Sound")
		s.Name = "CsPressureAlertSnd"
		s.SoundId = id
		s.Volume = vol
		s.Looped = false
		s.Parent = SoundService
		s:Play()
		task.delay(3.5, function()
			if s and s.Parent then pcall(function() s:Destroy() end) end
		end)
	end)
end

function MonAudio.boostSound(snd)
	if not (snd and snd:IsA("Sound")) then return end
	if State.monOrigAudio[snd] == nil then
		State.monOrigAudio[snd] = {
			vol = snd.Volume,
			maxD = snd.RollOffMaxDistance,
			minD = snd.RollOffMinDistance,
			mode = snd.RollOffMode,
		}
	end
	local orig = State.monOrigAudio[snd]
	if orig.vol <= 0 and snd.Volume > 0 then
		orig.vol = snd.Volume
	end
	if Config.monsterAudioBoost then
		local mult = math.clamp((tonumber(Config.monsterVolumePct) or 150) / 100, 0, 5)
		local hearD = math.clamp(tonumber(Config.monsterHearDist) or 1200, 150, 2500)
		local baseVol = math.max(orig.vol, 0.5)
		local targetVol = math.clamp(baseVol * mult, 0, 10)
		pcall(function()
			if snd.RollOffMaxDistance ~= hearD then snd.RollOffMaxDistance = hearD end
			local minD = math.max(orig.minD, math.floor(hearD * 0.18))
			if snd.RollOffMinDistance ~= minD then snd.RollOffMinDistance = minD end
			if snd.RollOffMode ~= Enum.RollOffMode.LinearSquare then snd.RollOffMode = Enum.RollOffMode.LinearSquare end
			if snd.Volume < targetVol * 0.9 or mult == 0 then
				snd.Volume = targetVol
			end
		end)
	else
		pcall(function()
			snd.Volume = orig.vol
			snd.RollOffMaxDistance = orig.maxD
			snd.RollOffMinDistance = orig.minD
			snd.RollOffMode = orig.mode
		end)
	end
end

function MonAudio.boostEntity(inst)
	if not (inst and inst.Parent) then return end
	if inst:IsA("Sound") then
		MonAudio.boostSound(inst)
		return
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("Sound") then
			MonAudio.boostSound(d)
		end
	end
end

function MonAudio.refreshAll()
	for inst in pairs(State.activeRushers) do
		if inst and inst.Parent then
			MonAudio.boostEntity(inst)
		end
	end
end

local function updateRusherTrack(inst, refPos, now)
	local info = State.rusherInfo[inst]
	if not info then
		info = { spawnDist = nil, lastDist = nil, lastPos = nil, lastMovedAt = now, lastCheckAt = 0, receding = false, stale = false, isFrontSpawn = false, spawnedAt = now }
		State.rusherInfo[inst] = info
	end
	local mp = getEntityPos(inst)
	if not (mp and refPos) or mp.Magnitude < 5 then return info, nil end
	local d = (refPos - mp).Magnitude
	if info.spawnDist == nil then
		info.spawnDist = d
		info.lastDist = d
		info.lastPos = mp
		info.lastMovedAt = now
		info.lastCheckAt = now
		-- Node spawned within frontSpawnDist (default 220m) => Front-Spawn right ahead of player!
		local frontLim = Config.frontSpawnDist or 220
		info.isFrontSpawn = (d <= frontLim)
	elseif (now - info.lastCheckAt) >= 0.08 then
		local moveVec = info.lastPos and (mp - info.lastPos) or Vector3.zero
		local moveMag = moveVec.Magnitude
		if moveMag > 1.0 then
			info.lastPos = mp
			info.lastMovedAt = now
			info.stale = false
			-- Use MONSTER velocity vector toward player (immune to AFK Bot teleports changing d!)
			local toPlr = refPos - mp
			local toMag = toPlr.Magnitude
			if toMag > 1.0 then
				local approach = moveVec:Dot(toPlr / toMag)
				if approach > 0.6 then
					info.receding = false
				elseif approach < -0.6 then
					info.receding = true
				end
			end
		elseif (now - (info.lastMovedAt or now)) >= 4.5 then
			-- ONLY truly stationary/stuck monsters (>4.5s without moving) are marked stale; rebounds immediately un-stale on movement!
			info.stale = true
		end
		info.lastDist = d
		info.lastCheckAt = now
	end
	return info, d
end

local function registerMonster(inst, label)
	if not inst or IGNORE_WS[inst.Name] then return end
	local isRush = false
	if isA200Monster(inst) then
		State.activeA200[inst] = true
		State.activeRushers[inst] = true
		isRush = true
	elseif isRushingMonster(inst) or label == "EntityIndicator" or label == "A60" then
		State.activeRushers[inst] = true
		isRush = true
	end
	if isRush then
		-- Pre-register any attack/kill RemoteEvents inside spawned monster model for GodMode __namecall!
		if inst:IsA("Instance") then
			task.defer(function()
				if not (inst and inst.Parent) then return end
				for _, dRem in ipairs(inst:GetDescendants()) do
					if dRem:IsA("RemoteEvent") or dRem:IsA("RemoteFunction") then
						local rl = string.lower(dRem.Name)
						if rl ~= "detectlight" then
							State.damageRemotes[dRem] = true
						end
					end
				end
			end)
		end
		local _, hrpR = getRoot()
		local refP = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position) or (hrpR and hrpR.Position)
		local info, d = updateRusherTrack(inst, refP, os.clock())
		-- Instant lift on close front-spawn (Fly Guard OR AFK Bot / Sky Safe Zone!) — NEVER lift into open sky for neutralized sight monsters!
		local skipSightSky = (Config.godMode and Config.enemyImmunity and isSightBasedNodeMonster(inst))
		local effInstantLim = Config.afkBotEnabled and math.max(Config.triggerDist or 320, 280) or (Config.triggerDist or 320)
		local wantInstSky = (Config.flyEnabled and Config.speedFlyGuard and info.isFrontSpawn) or (Config.avoidSkyZone and d ~= nil and d <= effInstantLim)
		if not skipSightSky and not isA200Monster(inst) and d ~= nil and wantInstSky and triggerInstantSkyAvoid then
			triggerInstantSkyAvoid(inst)
		end
	end
	if Config.monsterAudioBoost then
		task.defer(MonAudio.boostEntity, inst)
	end
	if State.knownMonsters[inst] then return end
	State.knownMonsters[inst] = true
	if Config.monsterAlertBeep then
		MonAudio.playBeep()
	end
	if Config.monsterAlert then
		local _, hrp = getRoot()
		local mPos = getEntityPos(inst)
		local distTxt = (hrp and mPos) and string.format(" (%dm)", math.floor((hrp.Position - mPos).Magnitude)) or ""
		notifyUser(T("alert_mon"), tostring(inst.Name) .. distTxt, "alert-triangle", 4.5)
	end
end

local function getSafeRoomCFrame()
	local mc = resolveMainClient()
	local curRoom = mc and mc.Zones and mc.Zones.CurrentRoom
	local curRoomY = nil
	if typeof(curRoom) == "Instance" and curRoom.Parent then
		local okP, cfP = pcall(function() return curRoom:GetPivot() end)
		if okP and typeof(cfP) == "CFrame" then curRoomY = cfP.Position.Y end
	end
	if State.avoidSavedCF and (not curRoomY or math.abs(State.avoidSavedCF.Position.Y - curRoomY) <= 95) then
		return State.avoidSavedCF
	end
	if State.lastGroundedCF and (not curRoomY or math.abs(State.lastGroundedCF.Position.Y - curRoomY) <= 95) then
		return State.lastGroundedCF
	end
	State.lastGroundedCF = nil
	if typeof(curRoom) == "Instance" and curRoom.Parent then
		local nodes = curRoom:FindFirstChild("EntityNodes")
		if nodes and nodes:FindFirstChild("Entrance") then
			return nodes.Entrance.CFrame + Vector3.new(0, 3.5, 0)
		end
		return curRoom:GetPivot() + Vector3.new(0, 4, 0)
	end
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local rooms = gf and gf:FindFirstChild("Rooms")
	if rooms then
		local _, _, latestR, sortedR = FnBot.findFrontierDoor()
		local list = (sortedR and #sortedR > 0) and sortedR or rooms:GetChildren()
		local lastR = (latestR and latestR.Parent) and latestR or list[#list]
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

local function applySafeZoneHold(char, hrp)
	if not (char and hrp and State.avoidSavedCF) then return end
	local targetH = Config.safeHeight or 220
	if Config.afkBotEnabled and targetH < 220 then targetH = 220 end
	local safeCF = State.avoidSavedCF + Vector3.new(0, targetH, 0)
	if not (State.safePad and State.safePad.Parent) then
		local pad = Instance.new("Part")
		pad.Name = "CsPressureSafePad"
		pad.Size = Vector3.new(120, 6, 120)
		pad.Transparency = 0
		pad.Color = Color3.fromRGB(36, 185, 125)
		pad.Material = Enum.Material.SmoothPlastic
		pad.Anchored = true
		pad.CanCollide = true
		pad.CanQuery = true
		pad.Parent = Workspace
		State.safePad = pad
	end
	State.safePad.CFrame = safeCF * CFrame.new(0, -5.5, 0)
	State.botHoldPos = nil
	if State.botBV and State.botBV.Parent then pcall(function() State.botBV:Destroy() end) State.botBV = nil end
	if State.flyBV and State.flyBV.Parent then State.flyBV.Velocity = Vector3.zero end
	hrp.Anchored = false
	setSafeStabilizer(hrp, true)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(safeCF)
	hrp.CFrame = safeCF

	local now = os.clock()
	if (now - (State.avoidLastSync or 0)) >= 0.14 and Events and Events:FindFirstChild("SyncedPivot") then
		State.avoidLastSync = now
		local sess = State.avoidSession
		task.spawn(function()
			if State.isAvoiding and State.avoidSession == sess then
				pcall(function() Events.SyncedPivot:InvokeServer(safeCF) end)
			end
		end)
	end
end

triggerInstantSkyAvoid = function(monInst)
	if State.unloaded then return end
	if not (Config.avoidSkyZone or (Config.flyEnabled and Config.speedFlyGuard)) then return end
	if not monInst then return end
	local mc = resolveMainClient()
	local char, hrp = getRoot()
	if not (char and hrp and mc) or mc.LockerState or FnSafe.isEffectivelyDead(mc) then return end

	local curPos = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position) or hrp.Position
	local now = os.clock()
	local info, dist = updateRusherTrack(monInst, curPos, now)
	if not dist then return end

	local frontLim = Config.frontSpawnDist or 220
	local isFrontLift = Config.flyEnabled and Config.speedFlyGuard and info.isFrontSpawn and (dist <= frontLim)
	local isNormalLift = Config.avoidSkyZone and (dist <= Config.triggerDist) and not (Config.flyEnabled and info.receding and dist > 115)
	if not isFrontLift and not isNormalLift then return end

	if not State.isAvoiding then
		State.avoidSession = State.avoidSession + 1
		State.isReturning = false
		State.isAvoiding = true
		State.avoidStartedAt = now
		State.avoidWasFlying = Config.flyEnabled == true
		State.avoidLastSync = 0
		if Config.flyEnabled then
			State.avoidSavedCF = hrp.CFrame
		elseif State.lastGroundedCF and (hrp.Position - State.lastGroundedCF.Position).Magnitude <= 25 then
			State.avoidSavedCF = State.lastGroundedCF
		else
			State.avoidSavedCF = hrp.CFrame
		end
	end
	State.avoidMinUntil = math.max(State.avoidMinUntil or 0, now + 0.75)
	applySafeZoneHold(char, hrp)
end

local function returnFromSafeZone(targetCF)
	local dest = targetCF or getSafeRoomCFrame()
	local resumeFly = State.avoidWasFlying == true and Config.flyEnabled == true
	State.avoidSession = State.avoidSession + 1
	local mySess = State.avoidSession
	State.isAvoiding = false
	State.isReturning = true
	State.flyPos = nil
	State.avoidSavedCF = nil
	State.avoidWasFlying = false
	State.avoidMinUntil = 0

	if State.safePad and State.safePad.Parent then
		pcall(function() State.safePad:Destroy() end)
		State.safePad = nil
	end
	local char, hrp, hum = getRoot()
	setSafeStabilizer(hrp, false)
	if not resumeFly then
		if Config.flyEnabled then setFlyEnabled(false) end
		restoreLandPhysics(hrp, hum, resolveMainClient())
	elseif State.flyBV and State.flyBV.Parent then
		State.flyBV.Velocity = Vector3.zero
	end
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
			task.wait(0.06)
		end
		if mc then mc.CantOverrideCFrame = false end
		State.isReturning = false
	end)
end

local function findNearestSafeLocker(maxDist)
	local _, hrp = getRoot()
	if not hrp then return nil, nil, nil, math.huge end
	local bestL, bestP, bestPart, bestD = nil, nil, nil, maxDist or 200
	for _, inst in ipairs(getInteractList()) do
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

-- === HARD ITEM BLACKLIST (BLOCKS ESP + AUTO-LOOT + MANUAL 'E' KEY!) ===
function FnLoot.isShopItem(inst)
	if not inst then return true end
	if inst:GetAttribute("Price") ~= nil or inst:GetAttribute("ShopItem") == true or inst:GetAttribute("Cost") ~= nil then
		return true
	end
	-- Free KeyCards / Passwords inside Sebastian's MaintenanceShop are REQUIRED for progression — NEVER treat as paid shop items!
	local it = inst:GetAttribute("InteractionType")
	if it == "KeyCard" or it == "InnerKeyCard" or it == "RidgeKeyCard" or it == "OrangeKeyCard" or it == "PasswordPaper" or (type(it) == "string" and string.lower(it):find("keycard", 1, true) ~= nil) then
		return false
	end
	if string.sub(string.lower(inst.Name), 1, 4) == "shop" then
		return true
	end
	local cur = inst.Parent
	while cur and cur ~= Workspace do
		local low = string.lower(cur.Name)
		if low == "shopspawn" or low == "saboterousrusrer" or low:find("vendor", 1, true) or low:find("pregamestore", 1, true) then
			return true
		end
		cur = cur.Parent
	end
	return false
end

function FnLoot.isToyRemoteName(nm)
	local low = string.lower(tostring(nm or ""))
	return low:find("toyremote", 1, true) ~= nil or low:find("toy remote", 1, true) ~= nil
		or low:find("bluetoyremote", 1, true) ~= nil
end

function FnLoot.isLightSourceItem(inst, dName)
	-- NEVER match Research currency, KeyCards, Passwords, Batteries, or Syringes by PointLight!
	if typeof(inst) == "Instance" then
		local it = inst:GetAttribute("InteractionType")
		if it == "CurrencyBase" or it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper"
			or it == "Battery" or it == "NeoStykPickup" or it == "OxygenTank" or it == "Document" then
			return false
		end
	end
	local combined = string.lower(tostring(inst and inst.Name or "") .. " " .. tostring(dName or "") .. " " .. tostring(inst and inst:GetAttribute("ItemName") or ""))
	if combined:find("flashlight", 1, true) or combined:find("lantern", 1, true)
		or combined:find("flashbeacon", 1, true) or combined:find("flash beacon", 1, true)
		or combined:find("gummylight", 1, true) or combined:find("splorglight", 1, true)
		or combined:find("blacklight", 1, true) or combined:find("winduplight", 1, true)
		or combined:find("windup", 1, true) or combined:find("handcrank", 1, true)
		or combined:find("hand-crank", 1, true) or combined:find("hand crank", 1, true)
		or combined:find("necrobloxicon", 1, true) or combined:find("glowstick", 1, true)
		or combined:find("torch", 1, true) or combined:find("candle", 1, true)
		or combined:find("lamp", 1, true) then
		return true
	end
	return false
end

function FnLoot.isItemBlacklisted(inst)
	if not inst or not next(Config.itemBlacklist) then return false end
	-- Research currency is NEVER filtered by the item blacklist (controlled by lootResearch toggle)
	local it = inst:GetAttribute("InteractionType")
	if it == "CurrencyBase" then return false end

	local dName = tostring(inst:GetAttribute("DisplayName") or inst.Name)
	local iName = tostring(inst:GetAttribute("ItemName") or inst.Name)
	if Config.itemBlacklist[inst.Name] or Config.itemBlacklist[dName] or Config.itemBlacklist[iName] then
		return true
	end
	local hasAllLights = false
	for entry, active in pairs(Config.itemBlacklist) do
		if active == true and isAllLightsKey(entry) then
			hasAllLights = true
			break
		end
	end
	if hasAllLights and FnLoot.isLightSourceItem(inst, dName) then
		return true
	end
	local combined = string.lower(tostring(inst.Name) .. " " .. dName .. " " .. iName)
	for entry, active in pairs(Config.itemBlacklist) do
		if active == true and type(entry) == "string" and not isAllLightsKey(entry) then
			local lowEntry = string.lower(entry)
			if combined:find(lowEntry, 1, true) then
				return true
			end
		end
	end
	return false
end

function FnLoot.restoreBlockedPrompts()
	for pr, orig in pairs(State.blockedPrompts) do
		if pr and pr.Parent then
			pcall(function()
				pr.Enabled = orig.en
				pr.MaxActivationDistance = orig.dist
			end)
		end
	end
	table.clear(State.blockedPrompts)
end

function FnLoot.enforceHardBlacklistOnWorkspace()
	if not isInRun() or not next(Config.itemBlacklist) then
		if next(State.blockedPrompts) then FnLoot.restoreBlockedPrompts() end
		return
	end
	local stillBlocked = {}
	for _, inst in ipairs(getInteractList()) do
		if inst:IsDescendantOf(Workspace) and not FnLoot.isShopItem(inst) then
			local it = inst:GetAttribute("InteractionType")
			if it == "ItemBase" or it == "Battery" or it == "NeoStykPickup" or it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper" or it == "DwellerPickup" or it == "ToyRemote" then
				if FnLoot.isItemBlacklisted(inst) then
					for _, d in ipairs(inst:GetDescendants()) do
						if d:IsA("ProximityPrompt") then
							if State.blockedPrompts[d] == nil then
								State.blockedPrompts[d] = { en = d.Enabled, dist = d.MaxActivationDistance }
							end
							stillBlocked[d] = true
							if d.Enabled then d.Enabled = false end
							if d.MaxActivationDistance > 0 then d.MaxActivationDistance = 0 end
						end
					end
				end
			end
		end
	end
	for pr, orig in pairs(State.blockedPrompts) do
		if not stillBlocked[pr] then
			if pr and pr.Parent then
				pcall(function()
					pr.Enabled = orig.en
					pr.MaxActivationDistance = orig.dist
				end)
			end
			State.blockedPrompts[pr] = nil
		end
	end
end

-- === FULL CUSTOMIZABLE ESP ENGINE (10 CATEGORIES + ORANGE DOORS + BOSS GREEN BEACON) ===
local ESP_META = {
	Monster    = { en = "espMonstersEnabled", dot = "espMonstersDot", name = "espMonstersName", dist = "espMonstersDist", chams = "espMonstersChams", col = "espMonstersColor" },
	Bunny      = { en = "espBunniesEnabled",  dot = "espBunniesDot",  name = "espBunniesName",  dist = "espBunniesDist",  chams = "espBunniesChams",  col = "espBunniesColor" },
	BossExit   = { en = "espBossExitEnabled", dot = "espBossExitDot", name = "espBossExitName", dist = "espBossExitDist", chams = "espBossExitChams", col = "espBossExitColor" },
	Generator  = { en = "espGeneratorsEnabled", dot = "espGeneratorsDot", name = "espGeneratorsName", dist = "espGeneratorsDist", chams = "espGeneratorsChams", col = "espGeneratorsColor" },
	Key        = { en = "espKeysEnabled",     dot = "espKeysDot",     name = "espKeysName",     dist = "espKeysDist",     chams = "espKeysChams",     col = "espKeysColor" },
	Door       = { en = "espDoorsEnabled",    dot = "espDoorsDot",    name = "espDoorsName",    dist = "espDoorsDist",    chams = "espDoorsChams",    col = "espDoorsColor" },
	LockedDoor = { en = "espLockedDoorsEnabled", dot = "espLockedDoorsDot", name = "espLockedDoorsName", dist = "espLockedDoorsDist", chams = "espLockedDoorsChams", col = "espLockedDoorsColor" },
	Trap       = { en = "espTrapsEnabled",    dot = "espTrapsDot",    name = "espTrapsName",    dist = "espTrapsDist",    chams = "espTrapsChams",    col = "espTrapsColor" },
	Locker     = { en = "espLockersEnabled",  dot = "espLockersDot",  name = "espLockersName",  dist = "espLockersDist",  chams = "espLockersChams",  col = "espLockersColor" },
	Research   = { en = "espResearchEnabled", dot = "espResearchDot", name = "espResearchName", dist = "espResearchDist", chams = "espResearchChams", col = "espResearchColor" },
	Document   = { en = "espDocumentsEnabled", dot = "espDocumentsDot", name = "espDocumentsName", dist = "espDocumentsDist", chams = "espDocumentsChams", col = "espDocumentsColor" },
	Item       = { en = "espItemsEnabled",    dot = "espItemsDot",    name = "espItemsName",    dist = "espItemsDist",    chams = "espItemsChams",    col = "espItemsColor" },
	Gift       = { en = "espGiftsEnabled",    dot = "espGiftsDot",    name = "espGiftsName",    dist = "espGiftsDist",    chams = "espGiftsChams",    col = "espGiftsColor" },
	Keychain   = { en = "espKeychainsEnabled", dot = "espKeychainsDot", name = "espKeychainsName", dist = "espKeychainsDist", chams = "espKeychainsChams", col = "espKeychainsColor" },
}

-- === LOBBY KEYCHAINS / KEYCHARMS SMART MULTI-LAYER DETECTOR ===
local LOBBY_KC_DIRECT_KW = {
	"keychain", "keycharm", "key_chain", "key_charm", "charm", "daily",
	"trinket", "collectible", "collectable", "advent", "eventitem", "secretitem",
	"badgeitem", "findable", "hiddenitem", "limiteditem", "limitedcharm",
	"cassette", "snowman", "gift", "present", "christmas", "xmas", "polar", "ornament",
}

local LOBBY_KC_PICKUP_KW = {
	"collect", "pick up", "pickup", "grab", "claim", "take", "find",
	"unlock", "charm", "chain", "key", "gift", "present", "secret",
}

local LOBBY_KC_EXCLUDE_KW = {
	"submarine", "subdock", "dock", "queue", "pregame", "shop", "store",
	"clothing", "outfit", "jumpsuit", "customize", "wardrobe", "locker",
	"leaderboard", "donate", "donation", "chair", "bench", "couch", "seat",
	"sit", "bed", "door", "radio", "television", "tv", "teleport", "portal",
	"elevator", "leave", "join", "ready", "start", "server", "trophy",
	"setting", "board", "sign", "npc", "sebastian", "hq", "pet", "bunny",
	"friend", "gamepass", "product", "robux", "vip", "party", "lobbytp",
	"gamemode", "endless", "raveyard", "hunted", "expedition", "van",
}

local function matchesAnyKw(low, list)
	for _, kw in ipairs(list) do
		if low:find(kw, 1, true) then return true end
	end
	return false
end

local function isPlayerCharacterDescendant(inst)
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		if c and (inst == c or inst:IsDescendantOf(c)) then
			return true
		end
	end
	return false
end

local function resolveLobbyTargetRoot(inst)
	if not (inst and inst.Parent) then return nil, nil end
	local target = inst
	if inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector") or inst:IsA("TouchTransmitter") then
		target = inst.Parent
	end
	if target and target:IsA("BasePart") and target.Parent and target.Parent:IsA("Model") and target.Parent ~= Workspace then
		local pm = target.Parent
		local okSz, _, sz = pcall(function() return pm:GetBoundingBox() end)
		-- Only promote to parent Model if it's an item-sized model (not a whole building/room!)
		if okSz and typeof(sz) == "Vector3" and math.max(sz.X, sz.Y, sz.Z) <= 18 then
			target = pm
		end
	end
	local part = target:IsA("BasePart") and target or getInteractPart(target)
	return target, part
end

function FnEsp.scanLobbyKeychains(force)
	if not isInLobby() then
		table.clear(State.lobbyKeychains)
		return
	end
	local now = os.clock()
	if not force and (now - (State.lastLobbyScanAt or 0)) < 1.8 then
		-- Prune destroyed entries between full sweeps
		for t in pairs(State.lobbyKeychains) do
			if not (t and t.Parent and t:IsDescendantOf(Workspace)) then
				State.lobbyKeychains[t] = nil
			end
		end
		return
	end
	State.lastLobbyScanAt = now
	local found = {}

	local function registerCandidate(rawInst, customLabel, isDirectMatch)
		if not (rawInst and rawInst.Parent and rawInst:IsDescendantOf(Workspace)) then return end
		if isPlayerCharacterDescendant(rawInst) then return end
		local target, part = resolveLobbyTargetRoot(rawInst)
		if not (target and part and part:IsDescendantOf(Workspace)) then return end
		if part.Transparency >= 0.99 and not target:FindFirstChildWhichIsA("BasePart", true) then
			-- Allow invisible hitbox part if it has an enabled prompt/click/touch
			local hasInt = target:FindFirstChildWhichIsA("ProximityPrompt", true) or target:FindFirstChildWhichIsA("ClickDetector", true) or target:FindFirstChildWhichIsA("TouchTransmitter", true)
			if not hasInt then return end
		end
		-- Skip disabled prompts if target has a ProximityPrompt and ALL of its prompts are disabled (already collected!)
		local anyPrompt, anyEnabled = false, false
		for _, d in ipairs(target:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				anyPrompt = true
				if d.Enabled then anyEnabled = true break end
			end
		end
		if anyPrompt and not anyEnabled then return end

		local existing = found[target]
		if existing and existing.direct and not isDirectMatch then return end
		local dName = target:GetAttribute("DisplayName") or target:GetAttribute("ItemName") or target:GetAttribute("KeychainName") or customLabel or target.Name
		local label = tostring(dName)
		if isDirectMatch and not string.lower(label):find("key", 1, true) and not string.lower(label):find("charm", 1, true) then
			label = "Keychain: " .. label
		elseif not isDirectMatch then
			label = "Lobby: " .. label
		end
		found[target] = { part = part, label = label, direct = isDirectMatch == true }
	end

	-- Layer 1: CollectionService tags matching keychain/charm/daily/collectible
	pcall(function()
		local allTags = CollectionService:GetAllTags()
		for _, tag in ipairs(allTags) do
			local tl = string.lower(tostring(tag))
			if matchesAnyKw(tl, LOBBY_KC_DIRECT_KW) then
				for _, inst in ipairs(CollectionService:GetTagged(tag)) do
					registerCandidate(inst, inst.Name, true)
				end
			end
		end
	end)

	-- Layer 2: Interact-tagged instances in Lobby
	for _, inst in ipairs(getInteractList()) do
		if inst:IsDescendantOf(Workspace) and not isPlayerCharacterDescendant(inst) then
			local it = tostring(inst:GetAttribute("InteractionType") or "")
			local dn = tostring(inst:GetAttribute("DisplayName") or inst.Name)
			local low = string.lower(inst.Name .. " " .. dn .. " " .. it)
			if matchesAnyKw(low, LOBBY_KC_DIRECT_KW) then
				registerCandidate(inst, dn, true)
			elseif Config.espLobbyAllPickups and not matchesAnyKw(low, LOBBY_KC_EXCLUDE_KW) then
				if it == "ItemBase" or it == "Document" or matchesAnyKw(low, LOBBY_KC_PICKUP_KW) then
					registerCandidate(inst, dn, false)
				end
			end
		end
	end

	-- Layer 3: Smart Workspace sweep in Lobby (catches non-tagged Keychains, Prompts & ClickDetectors)
	for _, d in ipairs(Workspace:GetDescendants()) do
		local cls = d.ClassName
		if cls == "Model" or cls == "BasePart" or cls == "MeshPart" or cls == "Part" or cls == "UnionOperation" then
			local low = string.lower(d.Name)
			if matchesAnyKw(low, LOBBY_KC_DIRECT_KW) and not matchesAnyKw(low, LOBBY_KC_EXCLUDE_KW) then
				registerCandidate(d, d.Name, true)
			end
		elseif cls == "ProximityPrompt" or cls == "ClickDetector" then
			local anc = d.Parent
			if anc and not isPlayerCharacterDescendant(anc) then
				local pName = anc.Name
				local gpName = anc.Parent and anc.Parent.Name or ""
				local act = (cls == "ProximityPrompt") and tostring(d.ActionText or "") or ""
				local obj = (cls == "ProximityPrompt") and tostring(d.ObjectText or "") or ""
				local combined = string.lower(pName .. " " .. gpName .. " " .. act .. " " .. obj)
				if matchesAnyKw(combined, LOBBY_KC_DIRECT_KW) then
					local lbl = (obj ~= "" and obj) or pName
					registerCandidate(d, lbl, true)
				elseif Config.espLobbyAllPickups and (cls == "ClickDetector" or d.Enabled) then
					if not matchesAnyKw(combined, LOBBY_KC_EXCLUDE_KW) then
						local isPickupText = (act ~= "" and matchesAnyKw(string.lower(act .. " " .. obj), LOBBY_KC_PICKUP_KW))
							or (cls == "ClickDetector" and matchesAnyKw(combined, LOBBY_KC_PICKUP_KW))
						if isPickupText then
							local lbl = (obj ~= "" and obj) or (act ~= "" and (pName .. " (" .. act .. ")") or pName)
							registerCandidate(d, lbl, false)
						end
					end
				end
			end
		end
	end

	State.lobbyKeychains = found
end

function FnEsp.teleportToNearestLobbyKeychain()
	if not isInLobby() then
		return false, T("lobby_not_in")
	end
	FnEsp.scanLobbyKeychains(true)
	local char, hrp = getRoot()
	if not (char and hrp) then return false, "No character" end
	local bestTarget, bestInfo, bestScore = nil, nil, math.huge
	for t, info in pairs(State.lobbyKeychains) do
		if t and t.Parent and info.part and info.part.Parent then
			local d = (hrp.Position - info.part.Position).Magnitude
			-- Strongly prefer direct Keychain/Charm matches over generic Lobby pickups!
			local score = info.direct and d or (d + 50000)
			if score < bestScore then
				bestScore, bestTarget, bestInfo = score, t, info
			end
		end
	end
	if not (bestTarget and bestInfo and bestInfo.part) then
		return false, T("lobby_kc_none")
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.new(bestInfo.part.Position + Vector3.new(0, 3.2, 0)))
	return true, T("lobby_kc_tp") .. tostring(bestInfo.label)
end

function FnEsp.getCatColor(cat)
	local meta = ESP_META[cat]
	local idx = meta and Config[meta.col] or 1
	local entry = EspPalette[idx] or EspPalette[1]
	return entry.Col
end

function FnEsp.removeEspEntry(target)
	local e = State.espEntries[target]
	if not e then return end
	if e.bb then pcall(function() e.bb:Destroy() end) end
	if e.hl then pcall(function() e.hl:Destroy() end) end
	State.espEntries[target] = nil
end

function FnEsp.clearAllEsp()
	for t in pairs(State.espEntries) do FnEsp.removeEspEntry(t) end
end

function FnEsp.getCatSizes(cat)
	if cat == "Key" then
		return math.clamp(tonumber(Config.espKeysTextSize) or 17, 8, 34), math.clamp(tonumber(Config.espKeysDotSize) or 14, 4, 30)
	elseif cat == "Door" or cat == "LockedDoor" then
		return math.clamp(tonumber(Config.espDoorsTextSize) or 15, 8, 32), math.clamp(tonumber(Config.espDoorsDotSize) or 11, 4, 28)
	elseif cat == "Research" then
		return math.clamp(tonumber(Config.espResearchTextSize) or 13, 8, 30), math.clamp(tonumber(Config.espResearchDotSize) or 9, 4, 26)
	end
	return math.clamp(tonumber(Config.espTextSize) or 13, 8, 30), math.clamp(tonumber(Config.espDotSize) or 9, 4, 26)
end

function FnEsp.upsertEsp(target, cat, text, partOverride, colOverride)
	local meta = ESP_META[cat]
	if not (meta and Config[meta.en]) then
		FnEsp.removeEspEntry(target)
		return
	end
	local part = partOverride or getInteractPart(target)
	if not part or not part:IsDescendantOf(Workspace) then
		FnEsp.removeEspEntry(target)
		return
	end

	local col = colOverride or FnEsp.getCatColor(cat)
	local txtSz, dotSz = FnEsp.getCatSizes(cat)
	local isImp = (cat == "Key" or cat == "LockedDoor" or cat == "BossExit" or cat == "Monster")
	local e = State.espEntries[target]
	if not e then
		local bb = Instance.new("BillboardGui")
		bb.Name = "CsPressureEsp"
		bb.Adornee = part
		bb.Size = UDim2.fromOffset(math.max(260, txtSz * 18), txtSz + dotSz + 26)
		bb.MaxDistance = 0
		bb.AlwaysOnTop = true
		bb.Parent = screenGui

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(dotSz, dotSz)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.BackgroundColor3 = col
		dot.BorderSizePixel = 0
		dot.Parent = bb
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		local stroke = Instance.new("UIStroke", dot)
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 1.6

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, txtSz + 4)
		lbl.Position = UDim2.new(0, 0, 0.5, -(math.floor(dotSz / 2) + txtSz + 5))
		lbl.BackgroundTransparency = 1
		lbl.Font = isImp and Enum.Font.GothamBlack or Enum.Font.GothamBold
		lbl.TextSize = txtSz
		lbl.TextColor3 = col
		lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
		lbl.TextStrokeTransparency = 0
		lbl.Parent = bb

		e = { bb = bb, dot = dot, stroke = stroke, lbl = lbl, hl = nil, part = part, cat = cat, baseText = text }
		State.espEntries[target] = e
	else
		e.baseText = text
		e.cat = cat
		e.dot.BackgroundColor3 = col
		e.lbl.TextColor3 = col
		if e.part ~= part then
			e.part = part
			e.bb.Adornee = part
		end
	end

	e.dot.Visible = Config[meta.dot] == true
	local wantHl = Config[meta.chams] == true
	if wantHl and not e.hl then
		local hl = Instance.new("Highlight")
		hl.Adornee = target
		hl.FillColor = col
		hl.FillTransparency = 0.6
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.OutlineTransparency = 0.15
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = screenGui
		e.hl = hl
	elseif (not wantHl) and e.hl then
		pcall(function() e.hl:Destroy() end)
		e.hl = nil
	elseif e.hl then
		e.hl.FillColor = col
	end
end

function FnEsp.isGeneratorUnfixed(inst)
	if inst:GetAttribute("Fixed") == true or inst:GetAttribute("Repaired") == true or inst:GetAttribute("Completed") == true or inst:GetAttribute("Disabled") == true then
		return false
	end
	local prog = inst:GetAttribute("Progress")
	if type(prog) == "number" and prog >= 100 then return false end
	local fixedVal = inst:FindFirstChild("Fixed", true)
	if fixedVal and (fixedVal:IsA("BoolValue") and fixedVal.Value == true or fixedVal:IsA("NumberValue") and fixedVal.Value >= 100) then
		return false
	end
	local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if pr and not pr.Enabled then return false end
	return true
end

function FnEsp.isGreenColor3(c)
	return c.G > 0.45 and c.G > (c.R * 1.25) and c.G > (c.B * 1.15)
end

function FnEsp.findGreenExitInContainer(container)
	if not container then return nil end
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("BasePart") then
			local isGreen = FnEsp.isGreenColor3(d.Color)
			if not isGreen and d.BrickColor then
				local bLow = string.lower(d.BrickColor.Name)
				if bLow:find("green") or bLow:find("lime") or bLow:find("mint") or bLow:find("emerald") then
					isGreen = true
				end
			end
			if isGreen and d.Transparency < 0.95 then
				local low = string.lower(d.Name .. " " .. (d.Parent and d.Parent.Name or ""))
				if d.Material == Enum.Material.Neon or low:find("light") or low:find("lamp") or low:find("beacon") or low:find("exit") or low:find("ind") or low:find("sign") then
					return d
				end
			end
		elseif (d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) and d.Enabled and FnEsp.isGreenColor3(d.Color) then
			if d.Parent and d.Parent:IsA("BasePart") then return d.Parent end
		end
	end
	return nil
end

function FnEsp.scanAndRefreshEsp()
	if State.unloaded then
		FnEsp.clearAllEsp()
		return
	end
	local inLob = isInLobby()
	if inLob then
		if not Config.espKeychainsEnabled then
			FnEsp.clearAllEsp()
			return
		end
	elseif not Config.espEnabled then
		FnEsp.clearAllEsp()
		return
	end
	local valid = {}
	local function mark(t, cat, txt, part, colOverride)
		if t and t.Parent then
			valid[t] = true
			FnEsp.upsertEsp(t, cat, txt, part, colOverride)
		end
	end

	if inLob then
		FnEsp.scanLobbyKeychains(false)
		for target, info in pairs(State.lobbyKeychains) do
			if target and target.Parent and info.part and info.part.Parent then
				mark(target, "Keychain", info.label, info.part)
			end
		end
	end

	if not inLob then

	for _, inst in ipairs(getInteractList()) do
		if inst:IsDescendantOf(Workspace) then
			local it = inst:GetAttribute("InteractionType")
			local dName = tostring(inst:GetAttribute("DisplayName") or inst.Name)
			local lowAll = string.lower(inst.Name .. " " .. dName)

			if it == "RepairSystem" or it == "Generator" or lowAll:find("generator") then
				if Config.espGeneratorsEnabled and FnEsp.isGeneratorUnfixed(inst) then
					mark(inst, "Generator", "Generator")
				end
			elseif it == "KeyCard" or it == "InnerKeyCard" or it == "RidgeKeyCard" or it == "OrangeKeyCard" or it == "PasswordPaper"
				or lowAll:find("keycard", 1, true) or lowAll:find("key card", 1, true) or lowAll:find("breacher", 1, true) then
				if Config.espKeysEnabled and not FnLoot.isItemBlacklisted(inst) then
					local label = dName
					if it == "PasswordPaper" or lowAll:find("password", 1, true) then
						local cg = inst:FindFirstChild("Code") and inst.Code:FindFirstChild("SurfaceGui")
						local tl = cg and cg:FindFirstChild("TextLabel")
						if tl and tl.Text ~= "" then label = "CODE [" .. tl.Text .. "]" else label = "CODE PAPER" end
					end
					mark(inst, "Key", label)
				end
			elseif Config.espTrapsEnabled and (it == "Trickster" or it == "MonsterLocker" or it == "Tripwire" or it == "Landmine" or it == "DrawerLandmine") then
				mark(inst, "Trap", it == "Trickster" and "FAKE DOOR" or ("TRAP: " .. tostring(it)))
			elseif Config.espLockersEnabled and (it == "LockerBase" or it == "Bed") and not inst:GetAttribute("OneTimeUse") then
				mark(inst, "Locker", it == "Bed" and "Bed" or "Locker")
			elseif it == "DoorBase" or it == "DoubleDoor" or it == "DoubleDoorSide" or it == "BigDoor" or it == "LargeRoundDoor" or it == "InnerLock"
				or (type(it) == "string" and (string.lower(it):find("door", 1, true) ~= nil or (string.lower(it):find("lock", 1, true) ~= nil and not string.lower(it):find("locker", 1, true)))) then
				if (Config.espDoorsEnabled or Config.espLockedDoorsEnabled) and it ~= "Trickster" and it ~= "ChaseDoor" and it ~= "ChaseEmptyDoor" and not inst:FindFirstAncestor("TricksterRoom") then
					if not FnLoot.isDoorOpened(inst) then
						local pName = inst.Parent and inst.Parent.Name or ""
						local isProgress = (inst:GetAttribute("ProgressDoor") == true)
							or (pName == "Entrances")
							or (inst:FindFirstChild("Enter") ~= nil and inst:FindFirstChild("Exit") ~= nil)
							or ((it == "BigDoor" or it == "LargeRoundDoor") and pName ~= "Prefabs")
						if isProgress or Config.espDoorsSideRooms then
							local lockObj = FnLoot.getDoorLockObject(inst)
							local isInner = (it == "InnerLock") or (inst:GetAttribute("InnerDoor") == true)
							local isLockedNow = FnLoot.isDoorLocked(inst)
								or (isInner and inst:GetAttribute("Opened") ~= true and inst:GetAttribute("Unlocked") ~= true)
							local dPts = FnLoot.getDoorPoints(inst)
							if isLockedNow then
								if Config.espLockedDoorsEnabled then
									local isRedCB = FnLoot.isRedCodeBreacherDoor(inst, lockObj)
									local isPurp = isInner or FnLoot.isPurpleInnerDoor(inst, lockObj)
									local lockTag = isRedCB and "LOCKED [BREACHER]" or (isPurp and "LOCKED [INNER]" or "LOCKED [KEY/CODE]")
									if #dPts >= 2 then
										for _, pt in ipairs(dPts) do
											local sTxt = FnLoot.getDoorSignText(inst, pt.model)
											mark(pt.model or pt.part, "LockedDoor", lockTag .. sTxt, pt.part)
										end
									else
										local sTxt = FnLoot.getDoorSignText(inst, dPts[1] and dPts[1].model)
										mark(inst, "LockedDoor", lockTag .. sTxt, dPts[1] and dPts[1].part)
									end
								end
							elseif Config.espDoorsEnabled then
								local baseLbl = isProgress and "Next Door" or "Door"
								if #dPts >= 2 then
									for _, pt in ipairs(dPts) do
										local sTxt = FnLoot.getDoorSignText(inst, pt.model)
										mark(pt.model or pt.part, "Door", baseLbl .. sTxt, pt.part)
									end
								else
									local sTxt = FnLoot.getDoorSignText(inst, dPts[1] and dPts[1].model)
									mark(inst, "Door", baseLbl .. sTxt, dPts[1] and dPts[1].part)
								end
							end
						end
					end
				end
			elseif it == "Document" then
				if Config.espDocumentsEnabled and not FnLoot.isShopItem(inst) then
					local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
					if not pr or pr.Enabled then
						local docTag = inst:GetAttribute("Document")
						local docLbl = (type(docTag) == "string" and docTag ~= "") and ("Doc: " .. docTag) or ("Doc: " .. inst.Name)
						mark(inst, "Document", docLbl)
					end
				end
			elseif Config.espResearchEnabled and it == "CurrencyBase" then
				local amt = inst:GetAttribute("Amount")
				mark(inst, "Research", amt and ("Research $" .. tostring(amt)) or "Research")
			elseif it == "SeaBunny" or lowAll:find("seabunny") then
				if Config.espBunniesEnabled then
					local foundBunny = false
					for _, ch in ipairs(inst:GetChildren()) do
						if ch:IsA("Model") then
							local bp = ch:FindFirstChild("HumanoidRootPart") or getInteractPart(ch)
							if bp then
								foundBunny = true
								mark(ch, "Bunny", "Deep Sea Bunny", bp)
							end
						end
					end
					if not foundBunny then
						mark(inst, "Bunny", "Deep Sea Bunny")
					end
				end
			elseif Config.espGiftsEnabled and (lowAll:find("gift", 1, true) or lowAll:find("present", 1, true) or lowAll:find("christmas", 1, true) or lowAll:find("xmas", 1, true) or lowAll:find("polar", 1, true) or lowAll:find("festive", 1, true) or lowAll:find("snowglobe", 1, true) or lowAll:find("gingerbread", 1, true) or lowAll:find("ornament", 1, true) or lowAll:find("stocking", 1, true)) and it ~= "DoorBase" and it ~= "BoardPuzzle" and it ~= "LockerBase" and it ~= "DrawerBase" then
				local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
				if not pr or pr.Enabled then
					mark(inst, "Gift", "🎁 " .. dName)
				end
			elseif it == "ItemBase" or it == "Battery" or it == "NeoStykPickup" or it == "OxygenTank" or it == "DwellerPickup" or it == "HealthCrate" then
				if Config.espItemsEnabled and not FnLoot.isItemBlacklisted(inst) then
					if it ~= "HealthCrate" then
						mark(inst, "Item", dName)
					else
						local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
						if not pr or pr.Enabled then
							mark(inst, "Item", dName)
						end
					end
				end
			elseif Config.espMonstersEnabled and (it == "Turret" or it == "CustomTurret" or it == "Searchlight" or it == "SearchlightBezier" or it == "Dweller" or it == "Fraud" or it == "FishSnake" or it == "StatueKiller") then
				if it ~= "Turret" or inst:GetAttribute("Active") then
					mark(inst, "Monster", tostring(it))
				end
			end
		end
	end

	-- Christmas Gifts scan inside loaded rooms (catches gifts even if not tagged "Interact", strictly ignores pipes/doors/furniture!)
	if Config.espGiftsEnabled then
		local gfG = Workspace:FindFirstChild("GameplayFolder")
		local roomsG = gfG and gfG:FindFirstChild("Rooms")
		if roomsG then
			for _, rm in ipairs(roomsG:GetChildren()) do
				for _, sub in ipairs(rm:GetDescendants()) do
					if (sub:IsA("Model") or sub:IsA("BasePart")) and not valid[sub] then
						local sl = string.lower(sub.Name)
						if (sl:find("gift", 1, true) or sl:find("present", 1, true) or sl:find("xmas", 1, true) or sl:find("christmas", 1, true))
							and not sl:find("door", 1, true) and not sl:find("room", 1, true) and not sl:find("pipe", 1, true) then
							local pr = sub:FindFirstChildWhichIsA("ProximityPrompt", true)
							local cd = sub:FindFirstChildWhichIsA("ClickDetector", true)
							if (pr and pr.Enabled) or cd then
								local disp = (pr and pr.ObjectText ~= "" and pr.ObjectText) or tostring(sub:GetAttribute("DisplayName") or sub.Name)
								mark(sub, "Gift", "🎁 " .. disp)
							end
						end
					end
				end
			end
		end
	end

	-- Boss Green Exit Beacon & ExitDoor scan inside Searchlights rooms
	if Config.espBossExitEnabled then
		local gf = Workspace:FindFirstChild("GameplayFolder")
		local rooms = gf and gf:FindFirstChild("Rooms")
		if rooms then
			for _, rm in ipairs(rooms:GetChildren()) do
				local rLow = string.lower(rm.Name)
				if rLow:find("searchlight") or rm:FindFirstChild("FinalAreaDoors") then
					local inter = rm:FindFirstChild("Interactables")
					local exitDoor = (inter and inter:FindFirstChild("ExitDoor")) or rm:FindFirstChild("FinalAreaDoors")
					local greenPart = exitDoor and FnEsp.findGreenExitInContainer(exitDoor)
					if greenPart then
						mark(greenPart, "BossExit", "BOSS EXIT [GREEN]", greenPart)
					elseif exitDoor then
						local ep = getInteractPart(exitDoor)
						if ep then mark(exitDoor, "BossExit", "BOSS EXIT", ep) end
					end
				end
			end
		end
	end

	if Config.espBunniesEnabled then
		local gf = Workspace:FindFirstChild("GameplayFolder")
		for _, folderName in ipairs({ "BunnyModels", "PlayerSeaBunnies" }) do
			local bf = gf and gf:FindFirstChild(folderName)
			if bf then
				for _, b in ipairs(bf:GetChildren()) do
					mark(b, "Bunny", "Deep Sea Bunny")
				end
			end
		end
		for _, ch in ipairs(Workspace:GetChildren()) do
			if ch:IsA("Model") and string.lower(ch.Name):find("bunny") then
				mark(ch, "Bunny", "Deep Sea Bunny")
			end
		end
	end

	if Config.espMonstersEnabled then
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

	end -- if not inLob

	local _, hrp = getRoot()
	local refPos = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position) or (hrp and hrp.Position)
	local unlimited = Config.espMaxDist >= 1000

	for target, e in pairs(State.espEntries) do
		local meta = ESP_META[e.cat]
		if not meta or not Config[meta.en] or not valid[target] or not target.Parent or not e.part or not e.part.Parent then
			FnEsp.removeEspEntry(target)
		else
			local dist = refPos and (refPos - e.part.Position).Magnitude or 0
			local isPriorityCat = (e.cat == "Key" or e.cat == "LockedDoor" or e.cat == "BossExit" or e.cat == "Monster")
			local keepFullBright = Config.espNoFadeImportant and isPriorityCat
			local catUnlimited = unlimited or (e.cat == "Keychain") or keepFullBright
			if not catUnlimited and dist > Config.espMaxDist then
				e.bb.Enabled = false
				if e.hl then e.hl.Enabled = false end
			else
				e.bb.Enabled = true
				e.dot.Visible = Config[meta.dot] == true
				if e.hl then e.hl.Enabled = true end

				local txtSz, baseDotSz = FnEsp.getCatSizes(e.cat)
				local px = baseDotSz
				if Config.espFade and not keepFullBright then
					local t = math.clamp(dist / math.max(unlimited and 450 or Config.espMaxDist, 60), 0, 1)
					px = math.max(4, math.floor(baseDotSz - t * (baseDotSz * 0.45) + 0.5))
					e.dot.BackgroundTransparency = t * 0.55
					e.stroke.Transparency = t * 0.6
					e.lbl.TextTransparency = t * 0.5
					e.lbl.TextStrokeTransparency = t * 0.55
				else
					e.dot.BackgroundTransparency = 0
					e.stroke.Transparency = 0
					e.lbl.TextTransparency = 0
					e.lbl.TextStrokeTransparency = 0
				end
				if e.lastPx ~= px or e.lastTxtSz ~= txtSz then
					e.lastPx = px
					e.lastTxtSz = txtSz
					e.dot.Size = UDim2.fromOffset(px, px)
					e.bb.Size = UDim2.fromOffset(math.max(260, txtSz * 18), txtSz + px + 26)
					e.lbl.TextSize = txtSz
					e.lbl.Size = UDim2.new(1, 0, 0, txtSz + 4)
					e.lbl.Position = UDim2.new(0, 0, 0.5, -(math.floor(px / 2) + txtSz + 5))
					e.lbl.Font = isPriorityCat and Enum.Font.GothamBlack or Enum.Font.GothamBold
				end

				local showN = Config[meta.name] == true
				local showD = Config[meta.dist] == true
				local dInt = math.floor(dist + 0.5)
				if showN and showD then
					if not e.lbl.Visible then e.lbl.Visible = true end
					if e.lastShownDist ~= dInt or e.lastShownBase ~= e.baseText or e.lastMode ~= 3 then
						e.lastShownDist, e.lastShownBase, e.lastMode = dInt, e.baseText, 3
						e.lbl.Text = string.format("%s [%dm]", e.baseText, dInt)
					end
				elseif showN then
					if not e.lbl.Visible then e.lbl.Visible = true end
					if e.lastShownBase ~= e.baseText or e.lastMode ~= 1 then
						e.lastShownBase, e.lastMode = e.baseText, 1
						e.lbl.Text = e.baseText
					end
				elseif showD then
					if not e.lbl.Visible then e.lbl.Visible = true end
					if e.lastShownDist ~= dInt or e.lastMode ~= 2 then
						e.lastShownDist, e.lastMode = dInt, 2
						e.lbl.Text = string.format("%dm", dInt)
					end
				else
					if e.lbl.Visible then e.lbl.Visible = false e.lastMode = 0 end
				end
			end
		end
	end
end

function FnAudio.isMonsterAlertSoundName(low)
	if low:find("music", 1, true) or low:find("buildup", 1, true) or low:find("fadeout", 1, true)
		or low:find("intro", 1, true) or low:find("outro", 1, true) or low:find("song", 1, true)
		or low:find("death", 1, true) or low:find("jumpscare", 1, true) or low:find("ambien", 1, true)
		or low:find("area", 1, true) or low:find("countdown", 1, true) then
		return false
	end
	return low:find("angler", 1, true) ~= nil
		or low:find("blitz", 1, true) ~= nil
		or low:find("pinkie", 1, true) ~= nil
		or low:find("froger", 1, true) ~= nil
		or low:find("chainsmoker", 1, true) ~= nil
		or low:find("pandemonium", 1, true) ~= nil
		or low:find("pipsqueak", 1, true) ~= nil
		or low:find("a60", 1, true) ~= nil
		or low:find("a-60", 1, true) ~= nil
		or low:find("multimonster", 1, true) ~= nil
		or low:find("a200", 1, true) ~= nil
		or low:find("a-200", 1, true) ~= nil
		or low:find("a80", 1, true) ~= nil
		or low:find("harbinger", 1, true) ~= nil
		or low:find("deathangel", 1, true) ~= nil
		or low:find("death angel", 1, true) ~= nil
		or low:find("ambuscade", 1, true) ~= nil
		or low:find("rusher", 1, true) ~= nil
		or low:find("rebound", 1, true) ~= nil
		or low:find("mirage", 1, true) ~= nil
		or low:find("witching", 1, true) ~= nil
		or low:find("dweller", 1, true) ~= nil
		or low:find("wallv2_", 1, true) ~= nil
		or low:find("gatorroar", 1, true) ~= nil
		or low:find("gatorrumble", 1, true) ~= nil
end

function FnAudio.isLootPickupSoundName(name)
	local low = string.lower(tostring(name or ""))
	if low == "" then return false end
	-- All Research, KeyCards, NeoStyk, Batteries, Documents, Medkit/Syringe/Cocktail, Tools, Drawers/Crates/Chests pickup & interact sounds
	return low:find("pickup", 1, true) ~= nil
		or low:find("collect", 1, true) ~= nil
		or low:find("take", 1, true) ~= nil
		or low:find("coin", 1, true) ~= nil
		or low:find("research", 1, true) ~= nil
		or low:find("currency", 1, true) ~= nil
		or low:find("grab", 1, true) ~= nil
		or low:find("cash", 1, true) ~= nil
		or low:find("money", 1, true) ~= nil
		or low:find("document", 1, true) ~= nil
		or low:find("blueprint", 1, true) ~= nil
		or low:find("usb", 1, true) ~= nil
		or low:find("vhs", 1, true) ~= nil
		or low:find("floppy", 1, true) ~= nil
		or low:find("dvd", 1, true) ~= nil
		or low:find("drive", 1, true) ~= nil
		or low:find("reel", 1, true) ~= nil
		or low:find("vial", 1, true) ~= nil
		or low:find("book", 1, true) ~= nil
		or low:find("clipboard", 1, true) ~= nil
		or low:find("storage", 1, true) ~= nil
		or low:find("paper", 1, true) ~= nil
		or low:find("rustle", 1, true) ~= nil
		or low:find("cassette", 1, true) ~= nil
		or low:find("tape", 1, true) ~= nil
		or low:find("disk", 1, true) ~= nil
		or low:find("keycard", 1, true) ~= nil
		or low:find("key_card", 1, true) ~= nil
		or low:find("card", 1, true) ~= nil
		or low:find("pass", 1, true) ~= nil
		or low:find("windchime", 1, true) ~= nil
		or low:find("chime", 1, true) ~= nil
		or low:find("jingle", 1, true) ~= nil
		or low:find("breacher", 1, true) ~= nil
		or low:find("sprint", 1, true) ~= nil
		or low:find("neostyk", 1, true) ~= nil
		or low:find("styk", 1, true) ~= nil
		or low:find("syringe", 1, true) ~= nil
		or low:find("cocktail", 1, true) ~= nil
		or low:find("healthboost", 1, true) ~= nil
		or low:find("battery", 1, true) ~= nil
		or low:find("batteries", 1, true) ~= nil
		or low:find("medkit", 1, true) ~= nil
		or low:find("bandage", 1, true) ~= nil
		or low:find("flashlight", 1, true) ~= nil
		or low:find("lantern", 1, true) ~= nil
		or low:find("beacon", 1, true) ~= nil
		or low:find("remote", 1, true) ~= nil
		or low:find("item", 1, true) ~= nil
		or low:find("loot", 1, true) ~= nil
		or low:find("equip", 1, true) ~= nil
		or low:find("unequip", 1, true) ~= nil
		or low:find("drawer", 1, true) ~= nil
		or low:find("crate", 1, true) ~= nil
		or low:find("chest", 1, true) ~= nil
		or low:find("container", 1, true) ~= nil
		or low:find("inventory", 1, true) ~= nil
		or low == "open"
		or low == "close"
end

function FnAudio.isExtraNoiseSoundName(name)
	local low = string.lower(tostring(name or ""))
	return low:find("whisper", 1, true) ~= nil
		or low:find("imaginary", 1, true) ~= nil
		or low:find("notsoimaginary", 1, true) ~= nil
		or low:find("friend", 1, true) ~= nil
		or low:find("scream", 1, true) ~= nil
		or low:find("neonbuzz", 1, true) ~= nil
		or low:find("electricspark", 1, true) ~= nil
		or low:find("light_shatter", 1, true) ~= nil
		or low:find("steambweep", 1, true) ~= nil
		or low:find("minebeep", 1, true) ~= nil
		or low:find("turretmoving", 1, true) ~= nil
		or low:find("turretspawn", 1, true) ~= nil
		or low:find("turretdespawn", 1, true) ~= nil
		or low:find("trickster", 1, true) ~= nil
		or low:find("voidbreathing", 1, true) ~= nil
end

-- === FULL GOD MODE DAMAGE BLOCKER + PlayLocalSound PICKUP MUTE (ZERO RECURSION, NEVER BREAKS ABOMINATION!) ===
function FnSafe.isDamageRemoteName(nm)
	local low = string.lower(tostring(nm or ""))
	if low == "" then return false end
	-- CRITICAL WHITELIST: NEVER block Abomination Chase, Dozer win remote, PlayAgain, Revive, ZoneChange, SyncedPivot, Shop, Equip, Crouch, or Interactions!
	if low:find("chase", 1, true) or low:find("glider", 1, true) or low == "dozerattack" or low == "dozercrouchingcheck"
		or low == "playagain" or low == "revive" or low == "respawn" or low == "zonechange"
		or low == "syncedpivot" or low == "preroundshop" or low == "equip" or low == "resetstatus"
		or low == "crouchevent" or low == "squiddle" or low == "parasiteshakeoff" or low == "coagulate"
		or low == "detectlight" or low:find("skip", 1, true) or low:find("deathscreen", 1, true)
		or low:find("deathresult", 1, true) then
		return false
	end
	if low == "localdamage" or low:find("damage", 1, true) or low:find("hurt", 1, true)
		or low:find("kill", 1, true) or low:find("jumpscare", 1, true)
		or low == "death" or low:find("_death", 1, true) or low:find("playerdeath", 1, true) or low:find("forcedeath", 1, true)
		or low:find("shock", 1, true) or low:find("electrocute", 1, true)
		or low:find("explode", 1, true) or low:find("detonate", 1, true)
		or low:find("bleed", 1, true) or low:find("burn", 1, true)
		or low:find("poison", 1, true) or low:find("acid", 1, true)
		or low:find("drown", 1, true) or low:find("suffocat", 1, true)
		or low:find("crush", 1, true) or low:find("stomp", 1, true)
		or low == "skinless_ragdoll" or low == "rag" or low == "harpoon_landed"
		or low:find("squidattack", 1, true) or low:find("squiddleattack", 1, true)
		or low:find("dweller", 1, true) or low:find("attack", 1, true) or low:find("bite", 1, true) or low:find("grab", 1, true)
		or low:find("pipsqueak", 1, true) or low:find("harbinger", 1, true) or low:find("pandemonium", 1, true) or low:find("monium", 1, true)
		or low:find("hotpotato", 1, true) or low:find("potato", 1, true) or low:find("bombexplode", 1, true)
		or low:find("lopee", 1, true) or low:find("outofbounds", 1, true) or low == "oob" or low:find("voidkill", 1, true)
		or low:find("falldamage", 1, true) or low:find("fallkill", 1, true) or low:find("abyss", 1, true) then
		return true
	end
	return false
end

function FnSafe.registerRemoteForGodMode(inst)
	if not (inst and (inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction"))) then return end
	if inst.Name == "ChangeHealth" then
		State.changeHealthRemotes[inst] = true
		return
	end
	if FnSafe.isDamageRemoteName(inst.Name) then
		State.damageRemotes[inst] = true
	end
	local p = inst.Parent
	if p then
		local it = p:GetAttribute("InteractionType")
		local pLow = string.lower(p.Name)
		if it == "RepairSystem" or it == "Generator" or pLow:find("generator", 1, true) then
			if inst.Name == "RemoteEvent" or inst.Name == "RemoteFunction" or inst.Name == "SoundEvent" then
				State.genFailRemotes[inst] = true
			end
		end
	end
end

function FnSafe.watchGeneratorForGodMode(genModel)
	if not (genModel and genModel.Parent) or State.genWatched[genModel] then return end
	State.genWatched[genModel] = true
	local function regGenRem(inst)
		if inst and (inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction")) then
			State.genFailRemotes[inst] = true
			FnSafe.registerRemoteForGodMode(inst)
		end
	end
	for _, d in ipairs(genModel:GetDescendants()) do
		regGenRem(d)
	end
	-- StreamingEnabled-safe: catch ANY nested RemoteEvent/RemoteFunction replicating after the Interact tag!
	local c
	c = genModel.DescendantAdded:Connect(function(ch)
		if State.unloaded or not genModel.Parent then
			if c then c:Disconnect() end
			return
		end
		regGenRem(ch)
	end)
end

function FnSafe.scanRemotesForGodMode(root)
	if not root then return end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			FnSafe.registerRemoteForGodMode(d)
		end
	end
end

function FnSafe.getEventsFolder()
	if Events and Events.Parent then return Events end
	Events = ReplicatedStorage:FindFirstChild("Events")
	return Events
end

-- Pre-cache all damage / generator / crouch / dweller remotes OUTSIDE the hook (zero runtime method calls inside __namecall!)
do
	FnSafe.scanRemotesForGodMode(ReplicatedStorage)
	addConn(ReplicatedStorage.DescendantAdded:Connect(FnSafe.registerRemoteForGodMode))
	local rsCrouch = ReplicatedStorage:FindFirstChild("CrouchEvent")
	if rsCrouch and rsCrouch:IsA("RemoteEvent") then State.crouchRemotes[rsCrouch] = true end
	addConn(ReplicatedStorage.ChildAdded:Connect(function(ch)
		if not State.unloaded and ch.Name == "CrouchEvent" and ch:IsA("RemoteEvent") then
			State.crouchRemotes[ch] = true
		end
	end))
	for _, inst in ipairs(getInteractList()) do
		local it = inst:GetAttribute("InteractionType")
		if it == "RepairSystem" or it == "Generator" then
			FnSafe.watchGeneratorForGodMode(inst)
		end
	end
	addConn(CollectionService:GetInstanceAddedSignal("Interact"):Connect(function(inst)
		if State.unloaded then return end
		local it = inst:GetAttribute("InteractionType")
		if it == "RepairSystem" or it == "Generator" then
			FnSafe.watchGeneratorForGodMode(inst)
		end
	end))
end

local function isGenFailArg(v)
	if v == false then return true end
	if type(v) == "number" and v <= 0 then return true end
	if type(v) == "string" then
		local low = string.lower(v)
		return low:find("fail", 1, true) ~= nil or low:find("shock", 1, true) ~= nil
			or low:find("wrong", 1, true) ~= nil or low:find("miss", 1, true) ~= nil
			or low:find("bad", 1, true) ~= nil or low:find("err", 1, true) ~= nil
			or low:find("damag", 1, true) ~= nil or low:find("dmg", 1, true) ~= nil
			or low:find("hurt", 1, true) ~= nil or low:find("electr", 1, true) ~= nil
			or low:find("zap", 1, true) ~= nil or low:find("explod", 1, true) ~= nil
			or low:find("break", 1, true) ~= nil or low:find("blow", 1, true) ~= nil
			or low:find("mistake", 1, true) ~= nil
	end
	return false
end

-- Swappable zero-recursion handler (ONLY Lua table lookups — NEVER calls IsA/GetAttribute/GetFullName/FindFirstChild!)
ENV.__CsPressureNcHandler = function(self, method, a1, a2, a3, a4, a5)
	if State.unloaded then return true end
	-- Intercept SoundService:PlayLocalSound(sound) for instant card/NeoStyk/item pickup sound muting (In-Run only!)
	if method == "PlayLocalSound" then
		local blocked = false
		if State.isRunActive then
			if State.mutedLocalSounds[a1] then
				blocked = true
			elseif Config.muteAllNoMonsters then
				if a1 ~= nil and State.monOrigAudio[a1] == nil then
					blocked = true
				end
			elseif Config.muteLootSfx and os.clock() < State.suppressPickupSfxUntil then
				blocked = true
			end
		end
		if State.liveActive and #State.pendingNcLogs < 64 then
			State.pendingNcLogs[#State.pendingNcLogs + 1] = { "PLS", a1, blocked }
		end
		return not blocked
	end

	local isGen = State.genFailRemotes[self]
	local isDmg = State.damageRemotes[self]
	local isHp = State.changeHealthRemotes[self]
	local isDw = State.dwellerRemotes[self]
	local isCr = State.crouchRemotes[self]
	if State.spyAllRemotes then
		if #State.pendingNcLogs < 256 then
			State.pendingNcLogs[#State.pendingNcLogs + 1] = { "SPY_" .. method, self, a1, a2, a3, a4, a5 }
		end
	elseif State.liveActive and (isGen or isDmg or isHp) and #State.pendingNcLogs < 64 then
		State.pendingNcLogs[#State.pendingNcLogs + 1] = { method, self, a1, a2, a3 }
	end

	if not State.isRunActive then return true end
	-- Block Hot Potato uncrouch packets on server!
	if isCr and Config.bypassHotPotato and a1 == false then
		return false
	end
	-- Block Wall Dweller (DiVineRoot) non-looking / attack packets (nil, false, false) & (nil, true, false)!
	if isDw and (Config.godMode or Config.enemyImmunity or Config.autoResist) then
		if a1 == nil and a3 ~= true then
			return false
		end
	end
	if State.botSuiciding then return true end
	local godOn = Config.godMode
	local painlessOn = Config.painlessSyringe and (os.clock() < State.painlessUntil)
	if not godOn and not painlessOn then return true end

	if isDmg then
		return false
	end
	if isHp then
		if type(a1) == "number" and a1 < 0 then
			return false
		end
	end
	if godOn and isGen then
		if isGenFailArg(a1) or isGenFailArg(a2) or isGenFailArg(a3) then
			return false
		end
	end
	return true
end

-- Install ONCE globally per Roblox session (supports hookmetamethod AND getrawmetatable fallback!)
if ENV.__CsPressureNcInstalled then
	State.ncHookActive = true
elseif getnamecallmethod then
	local wrap = newcclosure or function(f) return f end
	if hookmetamethod then
		local okNc = pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local h = ENV.__CsPressureNcHandler
				if h then
					local m = getnamecallmethod()
					if m == "FireServer" or m == "InvokeServer" or m == "PlayLocalSound" then
						if not (checkcaller and checkcaller()) then
							if h(self, m, ...) == false then
								return nil
							end
						end
					end
				end
				return oldNc(self, ...)
			end))
			ENV.__CsPressureNcInstalled = true
			State.ncHookActive = true
		end)
	elseif getrawmetatable and setreadonly then
		local okMt = pcall(function()
			local mt = getrawmetatable(game)
			local oldNc = mt.__namecall
			setreadonly(mt, false)
			mt.__namecall = wrap(function(self, ...)
				local h = ENV.__CsPressureNcHandler
				if h then
					local m = getnamecallmethod()
					if m == "FireServer" or m == "InvokeServer" or m == "PlayLocalSound" then
						if not (checkcaller and checkcaller()) then
							if h(self, m, ...) == false then
								return nil
							end
						end
					end
				end
				return oldNc(self, ...)
			end)
			setreadonly(mt, true)
			ENV.__CsPressureNcInstalled = true
			State.ncHookActive = true
		end)
	end
end

-- === MAINCLIENT MODULE HOOKS ===
function FnSafe.isAutoResistOn()
	return Config.autoResist or Config.autoQTE or Config.enemyImmunity or Config.godMode
end

function FnSafe.isEffectivelyDead(mc)
	if mc and mc.IsGhost == true then return true end
	local _, hrp, hum = getRoot()
	if not hum or hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then
		return true
	end
	-- Chainsmoker / Revive desync guard: if PlayerDead/Dead got stuck true while Humanoid is alive & walking, DO NOT disable features!
	local flagDead = (mc and mc.PlayerDead == true) or (localPlayer and localPlayer:GetAttribute("Dead") == true)
	if flagDead then
		local lockedDeathCam = mc and type(mc.CameraModule) == "table" and mc.CameraModule.CameraType == "LockedDeathCam"
		local immobilized = (hum.WalkSpeed <= 0) or (hrp and hrp.Anchored)
		if lockedDeathCam and immobilized then
			return true
		end
	end
	return false
end

local SAFE_LOCAL_DMG_KEYS = {
	init = true, setup = true, heal = true, reset = true, clear = true, stop = true,
	restore = true, get = true, is = true, check = true, remove = true, enable = true,
	disable = true, connect = true, disconnect = true, update = true,
}

local function isSightMethodName(kl)
	return kl:find("raycast", 1, true) ~= nil or kl:find("sight", 1, true) ~= nil
		or kl:find("cansee", 1, true) ~= nil or kl:find("seeplayer", 1, true) ~= nil
		or kl:find("los", 1, true) ~= nil or kl:find("detect", 1, true) ~= nil
		or kl:find("spot", 1, true) ~= nil or kl:find("checkplayer", 1, true) ~= nil
		or kl:find("inview", 1, true) ~= nil or kl:find("findplayer", 1, true) ~= nil
		or kl:find("checktarget", 1, true) ~= nil or kl:find("gettarget", 1, true) ~= nil
end

local function isPhase2OrAttackMethodName(kl)
	if kl == "new" or kl == "moveonpath" or kl == "despawn" or kl == "destroy" or kl == "clean"
		or kl == "cleanup" or kl == "remove" or kl == "stop" or kl == "init" or kl == "setup"
		or kl == "updatesound" or kl == "breaklights" then
		return false
	end
	return kl:find("pathfind", 1, true) ~= nil or kl:find("chase", 1, true) ~= nil
		or kl:find("phase2", 1, true) ~= nil or kl:find("enrage", 1, true) ~= nil
		or kl:find("aggro", 1, true) ~= nil or kl:find("attack", 1, true) ~= nil
		or kl:find("kill", 1, true) ~= nil or kl:find("jumpscare", 1, true) ~= nil
		or kl:find("minigame", 1, true) ~= nil or kl:find("grab", 1, true) ~= nil
		or kl:find("bite", 1, true) ~= nil or kl:find("eat", 1, true) ~= nil
		or kl:find("catch", 1, true) ~= nil or kl:find("bash", 1, true) ~= nil
		or kl:find("ram", 1, true) ~= nil or kl:find("hitplayer", 1, true) ~= nil
end

local function neutralizeLocalEntInstance(entInst)
	if type(entInst) ~= "table" then return end
	if not (Config.godMode or Config.enemyImmunity) or State.botSuiciding then return end
	for _, flag in ipairs({ "Chasing", "Chase", "Phase2", "Enraged", "Aggro", "Spotted", "FoundPlayer", "CanSee", "OnLineOfSight", "Attacking", "InChase", "ActiveChase", "Minigame" }) do
		if entInst[flag] == true then entInst[flag] = false end
	end
	for _, fld in ipairs({ "Target", "TargetPlayer", "ChasedPlayer", "LockedTarget" }) do
		if entInst[fld] ~= nil then entInst[fld] = nil end
	end
	if type(entInst.Phase) == "number" and entInst.Phase > 1 then
		entInst.Phase = 1
	end
end

local function hookPhase2EntityTable(entName, entObj, hm, isInstanceTable)
	if type(entObj) ~= "table" then return end
	if not isInstanceTable then
		if hm.localEnts[entName] then return end
		hm.localEnts[entName] = true
		State.origHooks.localEntFns[entName] = State.origHooks.localEntFns[entName] or {}
	end
	local origMap = (not isInstanceTable) and State.origHooks.localEntFns[entName] or nil

	for fnName, fnVal in pairs(entObj) do
		if type(fnVal) == "function" then
			local kl = string.lower(tostring(fnName))
			if isSightMethodName(kl) then
				if origMap then origMap[fnName] = fnVal end
				entObj[fnName] = function(selfArg, ...)
					if not State.unloaded and not State.botSuiciding and (Config.godMode or Config.enemyImmunity) then
						neutralizeLocalEntInstance(selfArg)
						return false
					end
					return fnVal(selfArg, ...)
				end
			elseif isPhase2OrAttackMethodName(kl) then
				if origMap then origMap[fnName] = fnVal end
				entObj[fnName] = function(selfArg, ...)
					if not State.unloaded and not State.botSuiciding and (Config.godMode or Config.enemyImmunity) then
						neutralizeLocalEntInstance(selfArg)
						-- If a Phase-2 chase function was invoked anyway, cleanly despawn/reset instead of freezing in Phase 2 forever!
						if type(selfArg) == "table" and (kl:find("pathfind", 1, true) or kl:find("chase", 1, true) or kl:find("phase2", 1, true)) then
							task.defer(function()
								if State.unloaded or not (Config.godMode or Config.enemyImmunity) then return end
								neutralizeLocalEntInstance(selfArg)
								if type(selfArg.Despawn) == "function" then
									pcall(selfArg.Despawn, selfArg)
								elseif typeof(selfArg.Model) == "Instance" and selfArg.Model.Parent then
									pcall(function() selfArg.Model:SetAttribute("StartDespawn", true) end)
								end
							end)
						end
						return false
					end
					return fnVal(selfArg, ...)
				end
			end
		end
	end

	-- Wrap .new (NEVER returning nil so LocalEntities:42 table.insert NEVER errors!) to also track & neutralize returned instances!
	if not isInstanceTable and type(entObj.new) == "function" then
		local origNew = entObj.new
		if origMap then origMap.new = origNew end
		entObj.new = function(...)
			local res = origNew(...)
			if not State.unloaded and type(res) == "table" then
				State.activeLocalEntObjs[res] = tostring(entName)
				hookPhase2EntityTable(entName, res, hm, true)
				local mt = getmetatable(res)
				if type(mt) == "table" and type(mt.__index) == "table" and mt.__index ~= entObj and not hm.localEntMTs[mt.__index] then
					hm.localEntMTs[mt.__index] = true
					hookPhase2EntityTable(entName .. "_MT", mt.__index, hm, true)
				end
				neutralizeLocalEntInstance(res)
			end
			return res
		end
	end
end

onMainClientResolved = function(mc, forceScanEnts)
	if not mc then return end
	local hm = State.hookedMainClients[mc]
	if not hm then
		hm = { localEnts = {}, localEntMTs = {}, eyeEnts = {}, lastEntScanAt = 0 }
		State.hookedMainClients[mc] = hm
	end
	if not hm.genSound and type(mc.GenerateSound) == "function" then
		hm.genSound = true
		local origGen = mc.GenerateSound
		State.origHooks.genSound = origGen
		mc.GenerateSound = function(sndArg, ...)
			local res = origGen(sndArg, ...)
			if not State.unloaded then
				local nm = (typeof(sndArg) == "Instance" and sndArg.Name) or tostring(sndArg)
				if State.liveActive and liveLog then
					local idStr = (typeof(res) == "Instance" and res:IsA("Sound")) and tostring(res.SoundId) or ""
					liveLog(string.format("GEN_SND: %s | id=%s", nm, idStr), "GENSND|" .. nm .. "|" .. idStr)
				end
				if typeof(res) == "Instance" and res:IsA("Sound") and FnAudio.anyAudioMuteEnabled() then
					if (Config.muteLootSfx or Config.muteAllNoMonsters) and (os.clock() < State.suppressPickupSfxUntil or FnAudio.isLootPickupSoundName(nm)) then
						FnAudio.setSoundSilenced(res, true)
					end
					FnAudio.applySilenceToSound(res)
				end
			end
			return res
		end
	end
	local nowScan = os.clock()
	if mc.LocalEntities and mc.LocalEntities.List and (forceScanEnts or (nowScan - (hm.lastEntScanAt or 0)) >= 1.5) then
		hm.lastEntScanAt = nowScan
		State.origHooks.localEntFns = State.origHooks.localEntFns or {}
		State.origHooks.localEntDirect = State.origHooks.localEntDirect or {}
		State.origHooks.eyeHooks = State.origHooks.eyeHooks or {}
		for entName, entObj in pairs(mc.LocalEntities.List) do
			local el = string.lower(tostring(entName))
			if type(entObj) == "table" then
				-- Hook ALL Eyefestation / Shark variants (normal, Enraged, Outraged, Gauntlet!) lazily whenever they register!
				if (el:find("eyefest", 1, true) or el:find("shark", 1, true)) and not hm.eyeEnts[entName] then
					hm.eyeEnts[entName] = true
					State.origHooks.eyeHooks[entName] = {}
					for _, fnName in ipairs({ "new", "Spawn", "Start" }) do
						if type(entObj[fnName]) == "function" then
							local origFn = entObj[fnName]
							State.origHooks.eyeHooks[entName][fnName] = origFn
							if entName == "Eyefestation" and fnName == "new" then
								State.origHooks.eyefest = origFn
							end
							entObj[fnName] = function(selfMc, spawnPart, ...)
								if not State.unloaded and Config.noEyefestation then
									if typeof(spawnPart) == "Instance" then
										pcall(function() spawnPart:SetAttribute("StartDespawn", true) end)
									elseif typeof(selfMc) == "Instance" then
										pcall(function() selfMc:SetAttribute("StartDespawn", true) end)
									end
									return
								end
								return origFn(selfMc, spawnPart, ...)
							end
						end
					end
				elseif not (el:find("eyefest", 1, true) or el:find("shark", 1, true) or el:find("abom", 1, true) or el:find("chase", 1, true)) then
					-- Neutralize sight/raycast + Phase-2 chase + kill methods on ALL LocalEntities (Pipsqueak, Pandemonium, Harbinger, *monium, Pandesmoker, DeathAngel, Rebarb, etc.)!
					hookPhase2EntityTable(entName, entObj, hm, false)
				end
			end
		end
	end
	-- Block ONLY .Fire on AttackedByGoodPeople Signal (never break Connect/Once/Wait!)
	if not hm.goodPeople then
		if type(mc.AttackedByGoodPeople) == "table" and type(mc.AttackedByGoodPeople.Fire) == "function" then
			hm.goodPeople = true
			local origFire = mc.AttackedByGoodPeople.Fire
			State.origHooks.goodPeopleFire = origFire
			mc.AttackedByGoodPeople.Fire = function(...)
				if not State.unloaded and (Config.godMode or Config.enemyImmunity) then return nil end
				return origFire(...)
			end
		elseif type(mc.AttackedByGoodPeople) == "function" then
			hm.goodPeople = true
			local origGP = mc.AttackedByGoodPeople
			State.origHooks.goodPeopleFn = origGP
			mc.AttackedByGoodPeople = function(...)
				if not State.unloaded and (Config.godMode or Config.enemyImmunity) then return nil end
				return origGP(...)
			end
		end
	end
	if not hm.eden and mc.LocalEdentree and mc.LocalEdentree.raycastEdentree then
		hm.eden = true
		local orig = mc.LocalEdentree.raycastEdentree
		State.origHooks.eden = orig
		mc.LocalEdentree.raycastEdentree = function(tree, st)
			if not State.unloaded and (Config.enemyImmunity or Config.godMode) then return false end
			return orig(tree, st)
		end
	end
	if not hm.fish and mc.LocalFish and mc.LocalFish.AttackFunction then
		hm.fish = true
		local orig = mc.LocalFish.AttackFunction
		State.origHooks.fish = orig
		mc.LocalFish.AttackFunction = function(...)
			if not State.unloaded and FnSafe.isAutoResistOn() and Events then
				pcall(function() Events.DozerCrouchingCheck:FireServer() end)
				task.wait(0.35)
				pcall(function() Events.DozerAttack:FireServer(true) end)
				return
			end
			return orig(...)
		end
	end
	if not hm.atmos and type(mc.AtmosphereManage) == "table" then
		hm.atmos = true
		State.origHooks.atmosFns = {}
		for k, fn in pairs(mc.AtmosphereManage) do
			if type(fn) == "function" and k ~= "init" then
				State.origHooks.atmosFns[k] = fn
				mc.AtmosphereManage[k] = function(...)
					if not State.unloaded and (Config.fullbright or Config.bypassRestlessDreams) then
						FnSafe.clearAllLightingFogNow()
						return nil
					end
					return fn(...)
				end
			end
		end
	end
	if not hm.lopeeMod then
		hm.lopeeMod = true
		for kMod, modTbl in pairs(mc) do
			local klm = string.lower(tostring(kMod))
			if type(modTbl) == "table" and (klm:find("lopee", 1, true) or klm:find("outofbounds", 1, true)) then
				for fnK, fnV in pairs(modTbl) do
					if type(fnV) == "function" then
						local fkl = string.lower(tostring(fnK))
						if fkl:find("kill", 1, true) or fkl:find("damage", 1, true) or fkl:find("attack", 1, true) or fkl:find("spawn", 1, true) or fkl:find("trigger", 1, true) or fkl:find("jumpscare", 1, true) then
							modTbl[fnK] = function(...)
								if not State.unloaded and not State.botSuiciding and Config.godMode then return nil end
								return fnV(...)
							end
						end
					end
				end
			end
		end
	end
	if not hm.imagNew and type(mc.ImaginaryFriend) == "table" and type(mc.ImaginaryFriend.new) == "function" then
		hm.imagNew = true
		local origImNew = mc.ImaginaryFriend.new
		State.origHooks.imagNew = origImNew
		mc.ImaginaryFriend.new = function(...)
			if not State.unloaded and Config.noImaginary then return nil end
			return origImNew(...)
		end
	end
	if not hm.localDmg and type(mc.LocalDamage) == "table" then
		hm.localDmg = true
		State.origHooks.localDmgFns = {}
		for k, fn in pairs(mc.LocalDamage) do
			if type(fn) == "function" then
				local kl = string.lower(tostring(k))
				if not SAFE_LOCAL_DMG_KEYS[kl] and not kl:find("heal", 1, true) and not kl:find("reset", 1, true) and not kl:find("init", 1, true) then
					State.origHooks.localDmgFns[k] = fn
					mc.LocalDamage[k] = function(...)
						if not State.unloaded and not State.botSuiciding and (Config.godMode or (Config.painlessSyringe and os.clock() < State.painlessUntil)) then
							return nil
						end
						return fn(...)
					end
				end
			end
		end
	end
	if not hm.fixMg and type(mc.FixMiniGame) == "table" then
		hm.fixMg = true
		State.origHooks.fixMgFns = {}
		for k, fn in pairs(mc.FixMiniGame) do
			if type(fn) == "function" then
				local kl = string.lower(tostring(k))
				if kl:find("fail", 1, true) or kl:find("shock", 1, true) or kl:find("wrong", 1, true) or kl:find("miss", 1, true) or kl:find("punish", 1, true) then
					State.origHooks.fixMgFns[k] = fn
					mc.FixMiniGame[k] = function(...)
						if not State.unloaded and Config.godMode then
							return nil
						end
						return fn(...)
					end
				end
			end
		end
	end
end
resolveMainClient()

-- === FEATURE SETTERS ===
local disabledRagConns = {}
function FnSafe.syncAntiRagdollRemotes()
	local wantBlock = (Config.godMode or Config.enemyImmunity) and not State.unloaded
	if not getconnections then return end
	if wantBlock then
		local evF = FnSafe.getEventsFolder()
		if not evF then return end
		local fixedNames = { Rag = true, Skinless_Ragdoll = true, Skinless_Spawn = true, Harpoon_Landed = true, Cement_Death = true }
		for _, rem in ipairs(evF:GetChildren()) do
			if rem:IsA("RemoteEvent") then
				local rl = string.lower(rem.Name)
				local isDwellerGrab = (rl:find("dweller", 1, true) ~= nil and not rl:find("chunk", 1, true) and not rl:find("pickup", 1, true))
					or (rl:find("grab", 1, true) ~= nil and not rl:find("item", 1, true) and not rl:find("chase", 1, true) and not rl:find("glider", 1, true) and not rl:find("abom", 1, true))
				if fixedNames[rem.Name] or isDwellerGrab then
					pcall(function()
						for _, conn in ipairs(getconnections(rem.OnClientEvent)) do
							if conn and conn.Enabled and conn.Disable then
								pcall(function() conn:Disable() end)
								disabledRagConns[#disabledRagConns + 1] = conn
							end
						end
					end)
				end
			end
		end
	else
		for _, conn in ipairs(disabledRagConns) do
			pcall(function() if conn and conn.Enable then conn:Enable() end end)
		end
		table.clear(disabledRagConns)
	end
end

function FnSafe.disarmHazardInstance(obj)
	if not (obj and obj.Parent) then return end
	pcall(function()
		if obj:IsA("BasePart") then
			obj.CanTouch = false
			local tt = obj:FindFirstChildOfClass("TouchTransmitter")
			if tt then tt:Destroy() end
		end
		for _, d in ipairs(obj:GetDescendants()) do
			if d:IsA("BasePart") then
				if d.CanTouch then d.CanTouch = false end
			elseif d:IsA("TouchTransmitter") then
				d:Destroy()
			end
		end
	end)
end

function FnSafe.neutralizeNoGoodModel(m)
	if not (m and m.Parent) then return end
	if not (Config.godMode or Config.enemyImmunity or Config.autoResist) then return end
	pcall(function()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanTouch = false
				d.CanCollide = false
				d.CanQuery = false
			elseif d:IsA("TouchTransmitter") then
				d:Destroy()
			elseif d:IsA("LocalScript") or d:IsA("Script") then
				d.Disabled = true
			elseif d:IsA("Sound") then
				d.Volume = 0
			end
		end
		-- Destroy ONLY Workspace.NoGood itself — NEVER touch Room.Exits or main doors!
		m:Destroy()
	end)
end

function FnSafe.setGodMode(enabled)
	Config.godMode = enabled == true
	if not isInRun() then return end
	local mc = resolveMainClient()
	if mc and type(mc.LocalDamage) == "table" then
		mc.LocalDamage.DamageImunity = Config.godMode
		if mc.LocalDamage.DamageImmunity ~= nil then mc.LocalDamage.DamageImmunity = Config.godMode end
	end
	pcall(function()
		if Config.godMode then CollectionService:AddTag(localPlayer, "GodMode")
		elseif not Config.enemyImmunity then CollectionService:RemoveTag(localPlayer, "GodMode") end
	end)
	FnSafe.syncAntiRagdollRemotes()
end

addConn(CollectionService:GetInstanceRemovedSignal("GodMode"):Connect(function(inst)
	if State.unloaded or State.botSuiciding or inst ~= localPlayer or not isInRun() then return end
	if Config.godMode or Config.enemyImmunity then
		pcall(function() CollectionService:AddTag(localPlayer, "GodMode") end)
	end
end))

function FnSafe.setEnemyImmunity(enabled)
	Config.enemyImmunity = enabled == true
	if not isInRun() then return end
	pcall(function()
		if Config.enemyImmunity then
			CollectionService:AddTag(localPlayer, "GodMode")
			localPlayer:SetAttribute("PandeMinigame", nil)
			localPlayer:SetAttribute("ParasiteImmunity", true)
		else
			if not Config.godMode then CollectionService:RemoveTag(localPlayer, "GodMode") end
			localPlayer:SetAttribute("PandeMinigame", nil)
			localPlayer:SetAttribute("ParasiteImmunity", nil)
		end
	end)
	FnSafe.syncAntiRagdollRemotes()
end

function FnSafe.purgeEyefestationsNow(mc, sweepWorld)
	if State.unloaded or not Config.noEyefestation or not isInRun() then return end
	mc = mc or resolveMainClient()
	if mc then
		if type(mc.Eyefestations) == "table" and (#mc.Eyefestations > 0 or next(mc.Eyefestations) ~= nil) then
			for _, ef in pairs(mc.Eyefestations) do
				if type(ef) == "table" then
					pcall(function()
						ef.Active = false
						ef.Despawning = true
						for _, ck in ipairs({ "Connection", "Conn", "Loop", "Heartbeat", "RenderConn" }) do
							if typeof(ef[ck]) == "RBXScriptConnection" then ef[ck]:Disconnect() end
						end
						for _, pk in ipairs({ "SpawnPart", "Part", "Origin", "Window" }) do
							if typeof(ef[pk]) == "Instance" then ef[pk]:SetAttribute("StartDespawn", true) end
						end
						if typeof(ef.Model) == "Instance" and ef.Model.Parent then
							ef.Model.Parent:SetAttribute("StartDespawn", true)
							ef.Model:SetAttribute("StartDespawn", true)
							ef.Model:Destroy()
						end
					end)
				elseif typeof(ef) == "Instance" and ef.Parent then
					pcall(function()
						ef.Parent:SetAttribute("StartDespawn", true)
						ef:Destroy()
					end)
				end
			end
			table.clear(mc.Eyefestations)
		end
		if mc.ActiveEyefestation then mc.ActiveEyefestation = false end
		if type(mc.CameraModule) == "table" then
			if mc.CameraModule.ForceLookX ~= 0 then mc.CameraModule.ForceLookX = 0 end
			if mc.CameraModule.ForceLookY ~= 0 then mc.CameraModule.ForceLookY = 0 end
		end
		if mc.UI then
			local gaze = mc.UI:FindFirstChild("EyefestationsGaze")
			if gaze and gaze:IsA("ImageLabel") and gaze.ImageTransparency < 1 then
				gaze.ImageTransparency = 1
			end
		end
	end
	if sweepWorld then
		for _, ch in ipairs(Workspace:GetChildren()) do
			if not IGNORE_WS[ch.Name] and string.lower(ch.Name):find("eyefest", 1, true) then
				pcall(function() ch:SetAttribute("StartDespawn", true) ch:Destroy() end)
			end
		end
		local gf = Workspace:FindFirstChild("GameplayFolder")
		local rooms = gf and gf:FindFirstChild("Rooms")
		if rooms then
			for _, rm in ipairs(rooms:GetChildren()) do
				for _, sub in ipairs(rm:GetChildren()) do
					if string.lower(sub.Name):find("eyefest", 1, true) then
						pcall(function()
							sub:SetAttribute("StartDespawn", true)
							if sub:IsA("Model") then sub:Destroy() end
						end)
					end
				end
			end
		end
	end
end

function FnSafe.setNoEyefestation(enabled)
	Config.noEyefestation = enabled == true
	if not Config.noEyefestation or not isInRun() then return end
	FnSafe.purgeEyefestationsNow(resolveMainClient(), true)
end

local searchlightAttrLocks = {}

function FnSafe.applyNoSearchlightsToInst(inst)
	if not (inst and inst.Parent) then return end
	local it = inst:GetAttribute("InteractionType")
	if it ~= "Searchlight" and it ~= "SearchlightBezier" then return end
	pcall(function()
		if Config.noSearchlights then
			if inst:GetAttribute("DisabledEyes") ~= true then
				inst:SetAttribute("DisabledEyes", true)
			end
			local rem = inst:FindFirstChild("RemoteEvent")
			local eyes = inst:FindFirstChild("Eyes")
			if rem and eyes then
				for _, eye in ipairs(eyes:GetChildren()) do rem:FireServer(eye, false) end
			end
			if not searchlightAttrLocks[inst] then
				local c
				c = inst:GetAttributeChangedSignal("DisabledEyes"):Connect(function()
					if State.unloaded then
						if c then c:Disconnect() end
						searchlightAttrLocks[inst] = nil
						return
					end
					if Config.noSearchlights and inst:GetAttribute("DisabledEyes") ~= true then
						inst:SetAttribute("DisabledEyes", true)
						local r2 = inst:FindFirstChild("RemoteEvent")
						local e2 = inst:FindFirstChild("Eyes")
						if r2 and e2 then
							for _, eye in ipairs(e2:GetChildren()) do pcall(function() r2:FireServer(eye, false) end) end
						end
					end
				end)
				searchlightAttrLocks[inst] = c
			end
		else
			if inst:GetAttribute("DisabledEyes") == true then
				inst:SetAttribute("DisabledEyes", false)
			end
		end
	end)
end

function FnSafe.setNoSearchlights(enabled)
	Config.noSearchlights = enabled == true
	if not isInRun() then return end
	for _, inst in ipairs(getInteractList()) do
		FnSafe.applyNoSearchlightsToInst(inst)
	end
	if Config.noSearchlights and localPlayer and localPlayer:GetAttribute("Searchlight_Found") == true then
		pcall(function() localPlayer:SetAttribute("Searchlight_Found", false) end)
	end
end

if localPlayer then
	addConn(localPlayer:GetAttributeChangedSignal("Searchlight_Found"):Connect(function()
		if State.unloaded or not Config.noSearchlights then return end
		if localPlayer:GetAttribute("Searchlight_Found") == true then
			pcall(function() localPlayer:SetAttribute("Searchlight_Found", false) end)
			for _, inst in ipairs(getInteractList()) do
				FnSafe.applyNoSearchlightsToInst(inst)
			end
		end
	end))
end

function FnSafe.setInfOxygen(enabled)
	Config.infOxygen = enabled == true
	if not isInRun() then return end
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

function FnSafe.lockAtmosphereNoFog(atm)
	if not (atm and atm:IsA("Atmosphere")) then return end
	if not State.origAtmosMap[atm] then
		State.origAtmosMap[atm] = { Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare, Offset = atm.Offset }
	end
	-- CRITICAL: Offset MUST be 1 (farthest horizon), NEVER 0 (0 puts fog directly in your face!)
	if atm.Density ~= 0 then atm.Density = 0 end
	if atm.Haze ~= 0 then atm.Haze = 0 end
	if atm.Glare ~= 0 then atm.Glare = 0 end
	if atm.Offset ~= 1 then atm.Offset = 1 end
	if not State.fogPropLocks[atm] then
		local lockConns = {}
		local function snap()
			if State.unloaded or not (Config.fullbright or Config.bypassRestlessDreams) or not isInRun() then return end
			if atm.Density ~= 0 then atm.Density = 0 end
			if atm.Haze ~= 0 then atm.Haze = 0 end
			if atm.Glare ~= 0 then atm.Glare = 0 end
			if atm.Offset ~= 1 then atm.Offset = 1 end
		end
		for _, prop in ipairs({ "Density", "Haze", "Glare", "Offset" }) do
			lockConns[#lockConns + 1] = atm:GetPropertyChangedSignal(prop):Connect(snap)
		end
		State.fogPropLocks[atm] = lockConns
	end
end

function FnSafe.clearAllLightingFogNow()
	if Lighting.FogStart < 900000 then Lighting.FogStart = 1000000 end
	if Lighting.FogEnd < 900000 then Lighting.FogEnd = 1000000 end
	for _, ch in ipairs(Lighting:GetChildren()) do
		if ch:IsA("Atmosphere") then
			FnSafe.lockAtmosphereNoFog(ch)
		end
	end
end

addConn(Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function()
	if not State.unloaded and isInRun() and (Config.fullbright or Config.bypassRestlessDreams) and Lighting.FogEnd < 900000 then
		Lighting.FogEnd = 1000000
	end
end))
addConn(Lighting:GetPropertyChangedSignal("FogStart"):Connect(function()
	if not State.unloaded and isInRun() and (Config.fullbright or Config.bypassRestlessDreams) and Lighting.FogStart < 900000 then
		Lighting.FogStart = 1000000
	end
end))

function FnSafe.restoreAllLightingFog()
	Lighting.FogStart = State.origLighting.FogStart
	Lighting.FogEnd = State.origLighting.FogEnd
	for atm, orig in pairs(State.origAtmosMap) do
		if atm and atm.Parent then
			pcall(function()
				atm.Density = orig.Density
				atm.Haze = orig.Haze
				atm.Glare = orig.Glare
				atm.Offset = orig.Offset
			end)
		end
	end
end

function FnSafe.applyFullbrightNow()
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(185, 185, 185)
	Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 185)
	Lighting.GlobalShadows = false
	FnSafe.clearAllLightingFogNow()
end

function FnSafe.setFullbright(enabled)
	Config.fullbright = enabled == true
	if Config.fullbright and isInRun() then
		FnSafe.applyFullbrightNow()
	else
		Lighting.Brightness = State.origLighting.Brightness
		Lighting.Ambient = State.origLighting.Ambient
		Lighting.OutdoorAmbient = State.origLighting.OutdoorAmbient
		Lighting.GlobalShadows = State.origLighting.GlobalShadows
		if not Config.bypassRestlessDreams then
			FnSafe.restoreAllLightingFog()
		end
	end
end

-- === RESTLESS DREAMS BYPASS (NUKES PERSISTENT FOG, ATMOSPHERES, BLUR/DOF, FOG PARTICLES & OVERLAYS!) ===
local function isFogEffectName(nm)
	local l = string.lower(tostring(nm or ""))
	return l:find("fog", 1, true) ~= nil or l:find("mist", 1, true) ~= nil
		or l:find("restless", 1, true) ~= nil or l:find("dream", 1, true) ~= nil
		or l:find("haze", 1, true) ~= nil or l:find("silent", 1, true) ~= nil
		or l:find("smoke", 1, true) ~= nil or l:find("blind", 1, true) ~= nil
		or l:find("vignette", 1, true) ~= nil
end

function FnSafe.suppressRestlessObj(obj, forceCamLayer)
	if not (obj and obj.Parent) then return end
	if obj:IsA("DepthOfFieldEffect") or obj:IsA("BlurEffect") or obj:IsA("Clouds") then
		if State.origRestlessObjs[obj] == nil then State.origRestlessObjs[obj] = { prop = "Enabled", val = obj.Enabled } end
		if obj.Enabled then obj.Enabled = false end
		if not State.fogPropLocks[obj] then
			State.fogPropLocks[obj] = { obj:GetPropertyChangedSignal("Enabled"):Connect(function()
				if not State.unloaded and isInRun() and Config.bypassRestlessDreams and obj.Enabled then
					obj.Enabled = false
				end
			end) }
		end
	elseif obj:IsA("ColorCorrectionEffect") and (isFogEffectName(obj.Name) or (Config.godMode and obj.Name == "CementShoesDeath")) then
		if State.origRestlessObjs[obj] == nil then State.origRestlessObjs[obj] = { prop = "Enabled", val = obj.Enabled } end
		if obj.Enabled then obj.Enabled = false end
	elseif (obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") or obj:IsA("SurfaceGui") or obj:IsA("BillboardGui")) and (forceCamLayer or isFogEffectName(obj.Name .. " " .. (obj.Parent and obj.Parent.Name or ""))) then
		if State.origRestlessObjs[obj] == nil then
			State.origRestlessObjs[obj] = { prop = "Enabled", val = obj.Enabled, rate = obj:IsA("ParticleEmitter") and obj.Rate or nil }
		end
		if obj.Enabled then obj.Enabled = false end
		if obj:IsA("ParticleEmitter") then
			if obj.Rate ~= 0 then obj.Rate = 0 end
			pcall(function() obj:Clear() end)
		end
		if not State.fogPropLocks[obj] then
			local conns = { obj:GetPropertyChangedSignal("Enabled"):Connect(function()
				if not State.unloaded and isInRun() and Config.bypassRestlessDreams and obj.Enabled then
					obj.Enabled = false
					if obj:IsA("ParticleEmitter") then pcall(function() obj:Clear() end) end
				end
			end) }
			if obj:IsA("ParticleEmitter") then
				conns[2] = obj:GetPropertyChangedSignal("Rate"):Connect(function()
					if not State.unloaded and isInRun() and Config.bypassRestlessDreams and obj.Rate ~= 0 then
						obj.Rate = 0
						pcall(function() obj:Clear() end)
					end
				end)
			end
			State.fogPropLocks[obj] = conns
		end
	elseif (obj:IsA("BasePart") or obj:IsA("Decal") or obj:IsA("Texture")) and (forceCamLayer or isFogEffectName(obj.Name .. " " .. (obj.Parent and obj.Parent.Name or ""))) then
		if State.origRestlessObjs[obj] == nil then State.origRestlessObjs[obj] = { prop = "Transparency", val = obj.Transparency } end
		if obj.Transparency < 1 then obj.Transparency = 1 end
		if forceCamLayer and not State.fogPropLocks[obj] then
			State.fogPropLocks[obj] = { obj:GetPropertyChangedSignal("Transparency"):Connect(function()
				if not State.unloaded and isInRun() and Config.bypassRestlessDreams and obj.Transparency < 1 then obj.Transparency = 1 end
			end) }
		end
	elseif obj:IsA("GuiObject") and isFogEffectName(obj.Name) then
		if State.origRestlessObjs[obj] == nil then State.origRestlessObjs[obj] = { prop = "Visible", val = obj.Visible } end
		if obj.Visible then obj.Visible = false end
	end
end

function FnSafe.isCharFogObj(d)
	if not (d and d.Parent) then return false end
	if d:IsA("ParticleEmitter") then
		local pn = d.Parent.Name
		if pn == "PlayerFog" or string.lower(pn):find("fog", 1, true) or d:FindFirstAncestor("PlayerFog") then return true end
		if pn:match("^Part%d+$") and (d.Name == "Effect" or isFogEffectName(d.Name)) then return true end
	end
	return false
end

function FnSafe.sweepCharFogNow(charModel)
	if State.unloaded or not isInRun() or not Config.bypassRestlessDreams then return end
	local c = charModel or (localPlayer and localPlayer.Character)
	if not (c and c.Parent) then return end
	for _, d in ipairs(c:GetDescendants()) do
		if FnSafe.isCharFogObj(d) then
			FnSafe.suppressRestlessObj(d, true)
		end
	end
end

function FnSafe.sweepRestlessDreamsNow()
	if State.unloaded or not isInRun() or not Config.bypassRestlessDreams then return end
	FnSafe.clearAllLightingFogNow()
	FnSafe.sweepCharFogNow(localPlayer and localPlayer.Character)
	for _, ch in ipairs(Lighting:GetChildren()) do
		FnSafe.suppressRestlessObj(ch, false)
	end
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	if terr then
		for _, tc in ipairs(terr:GetChildren()) do
			if tc:IsA("Clouds") then FnSafe.suppressRestlessObj(tc, false) end
		end
	end
	local camNow = Workspace.CurrentCamera
	if camNow then
		for _, ch in ipairs(camNow:GetChildren()) do
			local cn = string.lower(ch.Name)
			if ch:IsA("Folder") or (ch:IsA("Model") and not cn:find("coagulate", 1, true) and not cn:find("hand", 1, true) and not cn:find("arm", 1, true)) then
				for _, d in ipairs(ch:GetDescendants()) do FnSafe.suppressRestlessObj(d, true) end
			elseif ch:IsA("BasePart") or ch:IsA("ParticleEmitter") or ch:IsA("Beam") then
				FnSafe.suppressRestlessObj(ch, true)
			end
		end
	end
	for _, fnm in ipairs({ "AddTempStuffHere", "VoxelParticles" }) do
		local root = Workspace:FindFirstChild(fnm)
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				local isBigFog = d:IsA("ParticleEmitter") or (d:IsA("BasePart") and d.Transparency > 0 and d.Transparency < 1 and d.Size.Magnitude > 14)
				FnSafe.suppressRestlessObj(d, isBigFog)
			end
		end
	end
	for _, ch in ipairs(Workspace:GetChildren()) do
		if not IGNORE_WS[ch.Name] and isFogEffectName(ch.Name) then
			FnSafe.suppressRestlessObj(ch, true)
			for _, d in ipairs(ch:GetDescendants()) do FnSafe.suppressRestlessObj(d, true) end
		end
	end
end

function FnSafe.setBypassRestlessDreams(enabled)
	Config.bypassRestlessDreams = enabled == true
	if Config.bypassRestlessDreams and isInRun() then
		FnSafe.sweepRestlessDreamsNow()
	else
		for obj, rec in pairs(State.origRestlessObjs) do
			if obj and obj.Parent then
				pcall(function()
					obj[rec.prop] = rec.val
					if rec.rate ~= nil and obj:IsA("ParticleEmitter") then obj.Rate = rec.rate end
				end)
			end
		end
		table.clear(State.origRestlessObjs)
		if not Config.fullbright then
			FnSafe.restoreAllLightingFog()
		end
	end
end

addConn(Lighting.ChildAdded:Connect(function(ch)
	if State.unloaded or not isInRun() then return end
	if Config.fullbright or Config.bypassRestlessDreams then
		task.defer(FnSafe.clearAllLightingFogNow)
	end
	if Config.bypassRestlessDreams then
		task.defer(FnSafe.suppressRestlessObj, ch)
	end
end))

-- === HOT POTATO BYPASS (VIRTUAL CROUCH ON CLIENT+SERVER + NORMAL STANDING CAMERA HEIGHT!) ===
function FnSafe.findCrouchRemotes()
	local list = {}
	local rsCr = ReplicatedStorage:FindFirstChild("CrouchEvent")
	if rsCr and rsCr:IsA("RemoteEvent") then
		State.crouchRemotes[rsCr] = true
		list[#list + 1] = rsCr
	end
	local evF = FnSafe.getEventsFolder()
	if evF then
		for _, ch in ipairs(evF:GetChildren()) do
			if ch:IsA("RemoteEvent") then
				local l = string.lower(ch.Name)
				if l:find("crouch", 1, true) and not l:find("dozer", 1, true) then
					State.crouchRemotes[ch] = true
					list[#list + 1] = ch
				end
			end
		end
	end
	return list
end

function FnSafe.enforceHotPotatoCrouch(forceRemote)
	if State.unloaded or not isInRun() or not Config.bypassHotPotato then return end
	local mc = resolveMainClient()
	if FnSafe.isEffectivelyDead(mc) or (mc and mc.LockerState) then return end
	if FnSafe.isInAbominationChase(mc) or FnSafe.isInFirewallSequence(mc) then return end
	local cObj = localPlayer and localPlayer:FindFirstChild("Crouching")
	local wasStanding = (cObj and cObj:IsA("BoolValue") and cObj.Value ~= true)
		or (localPlayer and localPlayer:GetAttribute("IsCrouching") ~= true)
	if cObj and cObj:IsA("BoolValue") and cObj.Value ~= true then
		pcall(function() cObj.Value = true end)
	end
	if localPlayer and localPlayer:GetAttribute("IsCrouching") ~= true then
		pcall(function() localPlayer:SetAttribute("IsCrouching", true) end)
	end
	if mc and mc.Crouching then
		if typeof(mc.Crouching) == "Instance" and mc.Crouching:IsA("BoolValue") and mc.Crouching.Value ~= true then
			pcall(function() mc.Crouching.Value = true end)
		elseif type(mc.Crouching) == "boolean" and mc.Crouching ~= true then
			mc.Crouching = true
		end
	end
	local now = os.clock()
	if (wasStanding or forceRemote) and (now - (State.hotPotatoLastPulse or 0)) >= 0.35 then
		State.hotPotatoLastPulse = now
		for _, rem in ipairs(FnSafe.findCrouchRemotes()) do
			pcall(function() rem:FireServer(true) end)
		end
	end
end

function FnSafe.setBypassHotPotato(enabled)
	Config.bypassHotPotato = enabled == true
	if not isInRun() then return end
	if Config.bypassHotPotato then
		FnSafe.enforceHotPotatoCrouch(true)
	else
		local cObj = localPlayer and localPlayer:FindFirstChild("Crouching")
		if cObj and cObj:IsA("BoolValue") then pcall(function() cObj.Value = false end) end
		if localPlayer then pcall(function() localPlayer:SetAttribute("IsCrouching", false) end) end
		for _, rem in ipairs(FnSafe.findCrouchRemotes()) do
			pcall(function() rem:FireServer(false) end)
		end
		local mc = resolveMainClient()
		if mc and mc.CameraModule then
			mc.CameraModule.CrouchWalkSpeed = Config.crouchSpeedBoost and Config.crouchSpeedVal or 10
		end
	end
end

do
	local cWatch = localPlayer and localPlayer:FindFirstChild("Crouching")
	if cWatch and cWatch:IsA("BoolValue") then
		addConn(cWatch:GetPropertyChangedSignal("Value"):Connect(function()
			if not State.unloaded and isInRun() and Config.bypassHotPotato and cWatch.Value == false then
				task.defer(FnSafe.enforceHotPotatoCrouch, true)
			end
		end))
	end
end

-- === WALL DWELLER NEUTRALIZER + CAMERA & MOVEMENT RECOVERY ===
function FnSafe.scareAndDisarmDweller(dw)
	if not (dw and dw.Parent) then return end
	local ev = dw:FindFirstChild("Events") and dw.Events:FindFirstChild("RemoteEvent")
	if ev and ev:IsA("RemoteEvent") then
		State.dwellerRemotes[ev] = true
		if dw:GetAttribute("State") ~= "Scared" then
			-- (nil, true, true) = player looking directly at Dweller -> scares it away instead of triggering DwellerAttack!
			pcall(function() ev:FireServer(nil, true, true) end)
		end
	end
	for _, d in ipairs(dw:GetDescendants()) do
		if d:IsA("RemoteEvent") then
			State.dwellerRemotes[d] = true
			if string.lower(d.Name):find("scare", 1, true) then
				pcall(function() d:FireServer(true) end)
			end
		elseif (Config.godMode or Config.enemyImmunity) and d:IsA("LocalScript") and not d.Disabled then
			pcall(function() d.Disabled = true end)
		end
	end
	if Config.godMode or Config.enemyImmunity then
		FnSafe.disarmHazardInstance(dw)
	end
end

function FnSafe.fixCameraAndMovement(showToast)
	local mc = resolveMainClient()
	local char, hrp, hum = getRoot()
	if FnSafe.isEffectivelyDead(mc) then return end
	-- 1. Break any foreign monster grab welds / constraints attached to character
	if char then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Motor6D") then
				local p0, p1 = d.Part0, d.Part1
				local foreign0 = p0 and p0.Parent and not p0:IsDescendantOf(char)
				local foreign1 = p1 and p1.Parent and not p1:IsDescendantOf(char)
				if foreign0 or foreign1 then
					local other = foreign0 and p0 or p1
					local anc = other and other:FindFirstAncestorOfClass("Model")
					local nm = string.lower((anc and anc.Name or "") .. " " .. (other and other.Name or ""))
					if nm:find("dweller", 1, true) or nm:find("monster", 1, true) or nm:find("skinless", 1, true)
						or nm:find("grab", 1, true) or nm:find("hand", 1, true) or nm:find("feeder", 1, true) then
						pcall(function() d:Destroy() end)
					end
				end
			end
		end
	end
	-- 2. Restore HRP physics & upright orientation
	if hrp then
		if not State.isAvoiding and not (mc and mc.LockerState) then
			pcall(function() hrp.Anchored = false end)
		end
		if not Config.flyEnabled and not Config.afkBotEnabled and not State.isAvoiding then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				if hrp.CFrame.UpVector.Y < 0.8 then
					local lv = hrp.CFrame.LookVector
					local flat = Vector3.new(lv.X, 0, lv.Z)
					hrp.CFrame = flat.Magnitude > 0.01 and CFrame.lookAt(hrp.Position, hrp.Position + flat) or CFrame.new(hrp.Position)
				end
			end)
		end
	end
	-- 3. Restore Humanoid states & walkspeed
	if hum and hum.Health > 0 then
		pcall(function()
			if not Config.flyEnabled and not Config.afkBotEnabled then
				hum.PlatformStand = false
				hum.AutoRotate = true
				local st = hum:GetState()
				if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.Physics then
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end
			end
			if hum.WalkSpeed <= 0 and not Config.flyEnabled then
				hum.WalkSpeed = Config.walkSpeedBoost and Config.walkSpeedVal or 16
			end
		end)
	end
	-- 4. Restore Pressure CameraModule & Roblox Camera
	if localPlayer and localPlayer:GetAttribute("IsInCutscene") then
		pcall(function() localPlayer:SetAttribute("IsInCutscene", nil) end)
	end
	if mc then
		pcall(function() mc.CantOverrideCFrame = false end)
		if type(mc.CameraModule) == "table" then
			pcall(function()
				mc.CameraModule.CanControl = true
				mc.CameraModule.LockTween = false
				mc.CameraModule.ForceLookX = 0
				mc.CameraModule.ForceLookY = 0
				if State.normalCamType ~= nil and mc.CameraModule.CameraType ~= State.normalCamType then
					mc.CameraModule.CameraType = State.normalCamType
				end
			end)
		end
	end
	local cam = Workspace.CurrentCamera
	if cam then
		pcall(function()
			if hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
			if isInRun() and cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
		end)
	end
	if showToast then
		notifyUser("Camera Fix", T("cam_fixed"), "check", 2.5)
	end
end

function FnSafe.applyInstantPromptOnInteract(inst)
	if not (inst and inst:IsDescendantOf(Workspace)) then return end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not State.blockedPrompts[d] then
			if FnLoot.isPromptOnCodeBreacherLock and FnLoot.isPromptOnCodeBreacherLock(d) then
				-- Keep native HoldDuration on red/CodeBreacher locks so manual E never fails hold validation
			else
				if d:GetAttribute("OrigHoldDuration") == nil then
					d:SetAttribute("OrigHoldDuration", d.HoldDuration)
				end
				if d:GetAttribute("OrigMaxDist") == nil then
					d:SetAttribute("OrigMaxDist", d.MaxActivationDistance)
				end
				d.HoldDuration = 0
				State.modifiedPrompts[d] = true
			end
		end
	end
end

function FnSafe.setInstantPrompts(enabled)
	Config.instantPrompts = enabled == true
	if Config.instantPrompts and isInRun() then
		task.spawn(function()
			local list = getInteractList()
			for idx, inst in ipairs(list) do
				if State.unloaded or not Config.instantPrompts then break end
				FnSafe.applyInstantPromptOnInteract(inst)
				if idx % 35 == 0 then task.wait() end
			end
		end)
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

addConn(CollectionService:GetInstanceAddedSignal("Interact"):Connect(function(inst)
	if State.unloaded or not isInRun() then return end
	if Config.instantPrompts then
		task.defer(FnSafe.applyInstantPromptOnInteract, inst)
	end
	if Config.noSearchlights then
		task.defer(FnSafe.applyNoSearchlightsToInst, inst)
	end
end))

function FnSafe.enforceZeroHoldOnPrompt(pr)
	if State.unloaded or not isInRun() or not Config.instantPrompts or State.blockedPrompts[pr] then return end
	if FnLoot.isPromptOnCodeBreacherLock and FnLoot.isPromptOnCodeBreacherLock(pr) then return end
	if pr:GetAttribute("OrigHoldDuration") == nil then
		pr:SetAttribute("OrigHoldDuration", pr.HoldDuration)
	end
	if pr.HoldDuration > 0 then
		pr.HoldDuration = 0
	end
	State.modifiedPrompts[pr] = true
end

addConn(ProximityPromptService.PromptShown:Connect(FnSafe.enforceZeroHoldOnPrompt))
addConn(ProximityPromptService.PromptButtonHoldBegan:Connect(function(pr, plr)
	if plr == localPlayer then FnSafe.enforceZeroHoldOnPrompt(pr) end
end))

-- === INSTANT MEDKIT + INSTANT PAINLESS SYRINGE (SUPPORTS PRESSURE'S CHARACTER-MODEL ITEMS!) ===
function FnSafe.isSyringeName(nm)
	local low = string.lower(tostring(nm or ""))
	return low:find("sprint", 1, true) ~= nil or low:find("neostyk", 1, true) ~= nil
		or low:find("healthboost", 1, true) ~= nil or low:find("cocktail", 1, true) ~= nil
		or low:find("perithesene", 1, true) ~= nil
		or low:find("syringe", 1, true) ~= nil or low:find("adrenaline", 1, true) ~= nil
end

function FnSafe.isMedkitName(nm)
	local low = string.lower(tostring(nm or ""))
	return low:find("medkit", 1, true) ~= nil or low:find("bandage", 1, true) ~= nil
end

function FnSafe.isActionConsumableTrack(tr)
	if not tr or not tr.IsPlaying or tr.Looped then return false end
	local prio = tr.Priority
	if prio == Enum.AnimationPriority.Action or prio == Enum.AnimationPriority.Action2
		or prio == Enum.AnimationPriority.Action3 or prio == Enum.AnimationPriority.Action4 then
		return true
	end
	local low = string.lower(tostring(tr.Name or ""))
	return low:find("med", 1, true) ~= nil or low:find("heal", 1, true) ~= nil
		or low:find("band", 1, true) ~= nil or low:find("sprint", 1, true) ~= nil
		or low:find("neo", 1, true) ~= nil or low:find("syr", 1, true) ~= nil
		or low:find("use", 1, true) ~= nil or low:find("inject", 1, true) ~= nil
end

function FnSafe.boostConsumableAnimationsNow(heldModel)
	local _, _, hum = getRoot()
	local anim = hum and hum:FindFirstChildOfClass("Animator")
	if anim then
		for _, tr in ipairs(anim:GetPlayingAnimationTracks()) do
			if FnSafe.isActionConsumableTrack(tr) and tr.Speed > 0 and tr.Speed < 10 then
				pcall(function() tr:AdjustSpeed(12) end)
			end
		end
	end
	if heldModel and heldModel.Parent then
		for _, d in ipairs(heldModel:GetDescendants()) do
			if d:IsA("Animator") or d:IsA("AnimationController") then
				local ok, tracks = pcall(function() return d:GetPlayingAnimationTracks() end)
				if ok and tracks then
					for _, tr in ipairs(tracks) do
						if not tr.Looped and tr.Speed > 0 and tr.Speed < 10 then
							pcall(function() tr:AdjustSpeed(12) end)
						end
					end
				end
			end
		end
	end
	local cam = Workspace.CurrentCamera
	if cam then
		for _, d in ipairs(cam:GetDescendants()) do
			if d:IsA("Animator") then
				for _, tr in ipairs(d:GetPlayingAnimationTracks()) do
					if not tr.Looped and tr.Speed > 0 and tr.Speed < 10 then
						pcall(function() tr:AdjustSpeed(12) end)
					end
				end
			end
		end
	end
	local mc = resolveMainClient()
	if mc and type(mc.Animations) == "table" then
		for k, tr in pairs(mc.Animations) do
			if typeof(tr) == "Instance" and tr:IsA("AnimationTrack") and tr.IsPlaying and not tr.Looped then
				local kl = string.lower(tostring(k))
				if kl:find("med", 1, true) or kl:find("heal", 1, true) or kl:find("band", 1, true)
					or kl:find("sprint", 1, true) or kl:find("neo", 1, true) or kl:find("syr", 1, true) then
					if tr.Speed > 0 and tr.Speed < 10 then
						pcall(function() tr:AdjustSpeed(12) end)
					end
				end
			end
		end
	end
end

function FnSafe.getActiveConsumableModelInChar(char)
	if not char then return nil, false, false end
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Model") or ch:IsA("Tool") then
			if FnSafe.isMedkitName(ch.Name) then return ch, true, false end
			if FnSafe.isSyringeName(ch.Name) then return ch, false, true end
		end
	end
	return nil, false, false
end

function FnSafe.hookConsumableTool(tool)
	if not (tool and tool:IsA("Tool")) then return end
	if tool:GetAttribute("CsConsumableHooked") then return end
	tool:SetAttribute("CsConsumableHooked", true)

	addConn(tool.Activated:Connect(function()
		if State.unloaded then return end
		if FnSafe.isSyringeName(tool.Name) and Config.painlessSyringe then
			State.painlessUntil = os.clock() + 2.8
		end
		if Config.instantMedSyringe and (FnSafe.isSyringeName(tool.Name) or FnSafe.isMedkitName(tool.Name)) then
			FnSafe.boostConsumableAnimationsNow(tool)
		end
	end))
end

addConn(UIS.InputBegan:Connect(function(inp, gp)
	if gp or State.unloaded or not isInRun() then return end
	local char = localPlayer and localPlayer.Character
	local held, isMed, isSyr = FnSafe.getActiveConsumableModelInChar(char)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 then
		if isSyr and Config.painlessSyringe then
			State.painlessUntil = os.clock() + 3.0
		end
		if (isMed or isSyr) and Config.instantMedSyringe then
			task.defer(FnSafe.boostConsumableAnimationsNow, held)
		end
	elseif inp.UserInputType == Enum.UserInputType.Keyboard then
		local mc = resolveMainClient()
		local nk = mc and mc.NeoStykBoundKey
		if nk and inp.KeyCode == nk then
			local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
			local neoVal = pf and pf:FindFirstChild("NeoStyk")
			if neoVal and (neoVal:IsA("IntValue") or neoVal:IsA("NumberValue")) and neoVal.Value > 0 then
				if Config.painlessSyringe then
					State.painlessUntil = os.clock() + 3.0
				end
				if Config.instantMedSyringe then
					task.defer(FnSafe.boostConsumableAnimationsNow, held)
				end
			end
		end
	end
end))

-- === STACK-SAFE, DUPLICATE-SAFE INSTANT AUTO-LOOT ===
function FnLoot.getEntryStackCount(obj)
	if not obj then return 0 end
	-- In Pressure, NormalKeyCard/InnerKeyCard/RidgeKeyCard are NumberValue with Value=0 in PF.Inventory!
	-- Their existence in Inventory means you own 1; stackable items (CodeBreacher, Medkit) store count >= 1.
	if obj:IsA("IntValue") or obj:IsA("NumberValue") then
		return math.max(1, obj.Value)
	end
	for _, attr in ipairs({ "Amount", "Count", "Uses", "Copies", "Quantity", "Stack" }) do
		local v = obj:GetAttribute(attr)
		if type(v) == "number" then return math.max(1, v) end
	end
	for _, ch in ipairs(obj:GetChildren()) do
		if ch:IsA("IntValue") or ch:IsA("NumberValue") then
			local ln = string.lower(ch.Name)
			if ln == "amount" or ln == "count" or ln == "uses" or ln == "quantity" or ln == "stack" then
				return math.max(1, ch.Value)
			end
		end
	end
	return 1
end

function FnLoot.getInventoryToolsAndCount()
	local tools = {}
	local seenNames = {}
	local slotCount = 0
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	local inv = pf and pf:FindFirstChild("Inventory")
	if inv then
		for _, ch in ipairs(inv:GetChildren()) do
			table.insert(tools, ch)
			seenNames[ch.Name] = true
			slotCount = slotCount + 1
		end
	end
	local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
	if bp then
		for _, ch in ipairs(bp:GetChildren()) do
			if ch:IsA("Tool") then
				table.insert(tools, ch)
				if not seenNames[ch.Name] then
					seenNames[ch.Name] = true
					slotCount = slotCount + 1
				end
			end
		end
	end
	local char = localPlayer and localPlayer.Character
	local eq = char and char:FindFirstChildOfClass("Tool")
	if eq then
		table.insert(tools, eq)
		if not seenNames[eq.Name] then
			seenNames[eq.Name] = true
			slotCount = slotCount + 1
		end
	end
	return tools, slotCount
end

function FnLoot.getOwnedStackCount(keyword, excludeKeyword)
	local bestCount = 0
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	local inv = pf and pf:FindFirstChild("Inventory")
	if inv then
		local invSum = 0
		for _, ch in ipairs(inv:GetChildren()) do
			local low = string.lower(ch.Name .. " " .. tostring(ch:GetAttribute("DisplayName") or ""))
			if low:find(keyword, 1, true) and (not excludeKeyword or not low:find(excludeKeyword, 1, true)) then
				local c = FnLoot.getEntryStackCount(ch)
				if c > 0 then invSum = invSum + c end
			end
		end
		bestCount = math.max(bestCount, invSum)
	end
	local bpSum = 0
	local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
	local char = localPlayer and localPlayer.Character
	for _, holder in ipairs({ bp, char }) do
		if holder then
			for _, ch in ipairs(holder:GetChildren()) do
				if ch:IsA("Tool") then
					local low = string.lower(ch.Name .. " " .. tostring(ch:GetAttribute("DisplayName") or ""))
					if low:find(keyword, 1, true) and (not excludeKeyword or not low:find(excludeKeyword, 1, true)) then
						local c = FnLoot.getEntryStackCount(ch)
						if c > 0 then bpSum = bpSum + c end
					end
				end
			end
		end
	end
	return math.max(bestCount, bpSum)
end

function FnLoot.isStackFullInPlayerFolder(exactCurName, exactMaxName, kindKeyword)
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	if not pf then return false end
	local cObj = exactCurName and pf:FindFirstChild(exactCurName)
	local mObj = exactMaxName and pf:FindFirstChild(exactMaxName)
	if cObj and (cObj:IsA("IntValue") or cObj:IsA("NumberValue")) then
		local maxV = (mObj and (mObj:IsA("IntValue") or mObj:IsA("NumberValue"))) and mObj.Value or 5
		return cObj.Value >= maxV
	end
	local curVal, maxVal = nil, nil
	for _, ch in ipairs(pf:GetChildren()) do
		if ch:IsA("IntValue") or ch:IsA("NumberValue") then
			local low = string.lower(ch.Name)
			if low:find(kindKeyword, 1, true) then
				if low:find("max", 1, true) then maxVal = ch.Value
				else curVal = ch.Value end
			end
		end
	end
	if curVal ~= nil then
		return curVal >= (maxVal or 5)
	end
	return false
end

function FnLoot.getChargePercent(obj)
	if not obj then return 100 end
	for _, attr in ipairs({ "Charge", "Battery", "Durability", "Power", "Energy" }) do
		local v = obj:GetAttribute(attr)
		if type(v) == "number" then return v end
	end
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("NumberValue") or d:IsA("IntValue") then
			local ln = string.lower(d.Name)
			if ln == "charge" or ln == "battery" or ln == "durability" or ln == "power" then
				return d.Value
			end
		end
	end
	return 100
end

function FnLoot.shouldAutoCollectInstance(inst)
	if not (inst and inst:IsDescendantOf(Workspace)) then return false end
	if FnLoot.isShopItem(inst) then return false end

	local it = inst:GetAttribute("InteractionType")
	-- 1. Research ($5, $10, $15, $25, $50 DNA Vial, $75 Blueprint, $100-$500) & Unique Lore Documents — ALWAYS before item blacklist!
	if it == "CurrencyBase" then
		return Config.lootResearch
	end
	if it == "Document" then
		return Config.lootDocuments
	end

	if FnLoot.isItemBlacklisted(inst) then return false end

	local dName = tostring(inst:GetAttribute("DisplayName") or inst.Name)
	local iName = tostring(inst:GetAttribute("ItemName") or inst.Name)
	local combined = string.lower(tostring(inst.Name) .. " " .. dName .. " " .. iName)
	local tools, slotCount = FnLoot.getInventoryToolsAndCount()

	-- 2. Batteries / NeoStyk / Oxygen (match BOTH InteractionType AND Name! STOP when 5/5 full!)
	if it == "Battery" or combined:find("battery", 1, true) or combined:find("batteries", 1, true) then
		return not FnLoot.isStackFullInPlayerFolder("Batteries", "MaxBatteries", "batter")
	end
	if it == "NeoStykPickup" or combined:find("neostyk", 1, true) then
		return not FnLoot.isStackFullInPlayerFolder("NeoStyk", "MaxNeoStyk", "neostyk")
	end
	if it == "OxygenTank" then
		return true
	end

	-- 3. Keys / Passwords / CodeBreacher (ALL Keycard types: Normal/Blue, Ridge/Orange, Inner/Purple, Red/Special — tracked per type!)
	local itLow = string.lower(tostring(it or ""))
	if it == "KeyCard" or it == "InnerKeyCard" or it == "RidgeKeyCard" or it == "OrangeKeyCard" or it == "PasswordPaper"
		or itLow:find("keycard", 1, true) or itLow:find("key_card", 1, true)
		or combined:find("keycard", 1, true) or combined:find("key card", 1, true)
		or combined:find("ridgekey", 1, true) or combined:find("passcard", 1, true) or combined:find("accesscard", 1, true)
		or combined:find("codebreacher", 1, true) or combined:find("code breacher", 1, true) then
		if not Config.lootKeys then return false end
		local isInnerPickup = (it == "InnerKeyCard") or combined:find("inner", 1, true) ~= nil or combined:find("purple", 1, true) ~= nil
		local isOrangePickup = (it == "RidgeKeyCard" or it == "OrangeKeyCard") or combined:find("ridge", 1, true) ~= nil or combined:find("orange", 1, true) ~= nil
		local isBreacherPickup = combined:find("breacher", 1, true) ~= nil
		local isPassPickup = (it == "PasswordPaper") or combined:find("password", 1, true) ~= nil

		if isBreacherPickup then
			local ownedB = FnLoot.getOwnedStackCount("breacher")
			return ownedB < 3 and (ownedB > 0 or slotCount < 7)
		end
		if isPassPickup then
			-- Compare THIS paper's specific code (never get blocked by an old Code from an earlier room!)
			local cg = inst:FindFirstChild("Code") and inst.Code:FindFirstChild("SurfaceGui")
			local tl = cg and cg:FindFirstChild("TextLabel")
			local paperCode = tl and tostring(tl.Text or "") or ""
			local curCode = tostring(localPlayer:GetAttribute("Code") or "")
			if paperCode ~= "" and curCode == paperCode then
				return false
			end
			return true
		end
		if isInnerPickup then
			return FnLoot.getOwnedStackCount("inner") == 0 and FnLoot.getOwnedStackCount("purple") == 0
		end
		if isOrangePickup then
			return FnLoot.getOwnedStackCount("ridge") == 0 and FnLoot.getOwnedStackCount("orange") == 0
		end
		-- Check duplicate strictly by exact card name (or NormalKeyCard) so Normal never blocks Orange/Purple/Special cards!
		local exactLow = string.lower(tostring(inst.Name))
		if exactLow ~= "" and FnLoot.getOwnedStackCount(exactLow) > 0 then
			return false
		end
		return true
	end

	-- 4. HealthCrate (Abomination / Firewall Cocktail 'Perithesene' & Medkit crates) + Tools / Items
	if it == "HealthCrate" then
		local pr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
		if pr and not pr.Enabled then return false end
		local crateItem = string.lower(tostring(inst:GetAttribute("Item") or dName))
		if crateItem:find("medkit", 1, true) then
			local ownedM = FnLoot.getOwnedStackCount("medkit")
			return ownedM < 2 and (ownedM > 0 or slotCount < 7)
		end
		if crateItem:find("healthboost", 1, true) or crateItem:find("cocktail", 1, true) or crateItem:find("perithesene", 1, true) then
			local ownedH = FnLoot.getOwnedStackCount("healthboost")
			return ownedH < 5 and (ownedH > 0 or slotCount < 7)
		end
		return slotCount < 7
	end
	if it == "ItemBase" or it == "DwellerPickup" then
		-- Medkit stack cap is 2 (even if Firewall container gave 3, NEVER spam pickup when >= 2!)
		if combined:find("medkit", 1, true) then
			local ownedM = FnLoot.getOwnedStackCount("medkit")
			return ownedM < 2 and (ownedM > 0 or slotCount < 7)
		end
		-- SPRINT syringe stack cap is 5
		if combined:find("sprint", 1, true) then
			local ownedS = FnLoot.getOwnedStackCount("sprint")
			return ownedS < 5 and (ownedS > 0 or slotCount < 7)
		end
		local maxStack = inst:GetAttribute("MaxStack")
		if type(maxStack) == "number" and maxStack >= 1 then
			local ownedSame = FnLoot.getOwnedStackCount(string.lower(iName))
			if ownedSame >= maxStack then return false end
			if ownedSame > 0 then return true end
		end
		if maxStack == 1 or combined:find("remote", 1, true) then
			for _, t in ipairs(tools) do
				local tLow = string.lower(tostring(t.Name) .. " " .. tostring(t:GetAttribute("DisplayName") or ""))
				if t.Name == inst.Name or t.Name == iName or (combined:find("remote", 1, true) and tLow:find("remote", 1, true)) then
					return false
				end
			end
		end

		if FnLoot.isLightSourceItem(inst, dName) then
			local groundCharge = FnLoot.getChargePercent(inst)
			local hasAnyLight = false
			local lowestOwnedCharge = 101
			for _, t in ipairs(tools) do
				if FnLoot.isLightSourceItem(t, t.Name) then
					hasAnyLight = true
					lowestOwnedCharge = math.min(lowestOwnedCharge, FnLoot.getChargePercent(t))
				end
			end
			if hasAnyLight then
				return Config.smartFlashlightSwap and (groundCharge > lowestOwnedCharge + 1)
			end
			return slotCount < 7
		end

		return slotCount < 7
	end

	return false
end

function FnLoot.interactWithPickupInstant(inst, hrp)
	local now = os.clock()
	local lastP = State.pickupCooldown[inst]
	if lastP and (now - lastP) < 0.25 then return false end
	if Config.muteLootSfx or Config.muteAllNoMonsters then
		State.suppressPickupSfxUntil = now + 0.65
	end
	local triggered = false
	local function tryPrompt(d)
		if d:IsA("ProximityPrompt") and d.Enabled and not State.blockedPrompts[d] then
			if d:GetAttribute("OrigHoldDuration") == nil then
				d:SetAttribute("OrigHoldDuration", d.HoldDuration)
			end
			local prevHold = d.HoldDuration
			d.HoldDuration = 0
			d.RequiresLineOfSight = false
			if d.MaxActivationDistance < 26 then d.MaxActivationDistance = 26 end
			if fireproximityprompt then
				pcall(fireproximityprompt, d)
				triggered = true
			end
			if Config.instantPrompts then
				State.modifiedPrompts[d] = true
			else
				d.HoldDuration = prevHold
			end
		end
	end
	tryPrompt(inst)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			tryPrompt(d)
		elseif d:IsA("ClickDetector") and fireclickdetector then
			pcall(fireclickdetector, d)
			triggered = true
		elseif d:IsA("TouchTransmitter") and firetouchinterest and hrp and d.Parent and d.Parent:IsA("BasePart") then
			pcall(firetouchinterest, hrp, d.Parent, 0)
			pcall(firetouchinterest, hrp, d.Parent, 1)
			triggered = true
		elseif d:IsA("RemoteEvent") and (d.Name == "RemoteEvent" or d.Name == "Pickup" or d.Name == "Collect") then
			pcall(function() d:FireServer() end)
			triggered = true
		end
	end
	if inst:IsA("BasePart") and firetouchinterest and hrp and inst:FindFirstChildOfClass("TouchTransmitter") then
		pcall(firetouchinterest, hrp, inst, 0)
		pcall(firetouchinterest, hrp, inst, 1)
		triggered = true
	end
	if triggered then
		State.pickupCooldown[inst] = now
	end
	return triggered
end

function FnLoot.isWithinLootRadius(rootPos, partPos, r)
	local dx = rootPos.X - partPos.X
	local dz = rootPos.Z - partPos.Z
	local dy = math.abs(rootPos.Y - partPos.Y)
	return (dx * dx + dz * dz) <= (r * r) and dy <= 12
end

function FnLoot.tryCollectNearbyLoot(rootPos, range)
	local mc = resolveMainClient()
	if FnSafe.isEffectivelyDead(mc) then
		return false
	end
	local _, hrp = getRoot()
	if not hrp then return false end
	local r = math.min(range or Config.autoLootRange or 13, 18)
	local picked = false

	for _, inst in ipairs(getInteractList()) do
		if inst:IsDescendantOf(Workspace) then
			local it = inst:GetAttribute("InteractionType")
			if it ~= "DrawerBase" and it ~= "ItemLocker" and it ~= "LockerBase" and it ~= "MonsterLocker" and it ~= "Bed" then
				local part = getInteractPart(inst)
				if part and FnLoot.isWithinLootRadius(rootPos, part.Position, r) then
					if FnLoot.shouldAutoCollectInstance(inst) then
						if FnLoot.interactWithPickupInstant(inst, hrp) then
							picked = true
						end
					end
				end
			end
		end
	end
	return picked
end

-- === INSTANT DOORS, KEYPADS, RED/ORANGE 100+ CODEBREACHER LOCKS & TURRET/VENT SWITCHES ===
local function getRoomAncestor(inst)
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local rooms = gf and gf:FindFirstChild("Rooms")
	if not (inst and rooms) then return nil end
	local cur = inst
	while cur and cur.Parent do
		if cur.Parent == rooms then return cur end
		cur = cur.Parent
	end
	return nil
end

local LOCK_EXACT_NAMES = {
	Lock = true, CodeLock = true, KeycardLock = true, Keypad = true, InnerLock = true,
	CardLock = true, RidgeLock = true, OrangeLock = true, PurpleLock = true,
	KeyLock = true, DoorLock = true, KeycardReader = true, CardReader = true,
}

local function isLockObjName(nm)
	if LOCK_EXACT_NAMES[nm] then return true end
	local low = string.lower(tostring(nm or ""))
	return (low:find("lock", 1, true) ~= nil and not low:find("locker", 1, true))
		or low:find("keypad", 1, true) ~= nil or low:find("keycard", 1, true) ~= nil or low:find("reader", 1, true) ~= nil
end

local function getPromptPartAndPos(pr)
	if not (pr and pr.Parent) then return nil, nil end
	local p = pr.Parent
	if p:IsA("Attachment") then
		local bp = p.Parent
		if bp and bp:IsA("BasePart") then return bp, p.WorldPosition end
	elseif p:IsA("BasePart") then
		return p, p.Position
	elseif p:IsA("Model") then
		local bp = getInteractPart(p)
		if bp then return bp, bp.Position end
	end
	return nil, nil
end

local function isDescendantOfAny(obj, list)
	for _, anc in ipairs(list) do
		if obj == anc or obj:IsDescendantOf(anc) then return true end
	end
	return false
end

function FnLoot.isDoorOpened(inst)
	if not inst then return false end
	local ov = inst:FindFirstChild("OpenValue")
	if ov and ov:IsA("BoolValue") and ov.Value == true then return true end
	if inst:GetAttribute("Opened") == true then return true end
	for _, ch in ipairs(inst:GetChildren()) do
		if ch:IsA("Model") or ch:IsA("Folder") then
			local subOv = ch:FindFirstChild("OpenValue")
			if subOv and subOv:IsA("BoolValue") and subOv.Value == true then return true end
		end
	end
	return false
end

-- Finds ALL locks on a door (supports single doors AND DoubleDoor / DoubleDoorSide with 2 nested locks!)
function FnLoot.getAllDoorLocks(inst)
	local locks = {}
	if not inst then return locks end
	local function addLock(obj)
		if not (obj and obj.Parent) then return end
		if isDescendantOfAny(obj, locks) then return end
		-- Replace any already-added descendant if we found its parent lock model
		for i = #locks, 1, -1 do
			if locks[i]:IsDescendantOf(obj) then table.remove(locks, i) end
		end
		locks[#locks + 1] = obj
	end
	for _, ch in ipairs(inst:GetChildren()) do
		if isLockObjName(ch.Name) then addLock(ch) end
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if (d:IsA("Model") or d:IsA("Folder") or d:IsA("BasePart")) and isLockObjName(d.Name) then
			addLock(d)
		end
	end
	return locks
end

function FnLoot.getDoorLockObject(inst, refPos)
	if not inst then return nil end
	local locks = FnLoot.getAllDoorLocks(inst)
	if #locks == 0 then return nil end
	if #locks == 1 or not refPos then return locks[1] end
	local bestL, bestD = locks[1], math.huge
	for _, lk in ipairs(locks) do
		local lm = lk:FindFirstChild("Main") or getInteractPart(lk)
		if lm then
			local d = (refPos - lm.Position).Magnitude
			if d < bestD then bestD, bestL = d, lk end
		end
	end
	return bestL
end

function FnLoot.isDoorLocked(inst, lockObj)
	if not inst then return false end
	if inst:GetAttribute("Locked") == true then return true end
	local lv = inst:FindFirstChild("Locked")
	if lv and lv:IsA("BoolValue") and lv.Value == true then return true end
	local checkList = lockObj and { lockObj } or FnLoot.getAllDoorLocks(inst)
	for _, lk in ipairs(checkList) do
		if lk then
			if lk:GetAttribute("Locked") == true or lk:GetAttribute("Unlocked") == false then return true end
			local llv = lk:FindFirstChild("Locked")
			if llv and llv:IsA("BoolValue") and llv.Value == true then return true end
			local lpr = lk:FindFirstChildWhichIsA("ProximityPrompt", true)
			if lpr and lpr.Enabled then return true end
		end
	end
	return false
end

-- Resolves ALL real physical doorway points (1 point for normal DoorBase, 2 real Left/Right doorways for DoubleDoor — NEVER the dead center between fans!)
function FnLoot.getDoorPoints(inst)
	local pts = {}
	if not (inst and inst.Parent) then return pts end
	local it = tostring(inst:GetAttribute("InteractionType") or "")
	local lowNm = string.lower(inst.Name .. " " .. it)
	local isMultiHint = (it == "DoubleDoor" or it == "DoubleDoorSide" or lowNm:find("double", 1, true) ~= nil)
	local locks = FnLoot.getAllDoorLocks(inst)
	local topRoot = inst:FindFirstChild("Root")

	local function getSubModel(obj)
		local cur = obj
		while cur and cur.Parent and cur.Parent ~= inst do
			cur = cur.Parent
		end
		if cur and cur.Parent == inst and cur:IsA("Model") and not isLockObjName(cur.Name) and cur.Name ~= "HighLight" and cur.Name ~= "Highlight" then
			return cur
		end
		return nil
	end

	local function addPt(part, pos, model, pr, lockObj)
		if not (part and part:IsA("BasePart") and pos) then return end
		for _, e in ipairs(pts) do
			if (e.pos - pos).Magnitude < 5.5 then
				if not e.prompt and pr then e.prompt = pr end
				if not e.model and model then e.model = model end
				if not e.lockObj and lockObj then e.lockObj = lockObj end
				return
			end
		end
		pts[#pts + 1] = { part = part, pos = pos, model = model, prompt = pr, lockObj = lockObj }
	end

	-- Pass 1: Actual non-lock ProximityPrompts (most exact physical doorway location!)
	local allOpenPrompts = {}
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not isDescendantOfAny(d, locks) then
			allOpenPrompts[#allOpenPrompts + 1] = d
		end
	end
	local addedEnabledPr = false
	for _, pr in ipairs(allOpenPrompts) do
		if pr.Enabled then
			local bp, pos = getPromptPartAndPos(pr)
			if bp and pos then
				addPt(bp, pos, getSubModel(pr), pr, nil)
				addedEnabledPr = true
			end
		end
	end
	if not addedEnabledPr then
		for _, pr in ipairs(allOpenPrompts) do
			local bp, pos = getPromptPartAndPos(pr)
			if bp and pos then addPt(bp, pos, getSubModel(pr), pr, nil) end
		end
	end

	-- Pass 2: TouchTransmitters, Sub-Door Models, Front/Sign frames, and multi-locks (catches touch/remote DoubleDoors!)
	if isMultiHint or #pts == 0 then
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") and not isDescendantOfAny(d, locks) then
				if not (isMultiHint and d.Parent == topRoot) then
					addPt(d.Parent, d.Parent.Position, getSubModel(d.Parent), nil, nil)
				end
			end
		end
		for _, ch in ipairs(inst:GetChildren()) do
			if ch:IsA("Model") and not isLockObjName(ch.Name) and ch.Name ~= "HighLight" and ch.Name ~= "Highlight" then
				local sp = ch:FindFirstChild("Root") or ch:FindFirstChild("ProxyPart") or ch:FindFirstChild("TouchPart") or ch:FindFirstChild("Main") or ch.PrimaryPart or getInteractPart(ch)
				if sp and sp:IsA("BasePart") then
					local subHasDoorHint = (ch:FindFirstChild("Root") ~= nil or ch:FindFirstChild("Front") ~= nil or ch:FindFirstChild("OpenValue") ~= nil
						or ch:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil or ch:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
						or string.lower(ch.Name):find("door", 1, true) ~= nil or string.lower(ch.Name):find("side", 1, true) ~= nil
						or string.lower(ch.Name):find("left", 1, true) ~= nil or string.lower(ch.Name):find("right", 1, true) ~= nil)
					if subHasDoorHint or isMultiHint then
						addPt(sp, sp.Position, ch, ch:FindFirstChildWhichIsA("ProximityPrompt", true), nil)
					end
				end
			end
		end
		if isMultiHint and #pts < 2 then
			for _, d in ipairs(inst:GetDescendants()) do
				if (d.Name == "Front" or d.Name == "Sign") and not isDescendantOfAny(d, locks) then
					local bp = d:IsA("BasePart") and d or getInteractPart(d)
					if bp and bp ~= topRoot then
						addPt(bp, bp.Position, getSubModel(bp), nil, nil)
					end
				end
			end
		end
		if #locks >= 2 and #pts < 2 then
			for _, lk in ipairs(locks) do
				local lm = lk:FindFirstChild("Main") or getInteractPart(lk)
				if lm then addPt(lm, lm.Position, getSubModel(lk), lk:FindFirstChildWhichIsA("ProximityPrompt", true), lk) end
			end
		end
	end

	-- Pass 3: Geometric Left/Right Leaf Fallback for DoubleDoor when sub-parts use custom names
	if isMultiHint and #pts < 2 then
		local cands = {}
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") and d ~= topRoot and d.Size.Magnitude <= 22 and d.Size.Magnitude >= 2.5 then
				local dn = string.lower(d.Name .. " " .. (d.Parent and d.Parent.Name or ""))
				if dn:find("door", 1, true) or dn:find("leaf", 1, true) or dn:find("panel", 1, true)
					or dn:find("frame", 1, true) or dn:find("root", 1, true) or dn:find("touch", 1, true)
					or dn:find("hitbox", 1, true) or dn:find("trigger", 1, true) or dn:find("left", 1, true) or dn:find("right", 1, true) then
					cands[#cands + 1] = d
				end
			end
		end
		local bestA, bestB, bestSep = nil, nil, 8.0
		for i = 1, #cands do
			for j = i + 1, #cands do
				local pA, pB = cands[i].Position, cands[j].Position
				local sep = Vector3.new(pA.X - pB.X, 0, pA.Z - pB.Z).Magnitude
				if sep > bestSep then
					bestSep, bestA, bestB = sep, cands[i], cands[j]
				end
			end
		end
		if bestA and bestB then
			addPt(bestA, bestA.Position, getSubModel(bestA), nil, nil)
			addPt(bestB, bestB.Position, getSubModel(bestB), nil, nil)
		end
	end

	-- Pass 4: Strip the dummy center Root if it sits at the midpoint between 2 real left/right doorways!
	if #pts >= 2 and topRoot and topRoot:IsA("BasePart") then
		for idx = #pts, 1, -1 do
			if pts[idx].part == topRoot then
				local isMid = false
				for i = 1, #pts do
					if i ~= idx then
						for j = i + 1, #pts do
							if j ~= idx then
								local sep = (pts[i].pos - pts[j].pos).Magnitude
								local mid = (pts[i].pos + pts[j].pos) * 0.5
								if sep >= 8.0 and (pts[idx].pos - mid).Magnitude <= 6.5
									and (pts[idx].pos - pts[i].pos).Magnitude >= 5.0
									and (pts[idx].pos - pts[j].pos).Magnitude >= 5.0 then
									isMid = true
									break
								end
							end
						end
					end
					if isMid then break end
				end
				if isMid then table.remove(pts, idx) end
			end
		end
	end

	-- Pass 5: Fallback for standard single door
	if #pts == 0 then
		local p = topRoot or getInteractPart(inst)
		if p and p:IsA("BasePart") then
			pts[1] = { part = p, pos = p.Position, model = nil, prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true), lockObj = locks[1] }
		end
	end

	return pts
end

function FnLoot.getDoorSignText(inst, subModel)
	local function check(holder)
		if not holder then return "" end
		local fr = holder:FindFirstChild("Front")
		local sg = fr and fr:FindFirstChild("Sign") and fr.Sign:FindFirstChild("SurfaceGui")
		local tl = sg and sg:FindFirstChild("TextLabel")
		if tl and tl.Text ~= "" then return " [" .. tl.Text .. "]" end
		local sg2 = holder:FindFirstChild("Sign") and holder.Sign:FindFirstChild("SurfaceGui")
		local tl2 = sg2 and sg2:FindFirstChild("TextLabel")
		if tl2 and tl2.Text ~= "" then return " [" .. tl2.Text .. "]" end
		return ""
	end
	local s = check(subModel)
	if s ~= "" then return s end
	return check(inst)
end

function FnLoot.getDoorSignNumber(inst)
	if not inst then return nil end
	local raw = FnLoot.getDoorSignText(inst)
	local num = tonumber(raw:match("%d+"))
	if num then return num end
	for _, ch in ipairs(inst:GetChildren()) do
		if ch:IsA("Model") then
			local s = FnLoot.getDoorSignText(inst, ch)
			local n2 = tonumber(s:match("%d+"))
			if n2 then return n2 end
		end
	end
	return nil
end

function FnLoot.fireDoorOpenActionsAt(inst, rootPos, hrp, subModel)
	local now = os.clock()
	local fired = false
	local locks = FnLoot.getAllDoorLocks(inst)
	-- 1. Fire non-lock RemoteEvents inside door (top-level Root.RemoteEvent + sub-door RemoteEvents)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("RemoteEvent") and not isDescendantOfAny(d, locks) then
			local lastR = State.lockCooldown[d]
			if not lastR or (now - lastR) >= 0.2 then
				State.lockCooldown[d] = now
				pcall(function() d:FireServer(true) end)
				fired = true
			end
		end
	end
	-- 2. Fire non-lock ProximityPrompts near rootPos (or in subModel)
	if fireproximityprompt then
		local scope = subModel or inst
		local firedLocal = false
		for _, d in ipairs(scope:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled and not State.blockedPrompts[d] and not isDescendantOfAny(d, locks) then
				local _, pPos = getPromptPartAndPos(d)
				if not (rootPos and pPos) or (rootPos - pPos).Magnitude <= 16 then
					if d:GetAttribute("OrigHoldDuration") == nil then d:SetAttribute("OrigHoldDuration", d.HoldDuration) end
					local prevHold = d.HoldDuration
					d.HoldDuration = 0
					d.RequiresLineOfSight = false
					if d.MaxActivationDistance < 24 then d.MaxActivationDistance = 24 end
					pcall(fireproximityprompt, d)
					fired = true
					firedLocal = true
					if Config.instantPrompts then State.modifiedPrompts[d] = true else d.HoldDuration = prevHold end
				end
			end
		end
		if not firedLocal and scope ~= inst then
			if FnLoot.fireAllPromptsIn(inst, inst, 0.2, true) then fired = true end
		end
	end
	-- 3. Trigger TouchTransmitters at this doorway (for touch-activated DoubleDoors!)
	if firetouchinterest and hrp then
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") and not isDescendantOfAny(d, locks) then
				if not rootPos or (rootPos - d.Parent.Position).Magnitude <= 15 then
					pcall(firetouchinterest, hrp, d.Parent, 0)
					pcall(firetouchinterest, hrp, d.Parent, 1)
					fired = true
				end
			end
		end
	end
	return fired
end

function FnLoot.isProgressionDoor(inst)
	if not inst then return false end
	local it = inst:GetAttribute("InteractionType")
	local pName = inst.Parent and inst.Parent.Name or ""
	return (inst:GetAttribute("ProgressDoor") == true)
		or (pName == "Entrances")
		or (inst:FindFirstChild("Enter") ~= nil and inst:FindFirstChild("Exit") ~= nil)
		or ((it == "BigDoor" or it == "LargeRoundDoor") and pName ~= "Prefabs")
end

local function isPurpleColor3(c)
	return typeof(c) == "Color3" and c.B > 0.50 and c.R > 0.22 and c.G < 0.38
end

function FnLoot.isPurpleInnerDoor(inst, lockOverride)
	if not inst then return false end
	local it = inst:GetAttribute("InteractionType")
	if it == "InnerLock" or inst:GetAttribute("InnerDoor") == true then return true end
	local lowName = string.lower(inst.Name)
	if lowName:find("inner", 1, true) or lowName:find("purple", 1, true) then return true end
	if isPurpleColor3(inst:GetAttribute("NumberColor")) or isPurpleColor3(inst:GetAttribute("LockColor")) then return true end
	local lock = lockOverride or FnLoot.getDoorLockObject(inst)
	if lock then
		local lLow = string.lower(lock.Name)
		if lLow:find("inner", 1, true) or lLow:find("purple", 1, true) then return true end
		if isPurpleColor3(lock:GetAttribute("NumberColor")) or isPurpleColor3(lock:GetAttribute("LockColor")) then return true end
		for _, attrNm in ipairs({ "KeycardType", "LockType", "CardType", "Color" }) do
			local av = lock:GetAttribute(attrNm)
			if type(av) == "string" then
				local al = string.lower(av)
				if al:find("inner", 1, true) or al:find("purple", 1, true) then return true end
			elseif isPurpleColor3(av) then
				return true
			end
		end
	end
	return false
end

-- STRICT CodeBreacher-only check: NEVER false-triggers on normal/orange/purple Keycard locks showing "DENIED"/"ERROR"/red LED!
function FnLoot.isRedCodeBreacherDoor(inst, lockOverride)
	if not inst then return false end
	local lowName = string.lower(inst.Name)
	if lowName:find("gatedoff", 1, true) or lowName:find("codebreacher", 1, true) or lowName:find("breacheronly", 1, true) then
		return true
	end
	if inst:GetAttribute("CodeBreacherOnly") == true or inst:GetAttribute("BreacherOnly") == true then
		return true
	end
	local lock = lockOverride or FnLoot.getDoorLockObject(inst) or (inst:GetAttribute("InteractionType") == "InnerLock" and inst or nil)
	if lock then
		local lLow = string.lower(lock.Name)
		if lLow:find("gatedoff", 1, true) or lLow:find("codebreacher", 1, true) or lLow:find("breacheronly", 1, true) then
			return true
		end
		if lock:GetAttribute("CodeBreacherOnly") == true or lock:GetAttribute("BreacherOnly") == true then
			return true
		end
		for _, attrNm in ipairs({ "KeycardType", "LockType", "CardType" }) do
			local av = lock:GetAttribute(attrNm)
			if type(av) == "string" and string.lower(av):find("breacher", 1, true) then
				return true
			end
		end
		for _, d in ipairs(lock:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				local pt = string.lower(tostring(d.ActionText) .. " " .. tostring(d.ObjectText))
				if pt:find("breacher", 1, true) or pt:find("hack", 1, true) or pt:find("bypass", 1, true) then
					return true
				end
			end
		end
	end
	return false
end

function FnLoot.isPromptOnCodeBreacherLock(pr)
	if not (pr and pr.Parent) then return false end
	local cur = pr.Parent
	for _ = 1, 6 do
		if not cur or cur == Workspace then break end
		local it = cur:GetAttribute("InteractionType")
		if it == "DoorBase" or it == "DoubleDoor" or it == "DoubleDoorSide" or it == "BigDoor" or it == "InnerLock" then
			return FnLoot.isRedCodeBreacherDoor(cur)
		end
		if cur.Name == "Lock" or cur.Name == "CodeLock" or cur.Name == "KeycardLock" or cur.Name == "Keypad" then
			if cur.Parent and FnLoot.isRedCodeBreacherDoor(cur.Parent, cur) then return true end
		end
		cur = cur.Parent
	end
	return false
end

function FnLoot.isHoldingCodeBreacher()
	local char = localPlayer and localPlayer.Character
	if char then
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Model") or ch:IsA("Tool") then
				if string.lower(ch.Name):find("breacher", 1, true) then
					return true
				end
			end
		end
	end
	local eqAttr = localPlayer and (localPlayer:GetAttribute("Equipped") or localPlayer:GetAttribute("EquippedItem") or localPlayer:GetAttribute("CurrentItem"))
	if type(eqAttr) == "string" and string.lower(eqAttr):find("breacher", 1, true) then
		return true
	end
	return false
end

function FnLoot.equipCodeBreacher()
	if FnLoot.isHoldingCodeBreacher() then return true end
	if FnLoot.getOwnedStackCount("breacher") <= 0 then return false end
	local now = os.clock()
	if (now - State.lastCbEquipAt) < 1.2 then return false end
	State.lastCbEquipAt = now

	local char, _, hum = getRoot()
	local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
	if bp and hum then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and string.lower(t.Name):find("breacher", 1, true) then
				pcall(function() hum:EquipTool(t) end)
				return true
			end
		end
	end
	-- Pressure custom inventory equip (PlayerFolder.Inventory.CodeBreacher + Events.Equip)
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	local inv = pf and pf:FindFirstChild("Inventory")
	local cbItem = inv and inv:FindFirstChild("CodeBreacher")
	if Events and Events:FindFirstChild("Equip") then
		pcall(function() Events.Equip:FireServer(cbItem and cbItem.Name or "CodeBreacher") end)
		return true
	end
	return false
end

function FnLoot.resolveDoorKeypadCode(inst, rf)
	local failed = rf and State.failedKeypadCodes[rf]
	local function clean(c, checkBlacklist)
		if c == nil then return nil end
		local s = tostring(c):gsub("^%s+", ""):gsub("%s+$", "")
		if s == "" then return nil end
		if checkBlacklist and failed and failed[s] then return nil end
		return s
	end

	-- 1. Door / Lock's own attributes or Value children (ALWAYS exact — NEVER blacklisted!)
	local own = clean(inst:GetAttribute("Code") or inst:GetAttribute("Password"), false)
	if own then return own, true end

	local lock = FnLoot.getDoorLockObject(inst)
	if lock then
		local lc = clean(lock:GetAttribute("Code") or lock:GetAttribute("Password"), false)
		if lc then return lc, true end
		for _, v in ipairs(lock:GetDescendants()) do
			if (v:IsA("StringValue") or v:IsA("IntValue")) and string.lower(v.Name):find("code") then
				local vc = clean(v.Value, false)
				if vc then return vc, true end
			end
		end
	end

	-- 2. PasswordPaper from the SAME room (or within 120 studs — ALWAYS exact, NEVER blacklisted!)
	local doorRoom = getRoomAncestor(inst)
	local doorPos = getEntityPos(inst)
	for _, pp in ipairs(getInteractList()) do
		if pp:GetAttribute("InteractionType") == "PasswordPaper" and pp:IsDescendantOf(Workspace) then
			local sameRoom = (doorRoom ~= nil and getRoomAncestor(pp) == doorRoom)
			if not sameRoom and doorPos then
				local ppPos = getEntityPos(pp)
				if ppPos and (doorPos - ppPos).Magnitude <= 120 then sameRoom = true end
			end
			if sameRoom then
				local cg = pp:FindFirstChild("Code") and pp.Code:FindFirstChild("SurfaceGui")
				local tl = cg and cg:FindFirstChild("TextLabel")
				local pc = clean(tl and tl.Text, false)
				if pc then return pc, true end
			end
		end
	end

	-- 3. Player's picked-up Code attribute (fallback — blacklisted only after 2 close-range failures!)
	local attrCode = clean(localPlayer and localPlayer:GetAttribute("Code"), true)
	if attrCode then return attrCode, false end
	return nil, false
end

-- FULL card scanner: catches ALL keycards (Normal/Blue, Ridge/Orange, Inner/Purple, Red, Staff, Admin, Vault, PassCard — NEVER counts CodeBreacher/PasswordPaper!)
function FnLoot.getOwnedCardKinds()
	local res = { normal = false, orange = false, inner = false, other = false, any = false }
	local tools = FnLoot.getInventoryToolsAndCount()
	for _, t in ipairs(tools) do
		local low = string.lower(tostring(t.Name) .. " " .. tostring(t:GetAttribute("DisplayName") or "") .. " " .. tostring(t:GetAttribute("Icon") or ""))
		if not low:find("breacher", 1, true) and not low:find("password", 1, true) and not low:find("document", 1, true) then
			local isCard = low:find("keycard", 1, true) or low:find("key card", 1, true) or low:find("key_card", 1, true)
				or low:find("ridgekey", 1, true) or low:find("passcard", 1, true) or low:find("accesscard", 1, true)
				or low:find("card", 1, true)
			if isCard then
				res.any = true
				if low:find("inner", 1, true) or low:find("purple", 1, true) then
					res.inner = true
				elseif low:find("ridge", 1, true) or low:find("orange", 1, true) then
					res.orange = true
				elseif low:find("normal", 1, true) or low:find("blue", 1, true) or low:find("shop", 1, true) or low == "keycard" then
					res.normal = true
				else
					res.other = true
				end
			end
		end
	end
	if localPlayer then
		if localPlayer:GetAttribute("InnerKeyCard") == true or localPlayer:GetAttribute("PurpleKeyCard") == true then
			res.inner = true res.any = true
		end
		if localPlayer:GetAttribute("RidgeKeyCard") == true or localPlayer:GetAttribute("OrangeKeyCard") == true then
			res.orange = true res.any = true
		end
		if localPlayer:GetAttribute("KeyCard") == true or localPlayer:GetAttribute("NormalKeyCard") == true or localPlayer:GetAttribute("HasKeyCard") == true then
			res.normal = true res.any = true
		end
	end
	return res
end

function FnLoot.hasUnlockCardFor(needInner)
	local c = FnLoot.getOwnedCardKinds()
	if needInner then
		return c.inner or c.other
	end
	return c.normal or c.orange or c.other
end

function FnLoot.fireAllPromptsIn(container, cooldownKey, cdSec, skipLockChildren, preserveHold)
	if not (container and fireproximityprompt) then return false end
	local now = os.clock()
	if cooldownKey then
		local last = State.lockCooldown[cooldownKey]
		if last and (now - last) < (cdSec or 0.65) then return false end
	end
	local fired = false
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled and not State.blockedPrompts[d] then
			local inLock = skipLockChildren and (d:FindFirstAncestor("Lock") ~= nil or d:FindFirstAncestor("CodeLock") ~= nil or d:FindFirstAncestor("Keypad") ~= nil)
			if not inLock then
				if preserveHold then
					-- Preserve native HoldDuration on CodeBreacher locks so server validation & animation never break
					pcall(fireproximityprompt, d)
					fired = true
				else
					if d:GetAttribute("OrigHoldDuration") == nil then
						d:SetAttribute("OrigHoldDuration", d.HoldDuration)
					end
					if d:GetAttribute("OrigMaxDist") == nil then
						d:SetAttribute("OrigMaxDist", d.MaxActivationDistance)
					end
					local prevHold = d.HoldDuration
					d.HoldDuration = 0
					d.RequiresLineOfSight = false
					if d.MaxActivationDistance < 24 then d.MaxActivationDistance = 24 end
					pcall(fireproximityprompt, d)
					fired = true
					if Config.instantPrompts then
						State.modifiedPrompts[d] = true
					else
						d.HoldDuration = prevHold
					end
				end
			end
		end
	end
	if fired and cooldownKey then
		State.lockCooldown[cooldownKey] = now
	end
	return fired
end

function FnLoot.tryOpenDoorInstance(inst, rootPos, maxDist)
	if not (inst and inst:IsDescendantOf(Workspace)) then return false end
	if inst:FindFirstAncestor("TricksterRoom") then return false end
	local it = inst:GetAttribute("InteractionType")
	local itLow = string.lower(tostring(it or ""))
	if it == "Trickster" or it == "ChaseDoor" or it == "ChaseEmptyDoor" then return false end

	local isStandardDoor = (it == "DoorBase" or it == "DoubleDoor" or it == "DoubleDoorSide" or it == "BigDoor")
		or (it ~= "LargeRoundDoor" and it ~= "InnerLock" and itLow:find("door", 1, true) ~= nil)

	if isStandardDoor then
		if FnLoot.isDoorOpened(inst) then return false end
		local lockObj = FnLoot.getDoorLockObject(inst, rootPos)
		local locked = FnLoot.isDoorLocked(inst)
		if locked then
			if not lockObj then return false end
			local lockMain = lockObj:FindFirstChild("Main") or getInteractPart(lockObj)
			if not lockMain then return false end
			local lockDist = (rootPos - lockMain.Position).Magnitude
			local lockPrompt = lockObj:FindFirstChildWhichIsA("ProximityPrompt", true)
			local origPrDist = lockPrompt and lockPrompt:GetAttribute("OrigMaxDist")
			if lockPrompt and origPrDist == nil then
				origPrDist = lockPrompt.MaxActivationDistance
				lockPrompt:SetAttribute("OrigMaxDist", origPrDist)
			end
			local effectiveRange = (type(origPrDist) == "number" and origPrDist >= 4 and origPrDist <= 14)
				and math.clamp(origPrDist + 1.5, 9.5, 11.5)
				or math.max(maxDist or 10.5, 10.5)
			if lockDist > effectiveRange then
				return false
			end

			local holdingCB = FnLoot.isHoldingCodeBreacher()
			local isRedCB = FnLoot.isRedCodeBreacherDoor(inst, lockObj)

			-- RED / CODEBREACHER-ONLY LOCK:
			if isRedCB then
				if holdingCB then
					return FnLoot.fireAllPromptsIn(lockObj, lockObj, 2.2, false, true)
				elseif FnLoot.isProgressionDoor(inst) and FnLoot.getOwnedStackCount("breacher") > 0 then
					FnLoot.equipCodeBreacher()
					return false
				end
				return false
			end

			local rf = lockMain:FindFirstChild("RemoteFunction") or lockObj:FindFirstChildWhichIsA("RemoteFunction", true)
			local code, isExactRoomCode = nil, false
			if rf then
				code, isExactRoomCode = FnLoot.resolveDoorKeypadCode(inst, rf)
			end
			local cards = FnLoot.getOwnedCardKinds()
			local isPurpleDoor = FnLoot.isPurpleInnerDoor(inst, lockObj)
			local canSwipeCard = isPurpleDoor and (cards.inner or cards.other) or (cards.normal or cards.orange or cards.other)

			local function submitKeypadCode()
				if not (rf and code) then return false end
				local now = os.clock()
				local last = State.lockCooldown[rf]
				if last and (now - last) < 0.20 then return false end
				State.lockCooldown[rf] = now
				local codeStr = tostring(code)
				local distAtInvoke = lockDist
				task.spawn(function()
					local ok, res = pcall(function() return rf:InvokeServer(codeStr) end)
					-- If stale player-attr code fails (false OR still locked after 0.55s), blacklist after 2 close attempts so it never loops forever!
					if not isExactRoomCode and distAtInvoke <= 8.0 then
						local failedNow = (not ok or res == false)
						if not failedNow then
							task.wait(0.55)
							if inst and inst.Parent and FnLoot.isDoorLocked(inst, lockObj) then
								failedNow = true
							end
						end
						if failedNow then
							if not State.failedKeypadCounts[rf] then State.failedKeypadCounts[rf] = {} end
							local cnt = (State.failedKeypadCounts[rf][codeStr] or 0) + 1
							State.failedKeypadCounts[rf][codeStr] = cnt
							if cnt >= 2 then
								if not State.failedKeypadCodes[rf] then State.failedKeypadCodes[rf] = {} end
								State.failedKeypadCodes[rf][codeStr] = true
							end
						end
					end
				end)
				return true
			end

			-- PRIORITY 1: Exact code from THIS door / THIS room's PasswordPaper -> submit keypad code immediately!
			if rf and code and isExactRoomCode then
				return submitKeypadCode()
			end

			-- PRIORITY 2: Player holds a matching KeyCard (Normal/Blue, Ridge/Orange, Inner/Purple, Special) -> swipe IMMEDIATELY!
			-- CRITICAL FIX: NEVER let a stale localPlayer:GetAttribute("Code") from 20 rooms ago hijack a Keycard door that also has a RemoteFunction!
			if canSwipeCard then
				return FnLoot.fireAllPromptsIn(lockObj, inst, 0.14)
			end

			-- PRIORITY 3: Fallback picked-up Code attribute (when player holds NO keycard)
			if rf and code then
				return submitKeypadCode()
			end

			-- PRIORITY 4: Player manually holding CodeBreacher next to a locked door
			if holdingCB then
				return FnLoot.fireAllPromptsIn(lockObj, lockObj, 2.2, false, true)
			end
			return false
		else
			local dPts = FnLoot.getDoorPoints(inst)
			local nearPt, nearDist = nil, math.huge
			for _, pt in ipairs(dPts) do
				local d = (rootPos - pt.pos).Magnitude
				if d < nearDist then nearDist, nearPt = d, pt end
			end
			local doorRoot = inst:FindFirstChild("Root") or getInteractPart(inst)
			if doorRoot and (rootPos - doorRoot.Position).Magnitude < nearDist then
				nearDist = (rootPos - doorRoot.Position).Magnitude
			end
			local openLim = math.min(maxDist or 11.5, 11.5)
			if nearDist <= openLim then
				local _, hrpDoor = getRoot()
				return FnLoot.fireDoorOpenActionsAt(inst, rootPos, hrpDoor, nearPt and nearPt.model)
			end
		end
	elseif it == "LargeRoundDoor" then
		local ov = inst:FindFirstChild("OpenValue")
		local rem = inst:FindFirstChild("RemoteEvent")
		local tp = getInteractPart(inst)
		if rem and tp and not (ov and ov.Value) and (rootPos - tp.Position).Magnitude <= math.min(maxDist or 14, 15) then
			pcall(function() rem:FireServer() end)
			return true
		end
	elseif it == "InnerLock" or (itLow:find("lock", 1, true) ~= nil and not itLow:find("locker", 1, true)) then
		-- Skip if already unlocked
		local ov = inst:FindFirstChild("OpenValue", true)
		if (ov and ov.Value) or inst:GetAttribute("Opened") == true or inst:GetAttribute("Unlocked") == true then return false end
		local lm = getInteractPart(inst)
		if not lm then return false end
		local inPr = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
		local origInDist = inPr and inPr:GetAttribute("OrigMaxDist")
		if inPr and origInDist == nil then
			origInDist = inPr.MaxActivationDistance
			inPr:SetAttribute("OrigMaxDist", origInDist)
		end
		local effInRange = (type(origInDist) == "number" and origInDist >= 4 and origInDist <= 14)
			and math.clamp(origInDist + 1.5, 9.5, 11.5)
			or math.max(maxDist or 10.5, 10.5)
		if (rootPos - lm.Position).Magnitude > effInRange then return false end
		local holdingCB = FnLoot.isHoldingCodeBreacher()
		if FnLoot.isRedCodeBreacherDoor(inst, inst) then
			if holdingCB then
				return FnLoot.fireAllPromptsIn(inst, inst, 2.2, false, true)
			elseif FnLoot.isProgressionDoor(inst) and FnLoot.getOwnedStackCount("breacher") > 0 then
				FnLoot.equipCodeBreacher()
			end
			return false
		end
		-- Open Purple InnerLock with InnerKeyCard, AND open Orange/Ridge/Other special locks with matching cards (fast 0.14s!)
		local cards = FnLoot.getOwnedCardKinds()
		local isStrictInner = (it == "InnerLock") or FnLoot.isPurpleInnerDoor(inst, inst)
		if (isStrictInner and (cards.inner or cards.other)) or (not isStrictInner and cards.any) then
			return FnLoot.fireAllPromptsIn(inst, inst, 0.14)
		elseif holdingCB then
			return FnLoot.fireAllPromptsIn(inst, inst, 2.2, false, true)
		end
	end
	return false
end

function FnLoot.tryActivateSwitchesAndValves(rootPos, maxDist)
	if not fireproximityprompt then return end
	local now = os.clock()
	for _, inst in ipairs(getInteractList()) do
		if inst:IsDescendantOf(Workspace) and not FnLoot.isShopItem(inst) then
			local lastT = State.switchCooldown[inst]
			if not lastT or (now - lastT) >= 0.18 then
				local it = tostring(inst:GetAttribute("InteractionType") or "")
				if it ~= "Turret" and it ~= "CustomTurret" and it ~= "DoorBase" and it ~= "DoubleDoor" and it ~= "DoubleDoorSide" and it ~= "BigDoor" and it ~= "LargeRoundDoor" and it ~= "InnerLock"
					and it ~= "LockerBase" and it ~= "MonsterLocker" and it ~= "DrawerBase" and it ~= "ItemLocker"
					and it ~= "Bed" and it ~= "CurrencyBase" and it ~= "ItemBase" and it ~= "SeaBunny"
					and it ~= "ChaseFan" and it ~= "ChaseSteam" and it ~= "RepairSystem" and it ~= "Generator" then
					local low = string.lower(it .. " " .. inst.Name)
					-- NEVER let autoSwitches touch door locks, keypads, or CodeBreacher readers!
					if not low:find("lock", 1, true) and not low:find("keypad", 1, true) and not low:find("keycard", 1, true) and not low:find("breacher", 1, true) and not low:find("door", 1, true) and not low:find("glider", 1, true) and not low:find("abom", 1, true) then
						if it == "TurretControls" or it == "Vent" or it == "Lever" or it == "Valve"
							or low:find("turret") or low:find("valve") or low:find("vent") or low:find("grate")
							or low:find("hatch") or low:find("gas") or low:find("breaker") or low:find("lever")
							or low:find("switch") or low:find("panel") then
							local part = getInteractPart(inst)
							if part and (rootPos - part.Position).Magnitude <= math.min(maxDist or 9.5, 9.5) then
								if FnLoot.fireAllPromptsIn(inst, nil, 0) then
									State.switchCooldown[inst] = now
								end
							end
						end
					end
				end
			end
		end
	end
end


-- === AUTO PIPE PUZZLE SOLVER (SUPPORTS 1-TO-1 AND 1-TO-4 MULTI-EXIT BOARDS IN <1ms!) ===
local PIPE_DIRS = {
	{ b = 1, dr = -1, dc = 0, opp = 4 }, -- Up
	{ b = 2, dr = 0,  dc = 1, opp = 8 }, -- Right
	{ b = 4, dr = 1,  dc = 0, opp = 1 }, -- Down
	{ b = 8, dr = 0,  dc = -1, opp = 2 }, -- Left
}
local PIPE_SHAPES = {
	Straight = { 1 + 4, 2 + 8 },
	Corner   = { 1 + 2, 2 + 4, 4 + 8, 8 + 1 },
	["3Way"] = { 1 + 2 + 4, 2 + 4 + 8, 4 + 8 + 1, 8 + 1 + 2 },
	["4Way"] = { 1 + 2 + 4 + 8 },
}

local function detectPipeShape(tile)
	for _, ch in ipairs(tile:GetChildren()) do
		if ch:IsA("MeshPart") and ch.Name ~= "Highlight" and ch.Name ~= "LightPart" then
			local nl = string.lower(ch.Name)
			if nl:find("3064", 1, true) then return "Straight"
			elseif nl:find("718", 1, true) then return "Corner"
			elseif nl:find("3058", 1, true) then return "3Way"
			elseif nl:find("4way", 1, true) or nl:find("cross", 1, true) then return "4Way" end
		end
	end
	local nm = tile.Name
	if nm == "Straight" or nm == "First" then return "Straight"
	elseif nm == "Corner" or nm == "End" then return "Corner"
	elseif nm == "3Way" then return "3Way"
	elseif nm == "4Way" or nm == "Cross" then return "4Way" end
	return "Corner"
end

local function isPipeLightLit(tile)
	local lp = tile and tile:FindFirstChild("LightPart")
	if not (lp and lp:IsA("BasePart")) then return false end
	local c = lp.Color
	return (lp.Material == Enum.Material.Neon) and (c.R + c.G + c.B) > 0.65
end

local function getPipeTileMask(tile, shape, boardRight, boardUp)
	local pt = getInteractPart(tile)
	local cf = pt and pt.CFrame or (tile:IsA("Model") and tile:GetPivot())
	if not cf then return 0 end
	local rv = cf.RightVector
	local uv = cf.UpVector
	local function vecToBit(v)
		local dr = v:Dot(boardRight)
		local du = v:Dot(boardUp)
		if math.abs(dr) >= math.abs(du) then
			return dr > 0 and 2 or 8
		else
			return du > 0 and 1 or 4
		end
	end
	if shape == "Straight" then
		return bit32.bor(vecToBit(rv), vecToBit(-rv))
	elseif shape == "Corner" then
		return bit32.bor(vecToBit(-rv), vecToBit(uv))
	elseif shape == "3Way" then
		return bit32.bor(vecToBit(rv), vecToBit(-rv), vecToBit(uv))
	else
		return 15
	end
end

local function computePipeSolution(grid, firstKey, endKeys, forcedFirstExt)
	local function canFit(k, reqBits)
		local list = PIPE_SHAPES[grid[k].shape] or PIPE_SHAPES.Corner
		for _, m in ipairs(list) do
			if bit32.band(m, reqBits) == reqBits then return m end
		end
		return nil
	end
	local req = {}
	for k in pairs(grid) do req[k] = 0 end

	local function keyOf(r, c) return r .. "," .. c end
	local fNode = grid[firstKey]
	local firstExtList = {}
	if forcedFirstExt then
		firstExtList = { forcedFirstExt }
	else
		for _, d in ipairs(PIPE_DIRS) do
			if not grid[keyOf(fNode.r + d.dr, fNode.c + d.dc)] then
				firstExtList[#firstExtList + 1] = d.b
			end
		end
		-- Prefer Left (8) or Right (2) wall entry first
		table.sort(firstExtList, function(a, b)
			local pa = (a == 8) and 1 or ((a == 2) and 2 or 3)
			local pb = (b == 8) and 1 or ((b == 2) and 2 or 3)
			return pa < pb
		end)
	end

	local steps = 0
	local MAX_STEPS = 7500

	local function solveEnds(idx, treeSet)
		if idx > #endKeys then
			local sol = {}
			for k, rb in pairs(req) do
				if rb > 0 then
					local m = canFit(k, rb)
					if not m then return nil end
					sol[k] = m
				end
			end
			return sol
		end
		local tKey = endKeys[idx]
		if treeSet[tKey] then
			return solveEnds(idx + 1, treeSet)
		end

		local function dfsConnect(curKey, inBit, pathSet)
			steps = steps + 1
			if steps > MAX_STEPS then return nil end
			if steps % 1500 == 0 then task.wait() end
			if treeSet[curKey] then
				local oldRb = req[curKey]
				local newRb = bit32.bor(oldRb, inBit)
				if canFit(curKey, newRb) then
					req[curKey] = newRb
					local nextTree = {}
					for tk in pairs(treeSet) do nextTree[tk] = true end
					for pk in pairs(pathSet) do nextTree[pk] = true end
					local res = solveEnds(idx + 1, nextTree)
					if res then return res end
					req[curKey] = oldRb
				end
				return nil
			end

			local cur = grid[curKey]
			local cands = {}
			for _, d in ipairs(PIPE_DIRS) do
				if d.b ~= inBit then
					local nk = keyOf(cur.r + d.dr, cur.c + d.dc)
					local nxt = grid[nk]
					if nxt and not pathSet[nk] then
						local curNeed = bit32.bor(req[curKey], inBit, d.b)
						if canFit(curKey, curNeed) and canFit(nk, bit32.bor(req[nk], d.opp)) then
							local bestD = 999
							for tk in pairs(treeSet) do
								local tn = grid[tk]
								local md = math.abs(nxt.r - tn.r) + math.abs(nxt.c - tn.c)
								if md < bestD then bestD = md end
							end
							cands[#cands + 1] = { dist = bestD, b = d.b, opp = d.opp, nk = nk }
						end
					end
				end
			end
			table.sort(cands, function(a, b) return a.dist < b.dist end)
			for _, cd in ipairs(cands) do
				local oldC = req[curKey]
				req[curKey] = bit32.bor(oldC, inBit, cd.b)
				pathSet[curKey] = true
				local res = dfsConnect(cd.nk, cd.opp, pathSet)
				if res then return res end
				pathSet[curKey] = nil
				req[curKey] = oldC
			end
			return nil
		end

		local tNode = grid[tKey]
		local extList = {}
		for _, d in ipairs(PIPE_DIRS) do
			if not grid[keyOf(tNode.r + d.dr, tNode.c + d.dc)] then
				extList[#extList + 1] = d.b
			end
		end
		table.sort(extList, function(a, b)
			local pa = (a == 2) and 1 or ((a == 8) and 2 or 3)
			local pb = (b == 2) and 1 or ((b == 8) and 2 or 3)
			return pa < pb
		end)
		extList[#extList + 1] = 0 -- allow pass-through to another adjacent End

		for _, extB in ipairs(extList) do
			local oldT = req[tKey]
			if canFit(tKey, bit32.bor(oldT, extB)) then
				for _, d in ipairs(PIPE_DIRS) do
					if d.b ~= extB then
						local nk = keyOf(tNode.r + d.dr, tNode.c + d.dc)
						if grid[nk] then
							local tNeed = bit32.bor(oldT, extB, d.b)
							if canFit(tKey, tNeed) and canFit(nk, bit32.bor(req[nk], d.opp)) then
								req[tKey] = tNeed
								local res = dfsConnect(nk, d.opp, { [tKey] = true })
								if res then return res end
							end
						end
					end
				end
				req[tKey] = oldT
			end
		end
		return nil
	end

	for _, budget in ipairs({ 7500, 28000 }) do
		MAX_STEPS = budget
		for _, fExt in ipairs(firstExtList) do
			steps = 0
			for k in pairs(req) do req[k] = 0 end
			req[firstKey] = fExt
			local sol = solveEnds(1, { [firstKey] = true })
			if sol then return sol, fExt end
		end
	end
	return nil, nil
end

function FnLoot.solvePipeBoard(puzzleFolder, showToast)
	if State.solvingPipeBoard or not (puzzleFolder and puzzleFolder.Parent) then return false end
	if not fireproximityprompt then return false end
	State.solvingPipeBoard = true
	local ok, solved = pcall(function()
		local rawTiles = {}
		for _, ch in ipairs(puzzleFolder:GetChildren()) do
			if ch:GetAttribute("InteractionType") == "BoardPuzzle" then
				local pt = getInteractPart(ch)
				local cf = pt and pt.CFrame or (ch:IsA("Model") and ch:GetPivot())
				if cf then
					rawTiles[#rawTiles + 1] = { inst = ch, pos = cf.Position, cf = cf, shape = detectPipeShape(ch) }
				end
			end
		end
		if #rawTiles < 3 then return false end

		-- Build board plane axes (boardNormal = LookVector, boardUp = World +Y, boardRight = boardUp x boardNormal)
		local nVec = rawTiles[1].cf.LookVector
		local bUp = Vector3.new(0, 1, 0)
		local bRight = bUp:Cross(nVec)
		if bRight.Magnitude < 0.1 then
			bUp = rawTiles[1].cf.UpVector
			bRight = bUp:Cross(nVec)
		end
		bRight = bRight.Unit
		bUp = nVec:Cross(bRight).Unit
		if bUp.Y < 0 then bUp = -bUp bRight = -bRight end

		-- Project tile positions onto board (u = right, v = up) with spacing ~1.5 studs
		local origin = rawTiles[1].pos
		local us, vs = {}, {}
		for _, t in ipairs(rawTiles) do
			local d = t.pos - origin
			t.u = d:Dot(bRight)
			t.v = d:Dot(bUp)
			us[#us + 1] = t.u
			vs[#vs + 1] = t.v
		end
		local minU, maxV = math.huge, -math.huge
		for _, u in ipairs(us) do if u < minU then minU = u end end
		for _, v in ipairs(vs) do if v > maxV then maxV = v end end

		-- Auto-detect exact grid spacing (default 1.5 studs)
		local spacing = 1.5
		local minDelta = math.huge
		for i = 1, #rawTiles do
			for j = i + 1, #rawTiles do
				local dist = (rawTiles[i].pos - rawTiles[j].pos).Magnitude
				if dist > 0.5 and dist < minDelta then minDelta = dist end
			end
		end
		if minDelta < 4.0 and minDelta > 0.5 then spacing = minDelta end

		local grid = {}
		local firstKey, endKeys = nil, {}
		for _, t in ipairs(rawTiles) do
			local c = math.floor((t.u - minU) / spacing + 0.5)
			local r = math.floor((maxV - t.v) / spacing + 0.5)
			local k = r .. "," .. c
			t.r, t.c = r, c
			grid[k] = t
			if t.inst.Name == "First" then
				firstKey = k
			elseif t.inst.Name == "End" then
				endKeys[#endKeys + 1] = k
			end
		end
		table.sort(endKeys)

		-- Helper: true ONLY when server disables all tile ProximityPrompts (NEVER false-positives on glowing End!)
		local function isBoardSolvedNow()
			if not (puzzleFolder and puzzleFolder.Parent) then return true end
			for _, t in ipairs(rawTiles) do
				local pr = t.inst and t.inst.Parent and t.inst:FindFirstChildWhichIsA("ProximityPrompt", true)
				if pr and pr.Enabled then return false end
			end
			return true
		end

		local function waitForBoardSolved(maxWait)
			local t0 = os.clock()
			while (os.clock() - t0) < (maxWait or 0.55) do
				if isBoardSolvedNow() then return true end
				task.wait(0.05)
			end
			return isBoardSolvedNow()
		end

		-- === STAGE 2: LIVE NEON-WAVEFRONT SOLVER (HANDLES 3D U-BENDS, S-BENDS, CROSSOVERS & NON-GRID BOARDS!) ===
		local function solveByLiveNeonWavefront()
			local rootM = (puzzleFolder.Parent and puzzleFolder.Parent ~= Workspace) and puzzleFolder.Parent or puzzleFolder
			local lightParts = {}
			for _, d in ipairs(rootM:GetDescendants()) do
				if d:IsA("BasePart") then
					local nl = string.lower(d.Name)
					if d.Material == Enum.Material.Neon or nl:find("light", 1, true) or nl:find("neon", 1, true) or nl:find("strip", 1, true) or nl:find("glow", 1, true) then
						lightParts[#lightParts + 1] = d
					end
				end
			end
			if #lightParts == 0 then return false end

			local function evalNeonBoard()
				local gCnt, rCnt = 0, 0
				local gPos, rPos = {}, {}
				for _, lp in ipairs(lightParts) do
					if lp and lp.Parent then
						local c = lp.Color
						if c.G > c.R + 0.14 and c.G > 0.28 then
							gCnt = gCnt + 1
							gPos[#gPos + 1] = lp.Position
						elseif c.R > c.G + 0.14 and c.R > 0.28 then
							rCnt = rCnt + 1
							rPos[#rPos + 1] = lp.Position
						end
					end
				end
				-- Turning any RED exit GREEN (+120) heavily outweighs decorative dead-end green segments (+10)
				return (gCnt * 10 - rCnt * 120), gCnt, rCnt, gPos, rPos
			end

			local function getTileOrient(tileInst)
				local pt = getInteractPart(tileInst)
				local cf = pt and pt.CFrame or (tileInst:IsA("Model") and tileInst:GetPivot())
				if not cf then return nil, nil end
				return cf.RightVector, cf.UpVector
			end

			local function clickOnceAndWait(t)
				local pr = t.inst and t.inst.Parent and t.inst:FindFirstChildWhichIsA("ProximityPrompt", true)
				if not (pr and pr.Enabled) then return false end
				pr.HoldDuration = 0
				pr.RequiresLineOfSight = false
				if pr.MaxActivationDistance < 28 then pr.MaxActivationDistance = 28 end
				local oldRv, oldUv = getTileOrient(t.inst)
				pcall(fireproximityprompt, pr)
				local t0 = os.clock()
				while (os.clock() - t0) < 0.34 do
					task.wait(0.025)
					if State.unloaded or not pr.Enabled then return true end
					local rv, uv = getTileOrient(t.inst)
					if oldRv and rv and (rv:Dot(oldRv) < 0.90 or uv:Dot(oldUv) < 0.90) then
						task.wait(0.09)
						return true
					end
				end
				task.wait(0.06)
				return true
			end

			local function snapTileToOrient(t, targetRv, targetUv)
				if not (targetRv and targetUv) then return end
				for _ = 1, 4 do
					if State.unloaded or isBoardSolvedNow() then return end
					local rv, uv = getTileOrient(t.inst)
					if rv and uv and rv:Dot(targetRv) > 0.92 and uv:Dot(targetUv) > 0.92 then return end
					clickOnceAndWait(t)
				end
			end

			local startT = os.clock()
			local MAX_WAVE_SEC = 18.0
			for pass = 1, 3 do
				if State.unloaded or isBoardSolvedNow() or (os.clock() - startT) >= MAX_WAVE_SEC then break end
				local unvisited = {}
				for _, t in ipairs(rawTiles) do
					local pr = t.inst and t.inst.Parent and t.inst:FindFirstChildWhichIsA("ProximityPrompt", true)
					if pr and pr.Enabled then unvisited[#unvisited + 1] = t end
				end
				local passImproved = false
				while #unvisited > 0 and not State.unloaded and not isBoardSolvedNow() and (os.clock() - startT) < MAX_WAVE_SEC do
					local _, _, _, gPos, rPos = evalNeonBoard()
					local anchors = (#gPos > 0) and gPos or rPos
					-- Pick next tile closest to the live GREEN wavefront (or RED exits on first step) so water propagates cleanly across 3D U-bends!
					local pickIdx, bestD = 1, math.huge
					if #anchors > 0 then
						for ui, ut in ipairs(unvisited) do
							local dMin = math.huge
							for _, ap in ipairs(anchors) do
								local d = (ut.pos - ap).Magnitude
								if d < dMin then dMin = d end
							end
							if dMin < bestD then bestD, pickIdx = dMin, ui end
						end
					end
					local t = table.remove(unvisited, pickIdx)
					local maxStates = (t.shape == "Straight") and 2 or 4
					local bestScore = evalNeonBoard()
					local bestRv, bestUv = getTileOrient(t.inst)
					local bestStep = 0
					for step = 1, maxStates - 1 do
						if State.unloaded or isBoardSolvedNow() or (os.clock() - startT) >= MAX_WAVE_SEC then break end
						clickOnceAndWait(t)
						if isBoardSolvedNow() then return true end
						local sc = evalNeonBoard()
						if sc > bestScore then
							bestScore = sc
							bestRv, bestUv = getTileOrient(t.inst)
							bestStep = step
						end
					end
					if isBoardSolvedNow() then return true end
					if bestStep ~= (maxStates - 1) then
						snapTileToOrient(t, bestRv, bestUv)
					end
					if bestStep ~= 0 then passImproved = true end
					if isBoardSolvedNow() then return true end
				end
				if waitForBoardSolved(0.25) then return true end
				if not passImproved then break end
			end
			return waitForBoardSolved(0.25)
		end
		if not firstKey or #endKeys == 0 then
			if solveByLiveNeonWavefront() then
				State.solvedPipeBoards[puzzleFolder] = true
				if showToast then notifyUser("Pipe Solver", "Board solved (Wavefront)!", "check", 2.5) end
				return true
			end
			State.pipeBoardCooldown[puzzleFolder] = os.clock() + 4.0
			return false
		end

		-- Helper: rotate a single tile until its current port mask matches targetMask (stops immediately if solved!)
		local function rotateTileToMask(t, targetMask)
			local pr = t.inst:FindFirstChildWhichIsA("ProximityPrompt", true)
			if not (pr and pr.Enabled) then return false end
			pr.HoldDuration = 0
			pr.RequiresLineOfSight = false
			if pr.MaxActivationDistance < 28 then pr.MaxActivationDistance = 28 end
			for _ = 1, 4 do
				if State.unloaded or not t.inst.Parent or not pr.Enabled then return true end
				local curM = getPipeTileMask(t.inst, t.shape, bRight, bUp)
				if curM == targetMask then return true end
				pcall(fireproximityprompt, pr)
				local t0 = os.clock()
				while (os.clock() - t0) < 0.38 do
					task.wait(0.03)
					if not pr.Enabled then return true end
					if getPipeTileMask(t.inst, t.shape, bRight, bUp) ~= curM then
						task.wait(0.04)
						break
					end
				end
			end
			return getPipeTileMask(t.inst, t.shape, bRight, bUp) == targetMask
		end

		-- Detect static red/wall exit pipes around boundary tiles to prefer real exit sides first!
		local boardModel = puzzleFolder.Parent
		local staticPipeParts = {}
		if boardModel then
			for _, d in ipairs(boardModel:GetDescendants()) do
				if d:IsA("BasePart") and not d:IsDescendantOf(puzzleFolder) then
					local sz = d.Size
					if math.min(sz.X, sz.Y, sz.Z) <= 2.2 and math.max(sz.X, sz.Y, sz.Z) <= 12 then
						staticPipeParts[#staticPipeParts + 1] = d
					end
				end
			end
		end
		local function hasStaticPipeInDir(tileNode, dirBit)
			local dv = (dirBit == 1 and bUp) or (dirBit == 4 and -bUp) or (dirBit == 2 and bRight) or -bRight
			local probe = tileNode.pos + dv * (spacing * 0.85)
			for _, sp in ipairs(staticPipeParts) do
				local lp = sp.CFrame:PointToObjectSpace(probe)
				local hs = sp.Size * 0.5 + Vector3.new(0.55, 0.55, 0.55)
				if math.abs(lp.X) <= hs.X and math.abs(lp.Y) <= hs.Y and math.abs(lp.Z) <= hs.Z then
					return true
				end
			end
			return false
		end

		-- Try candidate entry sides for First (prefer static pipe / lit port first!)
		local fNode = grid[firstKey]
		local extCands = {}
		for _, d in ipairs(PIPE_DIRS) do
			if not grid[(fNode.r + d.dr) .. "," .. (fNode.c + d.dc)] then
				extCands[#extCands + 1] = d.b
			end
		end
		local fLit = isPipeLightLit(fNode.inst)
		local fCur = getPipeTileMask(fNode.inst, fNode.shape, bRight, bUp)
		table.sort(extCands, function(a, b)
			local sa = (fLit and bit32.band(fCur, a) ~= 0 and 10 or 0) + (hasStaticPipeInDir(fNode, a) and 5 or 0)
			local sb = (fLit and bit32.band(fCur, b) ~= 0 and 10 or 0) + (hasStaticPipeInDir(fNode, b) and 5 or 0)
			return sa > sb
		end)

		for _, fExt in ipairs(extCands) do
			local sol = computePipeSolution(grid, firstKey, endKeys, fExt)
			if sol then
				-- Prefer static-pipe exit orientation on ambiguous End tiles BEFORE rotating!
				local boundaryKeys = { firstKey }
				for _, ek in ipairs(endKeys) do boundaryKeys[#boundaryKeys + 1] = ek end
				local ambigList = {}
				for _, bk in ipairs(boundaryKeys) do
					local bn = grid[bk]
					local intReq = 0
					for _, d in ipairs(PIPE_DIRS) do
						local nk = (bn.r + d.dr) .. "," .. (bn.c + d.dc)
						if sol[nk] and bit32.band(sol[nk], d.opp) ~= 0 then
							intReq = bit32.bor(intReq, d.b)
						end
					end
					local alts = {}
					for _, m in ipairs(PIPE_SHAPES[bn.shape] or PIPE_SHAPES.Corner) do
						if bit32.band(m, intReq) == intReq then
							local extBits = bit32.band(m, bit32.bnot(intReq))
							local score = 0
							for _, d in ipairs(PIPE_DIRS) do
								if bit32.band(extBits, d.b) ~= 0 and hasStaticPipeInDir(bn, d.b) then
									score = score + 10
								end
							end
							if m == sol[bk] then score = score + 1 end
							alts[#alts + 1] = { m = m, score = score }
						end
					end
					table.sort(alts, function(a, b) return a.score > b.score end)
					if #alts >= 1 then sol[bk] = alts[1].m end
					if #alts > 1 then
						ambigList[#ambigList + 1] = { key = bk, alts = alts }
					end
				end

				-- Rotate First, then all active tiles in sol
				rotateTileToMask(fNode, sol[firstKey])
				for k, targetM in pairs(sol) do
					if k ~= firstKey then
						rotateTileToMask(grid[k], targetM)
					end
				end
				if waitForBoardSolved(0.32) then
					State.solvedPipeBoards[puzzleFolder] = true
					if showToast then notifyUser("Pipe Solver", "Board solved!", "check", 2.5) end
					return true
				end

				-- Server prompts still enabled -> flip ambiguous End/First off-grid ports (e.g. Up vs Down red pipe!)
				if #ambigList > 0 then
					local tried = 0
					local function tryAmbig(idx)
						if State.unloaded or tried >= 12 then return false end
						if idx > #ambigList then
							tried = tried + 1
							return waitForBoardSolved(0.28)
						end
						local item = ambigList[idx]
						for _, opt in ipairs(item.alts) do
							rotateTileToMask(grid[item.key], opt.m)
							if isBoardSolvedNow() then return true end
							if tryAmbig(idx + 1) then return true end
						end
						return false
					end
					if tryAmbig(1) then
						State.solvedPipeBoards[puzzleFolder] = true
						if showToast then notifyUser("Pipe Solver", "Board solved!", "check", 2.5) end
						return true
					end
				end
			end
		end
		-- Stage 1 (Flat Grid) did not finish -> run Stage 2 (Live Neon-Wavefront) for 3D U-bends / crossovers!
		if solveByLiveNeonWavefront() then
			State.solvedPipeBoards[puzzleFolder] = true
			if showToast then notifyUser("Pipe Solver", "Board solved (Wavefront)!", "check", 2.5) end
			return true
		end
		State.pipeBoardCooldown[puzzleFolder] = os.clock() + 4.0
		return false
	end)
	State.solvingPipeBoard = false
	return ok and solved == true
end

function FnLoot.findNearbyPipePuzzle(rootPos, maxDist, ignoreCooldown)
	local checked = {}
	local now = os.clock()
	for inst in pairs(PuzzleSet) do
		if inst and inst.Parent and inst:IsDescendantOf(Workspace) then
			local pf = inst.Parent
			if pf and not checked[pf] and not State.solvedPipeBoards[pf] then
				checked[pf] = true
				local cd = State.pipeBoardCooldown[pf]
				if ignoreCooldown or not cd or now >= cd then
					local sumP, cntP, anyEn = Vector3.zero, 0, false
					for _, ch in ipairs(pf:GetChildren()) do
						if ch:GetAttribute("InteractionType") == "BoardPuzzle" then
							local pt = getInteractPart(ch)
							if pt then sumP = sumP + pt.Position cntP = cntP + 1 end
							if not anyEn then
								local pr = ch:FindFirstChildWhichIsA("ProximityPrompt", true)
								if pr and pr.Enabled then anyEn = true end
							end
						end
					end
					if anyEn and cntP > 0 and (rootPos - (sumP / cntP)).Magnitude <= (maxDist or 14) then
						return pf
					end
				end
			end
		end
	end
	return nil
end


-- === FULL AFK AUTO-FARM BOT (v4.7.9: ZERO-FREEZE START + CHAIN-GRAPH ROOMS + SMART KEYCARD SWEEP + NON-CANCEL PLAYAGAIN) ===
function FnBot.registerRoom(rm, isDynamic)
	if not (rm and rm.Parent) then return end
	if not State.roomSpawnSeq[rm] then
		State.roomSeqCounter = (State.roomSeqCounter or 0) + 1
		State.roomSpawnSeq[rm] = State.roomSeqCounter
		State.roomSpawnedAt[rm] = os.clock()
		State.roomSpawnBatch[rm] = isDynamic and 1 or 0
	end
end

function FnBot.ensureRoomWatcher()
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local rooms = gf and gf:FindFirstChild("Rooms")
	if not rooms or State.botWatchedRooms == rooms then return end
	State.botWatchedRooms = rooms
	for _, rm in ipairs(rooms:GetChildren()) do
		FnBot.registerRoom(rm, false)
	end
	addConn(rooms.ChildAdded:Connect(function(rm)
		if not State.unloaded then FnBot.registerRoom(rm, true) end
	end))
end
FnBot.ensureRoomWatcher()

function FnBot.getDoorsOpened()
	local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
	local dv = pf and pf:FindFirstChild("DoorsOpened")
	return (dv and (dv:IsA("IntValue") or dv:IsA("NumberValue"))) and dv.Value or 0
end

function FnBot.setHoverHold(pos)
	local char, hrp, hum = getRoot()
	if not (char and hrp) then return end
	if pos then
		State.botHoldPos = pos
		if not (State.botBV and State.botBV.Parent == hrp) then
			if State.botBV and State.botBV.Parent then pcall(function() State.botBV:Destroy() end) end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "CsPressureBotHold"
			bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
			bv.P = 1e6
			bv.Velocity = Vector3.zero
			bv.Parent = hrp
			State.botBV = bv
		else
			State.botBV.Velocity = Vector3.zero
		end
		if hrp.Anchored and not Workspace:FindFirstChild("EntrySubmarine") then
			pcall(function() hrp.Anchored = false end)
		end
		if hum then hum.PlatformStand = true end
		local cf = CFrame.new(pos) * State.flyYawCF
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(cf)
		hrp.CFrame = cf
	else
		State.botHoldPos = nil
		if State.botBV and State.botBV.Parent then pcall(function() State.botBV:Destroy() end) end
		State.botBV = nil
		if not Config.flyEnabled then
			restoreLandPhysics(hrp, hum, resolveMainClient())
		elseif hrp then
			State.flyPos = hrp.Position
		end
	end
end

-- Asynchronous, zero-freeze auto-setup (ONLY applies settings that were not already active, yielding between steps!)
function FnBot.applyAutoSetupAsync()
	if not Config.botAutoSetup or State.unloaded then return end
	local needGod = not Config.godMode
	local needImm = not Config.enemyImmunity
	local needEye = not Config.noEyefestation
	local needSL = not Config.noSearchlights
	local needOxy = not Config.infOxygen
	local needPr = not Config.instantPrompts
	local needFB = not Config.fullbright
	local needHP = not Config.bypassHotPotato
	local needRD = not Config.bypassRestlessDreams

	Config.godMode = true
	Config.antiVoid = true
	Config.autoResist = true
	Config.enemyImmunity = true
	Config.noTurrets = true
	Config.noEyefestation = true
	Config.noSearchlights = true
	Config.noImaginary = true
	Config.infOxygen = true
	Config.avoidSkyZone = true
	if (Config.triggerDist or 0) < 280 then Config.triggerDist = 280 end
	if (Config.safeHeight or 0) < 220 then Config.safeHeight = 220 end
	Config.autoHideLocker = true
	Config.bypassHotPotato = true
	Config.bypassRestlessDreams = true
	Config.fullbright = true
	Config.instantPrompts = true
	Config.autoDoors = true
	Config.autoSwitches = true
	Config.autoQTE = true
	Config.autoPipePuzzle = true
	Config.autoSkipStart = true
	Config.skipBossCutscenes = true
	Config.autoFixCamera = true

	if isInRun() then
		if needGod then FnSafe.setGodMode(true) task.wait() end
		if needImm then FnSafe.setEnemyImmunity(true) task.wait() end
		FnSafe.setNoEyefestation(true)
		if needSL then FnSafe.setNoSearchlights(true) task.wait() end
		if needOxy then FnSafe.setInfOxygen(true) end
		if needFB then FnSafe.setFullbright(true) end
		if needHP then FnSafe.setBypassHotPotato(true) end
		if needRD then FnSafe.setBypassRestlessDreams(true) task.wait() end
		if needPr then FnSafe.setInstantPrompts(true) task.wait() end
		FnAudio.sweepAndMuteAllSounds()
	end
	syncWindUIFromConfig()
end

function FnBot.waitYield(sec)
	local t0 = os.clock()
	while (os.clock() - t0) < sec do
		if State.unloaded or not Config.afkBotEnabled or State.botSuiciding then return false end
		local mc = resolveMainClient()
		if State.isAvoiding or State.isReturning or (mc and mc.LockerState) or FnSafe.isEffectivelyDead(mc) then
			return false
		end
		task.wait(0.03)
	end
	return true
end

function FnBot.isKeyObject(inst)
	if not inst then return false end
	local it = inst:GetAttribute("InteractionType")
	if it == "KeyCard" or it == "InnerKeyCard" or it == "RidgeKeyCard" or it == "OrangeKeyCard" or it == "PasswordPaper" then
		return true
	end
	local low = string.lower(tostring(inst.Name) .. " " .. tostring(inst:GetAttribute("DisplayName") or "") .. " " .. tostring(it or ""))
	return low:find("keycard", 1, true) ~= nil or low:find("passwordpaper", 1, true) ~= nil
end

function FnBot.isItemStillCollectable(inst, allowDisabledPromptIfKey)
	if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) then return false end
	if not allowDisabledPromptIfKey and State.botSkippedItems[inst] then return false end
	if FnLoot.isShopItem(inst) then return false end
	local anyPr, anyEn = false, false
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			anyPr = true
			if d.Enabled and not State.blockedPrompts[d] then anyEn = true break end
		end
	end
	if anyPr and not anyEn then
		-- KeyCard/PasswordPaper inside a closed drawer may start with Enabled=false until drawer opens!
		if allowDisabledPromptIfKey then return true end
		return false
	end
	return true
end

function FnBot.isContainerExplosive(cont)
	if not (cont and cont.Parent) then return false end
	if cont:GetAttribute("Explosive") == true or cont:GetAttribute("HasMine") == true or cont:GetAttribute("Trapped") == true then return true end
	for _, d in ipairs(cont:GetDescendants()) do
		local it = tostring(d:GetAttribute("InteractionType") or "")
		local dl = string.lower(d.Name .. " " .. it)
		if dl:find("landmine", 1, true) or dl:find("tripmine", 1, true) or dl:find("subspace", 1, true) or dl:find("explos", 1, true) or dl:find("bomb", 1, true) then
			return true
		end
	end
	return false
end

function FnBot.tryOpenParentContainer(inst)
	if not (inst and inst.Parent) then return false end
	local isKey = FnBot.isKeyObject(inst)
	local cur = inst.Parent
	for _ = 1, 6 do
		if not cur or cur == Workspace then break end
		local it = cur:GetAttribute("InteractionType")
		if it == "DrawerBase" or it == "ItemLocker" or it == "SmallCrate" or it == "WoodenChest" then
			if FnBot.isContainerExplosive(cur) then
				FnSafe.disarmHazardInstance(cur)
				if not isKey then return false end
			end
			return FnLoot.fireAllPromptsIn(cur, nil, 0)
		end
		cur = cur.Parent
	end
	return false
end

function FnBot.collectSingleTarget(inst, labelTxt)
	local isKey = FnBot.isKeyObject(inst)
	if not FnBot.isItemStillCollectable(inst, isKey) then return false end
	local pt = getInteractPart(inst)
	if not pt then return false end
	State.botStatus = labelTxt or ("Loot: " .. inst.Name)

	local targetPos = pt.Position + Vector3.new(0, 1.15, 0)
	FnBot.setHoverHold(targetPos)
	local waitD = math.clamp(tonumber(Config.botLootDelay) or 0.13, 0.05, 0.40)
	if not FnBot.waitYield(waitD) then return false end

	-- If a keycard/password sits inside a closed drawer with disabled prompt, open its drawer FIRST!
	if isKey and not FnBot.isItemStillCollectable(inst, false) then
		FnBot.tryOpenParentContainer(inst)
		if not FnBot.waitYield(0.18) then return false end
	end

	local _, hrp = getRoot()
	if not hrp then return false end
	State.pickupCooldown[inst] = nil
	FnLoot.interactWithPickupInstant(inst, hrp)

	-- Wait for server to remove/disable the item (reset idle watchdog ONLY on real confirmed pickup!)
	local t0 = os.clock()
	while (os.clock() - t0) < 0.36 do
		if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) then State.botLastProgressAt = os.clock() return true end
		if not isKey and not FnBot.isItemStillCollectable(inst, false) then State.botLastProgressAt = os.clock() return true end
		if not FnBot.waitYield(0.04) then return false end
	end

	-- Retry once: open parent Drawer/Crate/ItemLocker if item was trapped inside closed furniture
	FnBot.tryOpenParentContainer(inst)
	if not FnBot.waitYield(0.16) then return false end
	State.pickupCooldown[inst] = nil
	FnLoot.interactWithPickupInstant(inst, hrp)
	local t1 = os.clock()
	while (os.clock() - t1) < 0.36 do
		if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) then State.botLastProgressAt = os.clock() return true end
		if not isKey and not FnBot.isItemStillCollectable(inst, false) then State.botLastProgressAt = os.clock() return true end
		if not FnBot.waitYield(0.04) then return false end
	end

	-- Never permanently blacklist keys/passwords (only skip regular loot if glitched!)
	if not isKey then
		State.botSkippedItems[inst] = true
	end
	return false
end

function FnBot.resolveRoomValue(valObj, roomsList, nearPos, excludeRoom, preferOlderThanExclude)
	if not valObj then return nil end
	if valObj:IsA("ObjectValue") then
		local v = valObj.Value
		if typeof(v) == "Instance" and v.Parent then return v end
		return nil
	elseif valObj:IsA("StringValue") then
		local targetName = valObj.Value
		if not targetName or targetName == "" then return nil end
		local exSeq = (preferOlderThanExclude and excludeRoom) and (State.roomSpawnSeq[excludeRoom] or 0) or 0
		local bestRm, bestScore = nil, math.huge
		for _, rm in ipairs(roomsList) do
			if rm ~= excludeRoom and rm.Name == targetName then
				local d = 0
				if nearPos then
					local okP, cfP = pcall(function() return rm:GetPivot() end)
					d = (okP and typeof(cfP) == "CFrame") and (cfP.Position - nearPos).Magnitude or 0
				end
				-- Prefer an older room when resolving Exit so duplicate room names at 40-60+ NEVER form a forward cycle!
				local penalty = (exSeq > 0 and (State.roomSpawnSeq[rm] or 0) > exSeq) and 50000 or 0
				local sc = d + penalty
				if sc < bestScore then bestScore, bestRm = sc, rm end
			end
		end
		return bestRm
	end
	return nil
end

function FnBot.isStrictMainProgressDoor(inst, allowBigFallback)
	if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) then return false end
	local it = inst:GetAttribute("InteractionType")
	if it == "Trickster" or it == "ChaseDoor" or it == "ChaseEmptyDoor" or it == "InnerLock" then return false end
	if inst:FindFirstAncestor("TricksterRoom") then return false end
	local pName = inst.Parent.Name
	if pName == "Prefabs" then return false end
	if pName == "Interactables" then
		if not allowBigFallback then return false end
		return (it == "BigDoor" or it == "LargeRoundDoor" or inst:GetAttribute("ProgressDoor") == true or (inst:FindFirstChild("Enter") ~= nil and inst:FindFirstChild("Exit") ~= nil))
	end
	return (inst:GetAttribute("ProgressDoor") == true)
		or (pName == "Entrances")
		or (inst:FindFirstChild("Enter") ~= nil and inst:FindFirstChild("Exit") ~= nil)
		or (allowBigFallback and (it == "BigDoor" or it == "LargeRoundDoor" or it == "DoubleDoor" or it == "DoubleDoorSide"))
end

-- Reconstructs the EXACT forward room order (Endless 200+ safe, direct Entrances scan, Door-Sign priority, NEVER strands on passed rooms!)
function FnBot.findFrontierDoor()
	FnBot.ensureRoomWatcher()
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local rooms = gf and gf:FindFirstChild("Rooms")
	if not rooms then return nil, nil, nil, {} end
	local roomsList = rooms:GetChildren()
	for _, rm in ipairs(roomsList) do FnBot.registerRoom(rm, false) end

	local doorRecs = {}
	local seenDoors = {}
	local hasOutgoing = {}
	local incomingDoor = {}

	local function registerDoorCand(inst, allowBig)
		if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) or seenDoors[inst] then return end
		if not FnBot.isStrictMainProgressDoor(inst, allowBig) then return end
		seenDoors[inst] = true
		local enterRm = getRoomAncestor(inst)
		local dPos = getEntityPos(inst)
		local exitRm = FnBot.resolveRoomValue(inst:FindFirstChild("Exit"), roomsList, dPos, enterRm, true)
		if not enterRm then
			enterRm = FnBot.resolveRoomValue(inst:FindFirstChild("Enter"), roomsList, dPos, exitRm)
		end
		if enterRm then
			incomingDoor[enterRm] = inst
			if exitRm and exitRm ~= enterRm then
				hasOutgoing[exitRm] = inst
			end
			doorRecs[#doorRecs + 1] = { door = inst, enterRm = enterRm, exitRm = exitRm }
		end
	end

	for inst in pairs(DoorSet) do
		if inst and inst.Parent and inst:IsDescendantOf(Workspace) then
			registerDoorCand(inst, true)
		else
			DoorSet[inst] = nil
		end
	end
	-- Direct Entrances scan across all live rooms so StreamingEnabled / late InteractionType NEVER hides a real door!
	for _, rm in ipairs(roomsList) do
		local entF = rm:FindFirstChild("Entrances")
		if entF then
			for _, ch in ipairs(entF:GetChildren()) do
				if ch:IsA("Model") then
					DoorSet[ch] = true
					registerDoorCand(ch, true)
				end
			end
		end
		local intF = rm:FindFirstChild("Interactables")
		if intF then
			for _, ch in ipairs(intF:GetChildren()) do
				local it = ch:GetAttribute("InteractionType")
				if it == "BigDoor" or it == "LargeRoundDoor" or ch:GetAttribute("ProgressDoor") == true then
					DoorSet[ch] = true
					registerDoorCand(ch, true)
				end
			end
		end
	end

	-- Compute topological depth (cycle-safe up to 2000 rooms — fixes Endless Room 201+ depth collapse!)
	local depthMemo = {}
	local visiting = {}
	local function getDepth(rm, guard)
		if not rm then return 0 end
		if depthMemo[rm] then return depthMemo[rm] end
		if visiting[rm] or guard > 2000 then return 0 end
		local inc = incomingDoor[rm]
		if not inc then
			depthMemo[rm] = 0
			return 0
		end
		visiting[rm] = true
		local dPos = getEntityPos(inc)
		local prevRm = FnBot.resolveRoomValue(inc:FindFirstChild("Exit"), roomsList, dPos, rm, true)
		local dep = prevRm and (getDepth(prevRm, guard + 1) + 1) or 1
		visiting[rm] = nil
		depthMemo[rm] = dep
		return dep
	end
	for _, rm in ipairs(roomsList) do getDepth(rm, 0) end

	-- Sort rooms chronologically: live-spawned rooms (batch 1) strictly by monotonic spawnSeq; initial rooms (batch 0) by depth then spawnSeq!
	table.sort(roomsList, function(a, b)
		local ba, bb = State.roomSpawnBatch[a] or 0, State.roomSpawnBatch[b] or 0
		if ba ~= bb then return ba < bb end
		if ba == 1 then
			return (State.roomSpawnSeq[a] or 0) < (State.roomSpawnSeq[b] or 0)
		end
		local da, db = depthMemo[a] or 0, depthMemo[b] or 0
		if da ~= db then return da < db end
		return (State.roomSpawnSeq[a] or 0) < (State.roomSpawnSeq[b] or 0)
	end)
	local roomRank = {}
	for idx, rm in ipairs(roomsList) do roomRank[rm] = idx end

	local doorsNow = FnBot.getDoorsOpened()
	local function scoreDoorRec(rec, strictMode)
		local d = rec.door
		if FnLoot.isDoorOpened(d) then return -1 end
		local isTail = (hasOutgoing[rec.enterRm] == nil)
		local markedOpen = (State.botOpenedDoors[d] == true)
		if strictMode and (markedOpen or not isTail) then return -1 end
		local lockedNow = FnLoot.isDoorLocked(d)
		local rPr = (not lockedNow) and d:FindFirstChild("Root") and d.Root:FindFirstChildWhichIsA("ProximityPrompt")
		local prBonus = (rPr and rPr.Enabled == false) and 0 or 50
		local rnk = roomRank[rec.enterRm] or 0
		local seq = State.roomSpawnSeq[rec.enterRm] or 0
		local dNum = FnLoot.getDoorSignNumber(d)
		local signBonus = 0
		if dNum ~= nil then
			if dNum >= doorsNow and dNum <= (doorsNow + 8) then
				signBonus = 50000000 + dNum * 1000
			elseif dNum < doorsNow then
				-- Old passed door number: heavily penalize so bot NEVER goes backwards!
				signBonus = -25000000
			end
		end
		local tailBonus = isTail and 50000 or 0
		local freshBonus = (not markedOpen) and 25000 or 0
		return signBonus + rnk * 100000 + tailBonus + freshBonus + (seq % 10000) + prBonus
	end

	-- Tier 1: strict unopened tail door; Tier 2: ANY physically still-closed main door (immune to duplicate-name isTail or botOpenedDoors false positives!)
	local bestRec, bestScore = nil, -1
	for _, rec in ipairs(doorRecs) do
		local sc = scoreDoorRec(rec, true)
		if sc > bestScore then bestScore, bestRec = sc, rec end
	end
	if not bestRec then
		for _, rec in ipairs(doorRecs) do
			local sc = scoreDoorRec(rec, false)
			if sc > bestScore then bestScore, bestRec = sc, rec end
		end
	end

	if not bestRec then
		-- Return the NEWEST room (not roomsList[#roomsList - 1]!) so bot advances forward to trigger StreamingEnabled door!
		local tailRm = roomsList[#roomsList]
		return nil, tailRm, tailRm, roomsList
	end

	local farmRoom = bestRec.exitRm
	if not (farmRoom and farmRoom.Parent) then
		for i, rm in ipairs(roomsList) do
			if rm == bestRec.enterRm and i > 1 then
				farmRoom = roomsList[i - 1]
				break
			end
		end
	end
	if not farmRoom then farmRoom = roomsList[#roomsList] end
	return bestRec.door, farmRoom, bestRec.enterRm, roomsList
end

function FnBot.gatherRoomTargets(targetRooms, keysOnly, includeDirectScan)
	local allowedRooms = {}
	for _, rm in ipairs(targetRooms) do
		if rm and rm.Parent then allowedRooms[rm] = true end
	end
	local keyTargets, lootTargets = {}, {}
	local seen = {}
	local minRes = tonumber(Config.botMinResearch) or 15

	local function evalInst(inst)
		if not (inst and inst.Parent and inst:IsDescendantOf(Workspace)) or seen[inst] then return end
		local rm = getRoomAncestor(inst)
		if not (rm and allowedRooms[rm]) then return end
		local isKey = FnBot.isKeyObject(inst)
		if not FnBot.isItemStillCollectable(inst, isKey) then return end
		seen[inst] = true
		local it = inst:GetAttribute("InteractionType")
		local dName = tostring(inst:GetAttribute("DisplayName") or inst.Name)
		local lowAll = string.lower(inst.Name .. " " .. dName .. " " .. tostring(it or ""))
		local isBreacher = lowAll:find("breacher", 1, true) ~= nil
		if isKey then
			if not FnLoot.isItemBlacklisted(inst) and FnLoot.shouldAutoCollectInstance(inst) then
				keyTargets[#keyTargets + 1] = { inst = inst, label = "Key: " .. dName }
			end
		elseif not keysOnly then
			if it == "CurrencyBase" and Config.botCollectResearch then
				local amt = tonumber(inst:GetAttribute("Amount")) or 5
				if amt >= minRes then
					lootTargets[#lootTargets + 1] = { inst = inst, label = "Loot $" .. tostring(amt) }
				end
			elseif it == "Document" and Config.botCollectDocuments then
				lootTargets[#lootTargets + 1] = { inst = inst, label = "Doc: " .. inst.Name }
			elseif isBreacher and Config.botCollectCodeBreacher then
				if not FnLoot.isItemBlacklisted(inst) and FnLoot.shouldAutoCollectInstance(inst) then
					lootTargets[#lootTargets + 1] = { inst = inst, label = "CodeBreacher" }
				end
			end
		end
	end

	for inst in pairs(InteractSet) do evalInst(inst) end
	if includeDirectScan then
		for _, rm in ipairs(targetRooms) do
			if rm and rm.Parent then
				for _, d in ipairs(rm:GetDescendants()) do
					local it = d:GetAttribute("InteractionType")
					if it == "KeyCard" or it == "InnerKeyCard" or it == "RidgeKeyCard" or it == "OrangeKeyCard" or it == "PasswordPaper" then
						evalInst(d)
					end
				end
			end
		end
	end
	return keyTargets, lootTargets
end

-- Sweeps a locked room's center & interior office doors so StreamingEnabled replicates late keycards/passwords!
function FnBot.sweepLockedRoomForKeycard(farmRoom, roomsList)
	if not (farmRoom and farmRoom.Parent) then return false end
	State.botStatus = "Searching Key..."
	-- Open any interior office doors inside farmRoom (e.g. 32xOffice3.Interactables.NormalDoor)
	for _, d in ipairs(farmRoom:GetDescendants()) do
		if State.unloaded or not Config.afkBotEnabled or State.botSuiciding then return false end
		local it = d:GetAttribute("InteractionType")
		if it == "DoorBase" and d.Parent and (d.Parent.Name == "Interactables" or d.Parent.Name == "Prefabs") then
			local ov = d:FindFirstChild("OpenValue")
			if not (ov and ov.Value) and not FnLoot.isDoorLocked(d) then
				local dp = getInteractPart(d)
				if dp then
					FnBot.setHoverHold(dp.Position + Vector3.new(0, 1.4, 0))
					if not FnBot.waitYield(0.14) then return false end
					FnLoot.fireAllPromptsIn(d, nil, 0, true)
				end
			end
		end
	end
	-- Hover at farmRoom center briefly so StreamingEnabled streams all drawers & keycards
	local okP, cfP = pcall(function() return farmRoom:GetPivot() end)
	if okP and typeof(cfP) == "CFrame" then
		FnBot.setHoverHold(cfP.Position + Vector3.new(0, 3.0, 0))
		if not FnBot.waitYield(0.35) then return false end
	end
	local scanRooms = { farmRoom }
	for i = math.max(1, #roomsList - 3), #roomsList do
		if roomsList[i] ~= farmRoom then scanRooms[#scanRooms + 1] = roomsList[i] end
	end
	local foundKeys = FnBot.gatherRoomTargets(scanRooms, true, true)
	if #foundKeys > 0 then
		FnBot.collectListNearestFirst(foundKeys)
		return true
	end
	return false
end

function FnBot.collectListNearestFirst(list)
	local remaining = {}
	for i, item in ipairs(list) do remaining[i] = item end
	while #remaining > 0 do
		if State.unloaded or not Config.afkBotEnabled or State.botSuiciding then return false end
		local mc = resolveMainClient()
		local _, hrp = getRoot()
		if not hrp or State.isAvoiding or State.isReturning or (mc and mc.LockerState) or FnSafe.isEffectivelyDead(mc) then
			return false
		end
		local bestIdx, bestDist = nil, math.huge
		for i = #remaining, 1, -1 do
			local it = remaining[i]
			if not FnBot.isItemStillCollectable(it.inst, FnBot.isKeyObject(it.inst)) then
				table.remove(remaining, i)
			else
				local pt = getInteractPart(it.inst)
				if not pt then
					table.remove(remaining, i)
				else
					local d = (hrp.Position - pt.Position).Magnitude
					if d < bestDist then bestDist, bestIdx = d, i end
				end
			end
		end
		if not bestIdx then break end
		local pick = table.remove(remaining, bestIdx)
		FnBot.collectSingleTarget(pick.inst, pick.label)
	end
	return true
end

function FnBot.findUnsolvedPuzzleInRooms(roomList)
	local allowed = {}
	for _, rm in ipairs(roomList) do
		if rm and rm.Parent then allowed[rm] = true end
	end
	local checked = {}
	for inst in pairs(PuzzleSet) do
		if inst and inst.Parent and inst:IsDescendantOf(Workspace) then
			local pf = inst.Parent
			if pf and not checked[pf] and not State.solvedPipeBoards[pf] and (State.botPuzzleFails[pf] or 0) < 2 then
				checked[pf] = true
				local rm = getRoomAncestor(pf)
				if rm and allowed[rm] then
					local sumP, cntP, anyEn, nVec = Vector3.zero, 0, false, nil
					for _, ch in ipairs(pf:GetChildren()) do
						if ch:GetAttribute("InteractionType") == "BoardPuzzle" then
							local pt = getInteractPart(ch)
							local cf = pt and pt.CFrame or (ch:IsA("Model") and ch:GetPivot())
							if cf then
								sumP = sumP + cf.Position
								cntP = cntP + 1
								if not nVec then nVec = cf.LookVector end
							end
							if not anyEn then
								local pr = ch:FindFirstChildWhichIsA("ProximityPrompt", true)
								if pr and pr.Enabled then anyEn = true end
							end
						end
					end
					if anyEn and cntP > 0 then
						return pf, (sumP / cntP), (nVec or Vector3.new(0, 0, 1))
					end
				end
			end
		end
	end
	return nil, nil, nil
end

function FnBot.performCleanSuicide(reasonTxt)
	if State.botSuiciding or State.unloaded then return end
	State.botSuiciding = true
	State.botStatus = "CASHOUT: " .. tostring(reasonTxt or "Restart")
	FnBot.setHoverHold(nil)
	if State.isAvoiding then
		State.isAvoiding = false
		State.avoidSavedCF = nil
		if State.safePad and State.safePad.Parent then pcall(function() State.safePad:Destroy() end) end
		State.safePad = nil
		local _, h0 = getRoot()
		setSafeStabilizer(h0, false)
	end
	if Config.flyEnabled then stopFly() end

	-- Temporarily disable GodMode protections so server records a real death & awards ALL Kroner!
	pcall(function() CollectionService:RemoveTag(localPlayer, "GodMode") end)
	local mc = resolveMainClient()
	if mc and type(mc.LocalDamage) == "table" then
		mc.LocalDamage.DamageImunity = false
	end
	notifyUser("AFK Bot", "Cashout: " .. tostring(reasonTxt or "Restarting"), "refresh-cw", 4)

	local function isDeadNow()
		local mNow = resolveMainClient()
		local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
		local hp = pf and pf:FindFirstChild("Health")
		if hp and (hp:IsA("IntValue") or hp:IsA("NumberValue")) and hp.Value <= 0 then return true end
		if localPlayer and localPlayer:GetAttribute("Dead") == true then return true end
		return FnSafe.isEffectivelyDead(mNow)
	end

	-- Step 1: Fire Pressure's own LocalDamage / ChangeHealth remotes directly (instant, cleanest server death!)
	local evF = FnSafe.getEventsFolder()
	if evF then
		local ld = evF:FindFirstChild("LocalDamage")
		local ch = evF:FindFirstChild("ChangeHealth")
		if ld and ld:IsA("RemoteEvent") then
			pcall(function() ld:FireServer(9999, nil, nil, "Lopee") end)
		end
		if ch and ch:IsA("RemoteEvent") then
			pcall(function() ch:FireServer(-9999) end)
		end
	end
	for _ = 1, 20 do
		if State.unloaded or isDeadNow() then break end
		task.wait(0.1)
	end

	-- Step 2: Fallback WallDwellers LocalDamage + local Humanoid kill
	if not State.unloaded and not isDeadNow() then
		if evF and evF:FindFirstChild("LocalDamage") then
			pcall(function() evF.LocalDamage:FireServer(999999999, "WallDwellers", 1, "Normal") end)
		end
		local _, _, hum = getRoot()
		if hum and hum.Health > 0 then pcall(function() hum.Health = 0 end) end
		for _ = 1, 18 do
			if State.unloaded or isDeadNow() then break end
			task.wait(0.1)
		end
	end

	-- Step 3: Ultimate fallback — drop straight below FallenPartsDestroyHeight (-980)
	if not State.unloaded and not isDeadNow() then
		local char, hrp = getRoot()
		if char and hrp then
			local voidY = math.min((Workspace.FallenPartsDestroyHeight or -900) - 80, -980)
			local voidCF = CFrame.new(hrp.Position.X, voidY, hrp.Position.Z)
			pcall(function()
				hrp.Anchored = false
				char:PivotTo(voidCF)
				hrp.CFrame = voidCF
			end)
			if evF and evF:FindFirstChild("SyncedPivot") then
				task.spawn(function() pcall(function() evF.SyncedPivot:InvokeServer(voidCF) end) end)
			end
		end
		for _ = 1, 25 do
			if State.unloaded or isDeadNow() then break end
			task.wait(0.15)
		end
	end

	State.botSuiciding = false
	State.botDeathSeenAt = os.clock()
	State.botLastPlayAgainAt = 0
	State.botPlayAgainTries = 0
end

function FnBot.clickGuiButton(btn)
	if not (btn and btn:IsA("GuiButton")) then return false end
	local clicked = false
	if firesignal then
		pcall(function() firesignal(btn.Activated) clicked = true end)
		pcall(function() firesignal(btn.MouseButton1Click) clicked = true end)
	end
	if not clicked and getconnections then
		for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
			pcall(function()
				for _, conn in ipairs(getconnections(sig)) do
					if conn and conn.Function then
						task.spawn(conn.Function)
						clicked = true
					elseif conn and conn.Fire then
						conn:Fire()
						clicked = true
					end
				end
			end)
		end
	end
	return clicked
end

function FnBot.isGuiActuallyVisible(obj)
	if not (obj and obj:IsA("GuiObject") and obj.Visible) then return false end
	if obj.AbsoluteSize.X < 8 or obj.AbsoluteSize.Y < 8 then return false end
	local cur = obj.Parent
	while cur and not cur:IsA("PlayerGui") do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

function FnBot.findDeathButtons()
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil, nil, false end
	local playBtn, skipBtn, countdownActive = nil, nil, false
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "CsPressureCursorUnlocker" then
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("GuiButton") and FnBot.isGuiActuallyVisible(d) then
					local txt = ""
					if d:IsA("TextButton") then txt = tostring(d.Text or "") end
					for _, sub in ipairs(d:GetDescendants()) do
						if sub:IsA("TextLabel") and sub.Visible and sub.Text ~= "" then
							txt = txt .. " " .. tostring(sub.Text)
						end
					end
					local combined = string.lower(d.Name .. " " .. txt)
					if combined:find("play again", 1, true) or combined:find("playagain", 1, true) or combined:find("retry", 1, true) then
						if combined:find("cancel", 1, true) or combined:find("teleport", 1, true) or txt:match("%d") then
							countdownActive = true
						else
							playBtn = d
						end
					elseif (combined:find("skip", 1, true) or combined:find("continue", 1, true)) and not combined:find("sub", 1, true) then
						skipBtn = d
					end
				elseif d:IsA("TextLabel") and FnBot.isGuiActuallyVisible(d) then
					local tl = string.lower(tostring(d.Text or ""))
					if tl:find("teleporting", 1, true) or tl:find("starting new", 1, true) or tl:find("play again in", 1, true) then
						countdownActive = true
					end
				end
			end
		end
	end
	return playBtn, skipBtn, countdownActive
end

function FnBot.hasEndOrDeathScreen()
	local playBtn, skipBtn, cd = FnBot.findDeathButtons()
	if playBtn or skipBtn or cd then return true end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local mainG = pg:FindFirstChild("Main")
	if mainG then
		for _, nm in ipairs({ "DeathScreen", "EndScreen", "VictoryScreen", "PlayAgain", "EscapeOutro" }) do
			local obj = mainG:FindFirstChild(nm, true)
			if obj and obj:IsA("GuiObject") and obj.Visible then return true end
		end
	end
	return false
end

-- Non-cancelling PlayAgain handler: fires ONCE and waits 22s so Pressure's 5s countdown NEVER gets toggled off!
function FnBot.handleDeathAndPlayAgain(now, isVictory)
	FnBot.setHoverHold(nil)
	if not State.botDeathSeenAt then
		State.botDeathSeenAt = now
		State.botLastPlayAgainAt = 0
		State.botPlayAgainTries = 0
	end
	if not Config.botAutoRestart then
		State.botStatus = isVictory and "Finished!" or "Dead (Auto-Restart OFF)"
		return
	end

	local elapsed = now - State.botDeathSeenAt
	if elapsed < 6.0 then
		State.botStatus = string.format("Payout %.0fs...", math.max(0, 6.0 - elapsed))
		return
	end

	local playBtn, skipBtn, countdownActive = FnBot.findDeathButtons()
	if countdownActive then
		State.botStatus = "Teleporting (PlayAgain)..."
		return
	end

	-- Advance death document / results screen first if a Skip/Continue button is visible
	if skipBtn and not playBtn and (now - (State.botLastSkipBtnAt or 0)) >= 2.5 then
		State.botLastSkipBtnAt = now
		State.botStatus = "Skipping Death Screen..."
		FnBot.clickGuiButton(skipBtn)
		return
	end

	-- Cooldown 22s after each PlayAgain attempt so the 5-second timer NEVER gets cancelled or reset!
	local sinceLast = now - (State.botLastPlayAgainAt or 0)
	if (State.botLastPlayAgainAt or 0) > 0 and sinceLast < 22.0 then
		State.botStatus = string.format("PlayAgain Wait %.0fs", math.max(0, 22.0 - sinceLast))
		return
	end

	State.botLastPlayAgainAt = now
	State.botPlayAgainTries = (State.botPlayAgainTries or 0) + 1
	local tryNum = State.botPlayAgainTries

	-- On odd attempts (1st, 3rd): prefer clicking the REAL visible PlayAgain button; fall back to remote if no button
	-- On even attempts (2nd, 4th): fire Events.PlayAgain directly (InvokeServer if RemoteFunction, else FireServer)
	local didGui = false
	if playBtn and (tryNum % 2 == 1) then
		State.botStatus = "Clicking PlayAgain..."
		didGui = FnBot.clickGuiButton(playBtn)
	end
	if not didGui then
		State.botStatus = "Firing PlayAgain..."
		local evF = FnSafe.getEventsFolder()
		local pa = evF and evF:FindFirstChild("PlayAgain")
		if pa then
			if pa:IsA("RemoteFunction") then
				task.spawn(function() pcall(function() pa:InvokeServer() end) end)
			elseif pa:IsA("RemoteEvent") then
				pcall(function() pa:FireServer() end)
			end
		elseif playBtn then
			FnBot.clickGuiButton(playBtn)
		end
	end
end

function FnBot.runLoop(mySession)
	FnBot.ensureRoomWatcher()
	FnBot.applyAutoSetupAsync()
	if State.unloaded or not Config.afkBotEnabled or State.botSession ~= mySession then return end

	local initT = os.clock()
	State.botLastProgressAt = initT
	State.botLastRoomAdvanceAt = initT
	State.botRoomDodgeBonus = 0
	State.botNoDoorSince = 0
	State.botProbeIdx = 0
	State.botLastRoomSeq = State.roomSeqCounter or 0
	State.botLastDoors = FnBot.getDoorsOpened()
	State.botSoftUnstuckDone = false
	State.botDeathSeenAt = nil
	State.botLastPlayAgainAt = 0
	State.botPlayAgainTries = 0

	while not State.unloaded and Config.afkBotEnabled and State.botSession == mySession do
		local okTick, errTick = pcall(function()
		if not isInRun() then
			State.botStatus = "Waiting for Run..."
			FnBot.setHoverHold(nil)
			task.wait(0.5)
		else
			local now = os.clock()
			local mc = resolveMainClient()
			local char, hrp = getRoot()
			local doorsNow = FnBot.getDoorsOpened()

			-- Progress tracking: ONLY true DoorsOpened++ resets hard room clock (immune to StreamingEnabled re-adds & monster-dodge loops!)
			local seqNow = State.roomSeqCounter or 0
			if doorsNow < (State.botLastDoors or 0) then
				State.botLastDoors = doorsNow
				State.botLastRoomSeq = seqNow
				State.botLastProgressAt = now
				State.botLastRoomAdvanceAt = now
				State.botRoomDodgeBonus = 0
				State.botNoDoorSince = 0
				State.botSoftUnstuckDone = false
				table.clear(State.botSeenFrontierDoors)
				table.clear(State.botOpenedDoors)
				table.clear(State.botFarmedRooms)
				table.clear(State.botPuzzleFails)
			elseif doorsNow > (State.botLastDoors or 0) then
				State.botLastDoors = doorsNow
				State.botLastRoomSeq = seqNow
				State.botLastProgressAt = now
				State.botLastRoomAdvanceAt = now
				State.botRoomDodgeBonus = 0
				State.botNoDoorSince = 0
				State.botSoftUnstuckDone = false
			elseif seqNow > (State.botLastRoomSeq or 0) then
				State.botLastRoomSeq = seqNow
				State.botLastProgressAt = now
			end

			-- 1. Check Death / End Screen -> wait for payout & trigger PlayAgain ONCE (no 4s cancel spam!)
			local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
			local hpVal = pf and pf:FindFirstChild("Health")
			local isDead = FnSafe.isEffectivelyDead(mc)
				or (localPlayer and localPlayer:GetAttribute("Dead") == true)
				or (hpVal and (hpVal:IsA("IntValue") or hpVal:IsA("NumberValue")) and hpVal.Value <= 0)
			local isVictory = (doorsNow >= 114 and FnBot.hasEndOrDeathScreen())

			if isDead or isVictory then
				FnBot.handleDeathAndPlayAgain(now, isVictory)
				task.wait(0.35)

			-- 2. Pause cleanly during Monster Evasion / Locker / Suiciding (capped at 18s; NEVER resets hard room cap infinitely!)
			elseif State.isAvoiding or State.isReturning or State.botSuiciding or (mc and mc.LockerState) or not (char and hrp) or now < (State.lopeeShieldUntil or 0) then
				State.botHoldPos = nil
				if (State.botDodgeStartedAt or 0) == 0 then State.botDodgeStartedAt = now end
				if (now - State.botDodgeStartedAt) < 18.0 then
					if (State.botRoomDodgeBonus or 0) < 25.0 then
						State.botRoomDodgeBonus = (State.botRoomDodgeBonus or 0) + 0.15
						State.botLastProgressAt = now
					end
				elseif State.isAvoiding then
					-- Force return from sky if stuck dodging > 18s
					returnFromSafeZone(State.avoidSavedCF or State.lastGroundedCF)
				end
				State.botStatus = State.isAvoiding and "Dodging Monster..." or ((mc and mc.LockerState) and "In Locker..." or "Waiting...")
				task.wait(0.15)

			-- 3. Optional Target Room Cashout Limit
			elseif (Config.botStopDoor or 0) > 0 and doorsNow >= Config.botStopDoor then
				if Config.botAutoSuicide then
					FnBot.performCleanSuicide("Target #" .. tostring(Config.botStopDoor))
				else
					State.botStatus = "Reached #" .. tostring(doorsNow)
					FnBot.setEnabled(false)
					notifyUser("AFK Bot", "Target room #" .. tostring(doorsNow) .. " reached!", "check", 4)
					return
				end

			else
				State.botDodgeStartedAt = 0
				-- 4. Dual-Clock Watchdog: Idle clock (resets on real loot pickup/unlock/room) + Hard Room Cap (prevents infinite room loops)
				local stuckTimeout = math.clamp(tonumber(Config.botStuckTimeout) or 50, 25, 180)
				local hardRoomCap = math.max(math.floor(stuckTimeout * 2.5), 95) + math.min(State.botRoomDodgeBonus or 0, 25)
				local idleFor = now - (State.botLastProgressAt or now)
				local roomFor = now - (State.botLastRoomAdvanceAt or now)
				local softAt = math.max(stuckTimeout - 10, math.floor(stuckTimeout * 0.65))
				if idleFor >= softAt and not State.botSoftUnstuckDone then
					State.botSoftUnstuckDone = true
					State.botStatus = "Soft Unstuck..."
					table.clear(State.lockCooldown)
					table.clear(State.botSkippedItems)
					local _, farmR, _, roomsU = FnBot.findFrontierDoor()
					if farmR then
						-- Try any Valve / Button / Lever in the stuck room (e.g. SteamLavaPipes / BigFan)
						for inst in pairs(InteractSet) do
							if inst and inst.Parent and getRoomAncestor(inst) == farmR then
								local it = tostring(inst:GetAttribute("InteractionType") or "")
								if it == "Button" or it == "Valve" or it == "Lever" or it == "TurretControls" then
									local vp = getInteractPart(inst)
									if vp then
										FnBot.setHoverHold(vp.Position + Vector3.new(0, 1.5, 0))
										FnBot.waitYield(0.14)
										FnLoot.fireAllPromptsIn(inst, nil, 0)
									end
								end
							end
						end
						FnBot.sweepLockedRoomForKeycard(farmR, roomsU)
					end
					-- Always give 8s after Soft Unstuck so the bot actually has time to open the door with the found key!
					State.botLastProgressAt = math.max(State.botLastProgressAt or 0, os.clock() - stuckTimeout + 8)
				elseif idleFor >= stuckTimeout or roomFor >= hardRoomCap then
					if Config.botAutoSuicide then
						local why = (idleFor >= stuckTimeout) and ("Idle " .. tostring(math.floor(idleFor)) .. "s") or ("Room Cap " .. tostring(math.floor(roomFor)) .. "s")
						FnBot.performCleanSuicide(why)
					else
						State.botLastProgressAt = now
						State.botLastRoomAdvanceAt = now
						State.botSoftUnstuckDone = false
					end
				else
					-- 5. Find TRUE Forward Frontier Door via Exit -> Enter Chain!
					local seqBeforeStep = State.roomSeqCounter or 0
					local nextDoor, farmRoom, enterRoom, roomsL = FnBot.findFrontierDoor()
					if nextDoor then
						State.botNoDoorSince = 0
						if not State.botSeenFrontierDoors[nextDoor] then
							State.botSeenFrontierDoors[nextDoor] = true
							State.botLastProgressAt = os.clock()
							State.botSoftUnstuckDone = false
						end
					end

					if doorsNow == 0 then
						local startRm = roomsL[1]
						if startRm and startRm.Name == "Start" then
							if not State.startShopSkipped then
								State.startShopSkipped = true
								local evF = FnSafe.getEventsFolder()
								if evF and evF:FindFirstChild("PreRoundShop") then
									pcall(function() evF.PreRoundShop:FireServer({ Items = {}, Batteries = 0 }) end)
								end
							end
							local sub = startRm:FindFirstChild("EntrySubmarine")
							local skipInt = sub and sub:FindFirstChild("SkipInteraction")
							local skipPr = skipInt and skipInt:FindFirstChildWhichIsA("ProximityPrompt", true)
							if skipInt and skipPr and skipPr.Enabled then
								State.botStatus = "Skipping Start..."
								local sp = getInteractPart(skipInt)
								if sp then FnBot.setHoverHold(sp.Position + Vector3.new(0, 1.5, 0)) end
								FnBot.waitYield(0.15)
								FnLoot.fireAllPromptsIn(skipInt, nil, 0)
								local sRem = sub:FindFirstChildWhichIsA("RemoteEvent", true)
								if sRem then pcall(function() sRem:FireServer() end) end
								FnBot.waitYield(0.35)
							end
						end
					end

					-- Wait for newly spawned room to finish replicating its drawers, research & keycards (prevents outrunning server!)
					if farmRoom and farmRoom.Parent then
						local minRoomAge = math.clamp(tonumber(Config.botRoomDelay) or 0.45, 0.15, 1.50)
						local spawnedAt = State.roomSpawnedAt[farmRoom] or 0
						local remain = minRoomAge - (os.clock() - spawnedAt)
						if remain > 0.02 then
							State.botStatus = "Loading Room..."
							FnBot.waitYield(remain)
						end
					end

					-- Active room list: ONLY current farmRoom (never leap back to old rooms behind us!)
					local activeRooms = {}
					if farmRoom and farmRoom.Parent then activeRooms[1] = farmRoom end

					-- 6. Solve any PipeBoardPuzzle in current room (max 2 attempts; NEVER resets watchdog on failure!)
					local puzFolder, puzCenter, puzNorm = FnBot.findUnsolvedPuzzleInRooms(activeRooms)
					if puzFolder and puzCenter then
						State.botStatus = "Solving Pipes..."
						State.botSuppressPassiveDoors = true
						FnBot.setHoverHold(puzCenter + puzNorm * 3.0)
						if FnBot.waitYield(0.18) then
							State.pipeBoardCooldown[puzFolder] = nil
							local solvedOk = FnLoot.solvePipeBoard(puzFolder, false)
							if not solvedOk then
								FnBot.setHoverHold(puzCenter - puzNorm * 3.0)
								if FnBot.waitYield(0.15) then
									State.pipeBoardCooldown[puzFolder] = nil
									solvedOk = FnLoot.solvePipeBoard(puzFolder, false)
								end
							end
							if solvedOk then
								State.botLastProgressAt = os.clock()
							else
								State.botPuzzleFails[puzFolder] = (State.botPuzzleFails[puzFolder] or 0) + 1
							end
						end
						State.botSuppressPassiveDoors = false
					else
						-- 7. Loot Phase: NEVER re-loot an already-passed room (botFarmedRooms); still grab keys if door is locked!
						State.botSuppressPassiveDoors = true
						local alreadyFarmed = (farmRoom ~= nil and State.botFarmedRooms[farmRoom] == true)
						local keyList, lootList = FnBot.gatherRoomTargets(activeRooms, alreadyFarmed, false)
						if #keyList > 0 then
							FnBot.collectListNearestFirst(keyList)
						end
						if not alreadyFarmed and #lootList > 0 then
							FnBot.collectListNearestFirst(lootList)
						end
						State.botSuppressPassiveDoors = false

						-- 8. Open Frontier Progression Door (supports single doors AND DoubleDoors — teleports to real Left/Right doorway, NEVER center!)
						if nextDoor and nextDoor.Parent then
							local allLocks = FnLoot.getAllDoorLocks(nextDoor)
							local locked = FnLoot.isDoorLocked(nextDoor)
							if locked then
								-- First try quick keycard/password scan in current + previous room
								local scan2 = {}
								for i = math.max(1, #roomsL - 2), #roomsL do
									scan2[#scan2 + 1] = roomsL[i]
								end
								local extraKeys = FnBot.gatherRoomTargets(scan2, true, true)
								if #extraKeys > 0 then
									FnBot.collectListNearestFirst(extraKeys)
								end
								-- Sort locks nearest-first and unlock actual lock part (works on both single & DoubleDoor locks!)
								local lockTargets = {}
								local _, hLock = getRoot()
								for _, lk in ipairs(allLocks) do
									local lm = lk:FindFirstChild("Main") or getInteractPart(lk)
									if lm then lockTargets[#lockTargets + 1] = { lk = lk, part = lm } end
								end
								if #lockTargets == 0 then
									local dPtsL = FnLoot.getDoorPoints(nextDoor)
									if dPtsL[1] then lockTargets[1] = { lk = nil, part = dPtsL[1].part } end
								end
								if hLock and #lockTargets > 1 then
									table.sort(lockTargets, function(a, b)
										return (hLock.Position - a.part.Position).Magnitude < (hLock.Position - b.part.Position).Magnitude
									end)
								end
								for _, lt in ipairs(lockTargets) do
									if not FnLoot.isDoorLocked(nextDoor) or FnLoot.isDoorOpened(nextDoor) or FnBot.getDoorsOpened() > doorsNow then break end
									State.botStatus = "Unlocking Door..."
									FnBot.setHoverHold(lt.part.Position + Vector3.new(0, 0.8, 0))
									if FnBot.waitYield(0.12) then
										local tU = os.clock()
										while (os.clock() - tU) < 1.15 do
											if not FnLoot.isDoorLocked(nextDoor) or FnLoot.isDoorOpened(nextDoor) or FnBot.getDoorsOpened() > doorsNow then break end
											local _, hNow = getRoot()
											if hNow then FnLoot.tryOpenDoorInstance(nextDoor, hNow.Position, 16) end
											if not FnBot.waitYield(0.14) then break end
										end
									end
								end
								-- STILL locked -> sweep room center & interior office doors so StreamingEnabled spawns any missing keycard!
								if FnLoot.isDoorLocked(nextDoor) and FnBot.getDoorsOpened() == doorsNow then
									FnBot.sweepLockedRoomForKeycard(farmRoom, roomsL)
								end
							end

							-- Open the unlocked door (tries each real doorway leaf nearest-first — NEVER hovers at DoubleDoor center!)
							if not FnLoot.isDoorLocked(nextDoor) and not FnLoot.isDoorOpened(nextDoor) and FnBot.getDoorsOpened() == doorsNow then
								local dPts = FnLoot.getDoorPoints(nextDoor)
								local _, hDoor = getRoot()
								if hDoor and #dPts > 1 then
									table.sort(dPts, function(a, b)
										return (hDoor.Position - a.pos).Magnitude < (hDoor.Position - b.pos).Magnitude
									end)
								end
								for _, pt in ipairs(dPts) do
									if FnLoot.isDoorOpened(nextDoor) or FnBot.getDoorsOpened() > doorsNow or (State.roomSeqCounter or 0) > seqBeforeStep then break end
									State.botStatus = "Door #" .. tostring(doorsNow + 1)
									FnBot.setHoverHold(pt.pos + Vector3.new(0, 1.2, 0))
									if FnBot.waitYield(0.10) then
										local tO = os.clock()
										local tryCap = (#dPts > 1) and 1.15 or 1.45
										while (os.clock() - tO) < tryCap do
											if FnLoot.isDoorOpened(nextDoor) or FnBot.getDoorsOpened() > doorsNow or (State.roomSeqCounter or 0) > seqBeforeStep then break end
											local _, hNow = getRoot()
											if hNow then
												FnLoot.tryOpenDoorInstance(nextDoor, hNow.Position, 16)
												FnLoot.fireDoorOpenActionsAt(nextDoor, hNow.Position, hNow, pt.model)
											end
											if not FnBot.waitYield(0.12) then break end
										end
									end
								end
							end

							-- If a locked door just unlocked, reset idle clock immediately!
							if locked and not FnLoot.isDoorLocked(nextDoor) then
								State.botLastProgressAt = os.clock()
							end
							-- ONLY mark door opened if it ACTUALLY opened (OpenValue==true) or DoorsOpened++ — NEVER on StreamingEnabled roomSeq ticks!
							local doorActuallyOpened = (FnBot.getDoorsOpened() > doorsNow) or FnLoot.isDoorOpened(nextDoor)
							if doorActuallyOpened then
								State.botOpenedDoors[nextDoor] = true
								if farmRoom then State.botFarmedRooms[farmRoom] = true end
								State.botLastDoors = math.max(State.botLastDoors or 0, FnBot.getDoorsOpened())
								State.botLastRoomSeq = State.roomSeqCounter or 0
								State.botLastProgressAt = os.clock()
								State.botLastRoomAdvanceAt = os.clock()
								State.botRoomDodgeBonus = 0
								State.botSoftUnstuckDone = false
								if enterRoom and enterRoom.Parent then
									local nodes = enterRoom:FindFirstChild("EntityNodes")
									local ent = nodes and nodes:FindFirstChild("Entrance")
									local entPos = ent and (ent.Position + Vector3.new(0, 3.0, 0))
										or (enterRoom:GetPivot().Position + Vector3.new(0, 3.0, 0))
									FnBot.setHoverHold(entPos)
									local evF = FnSafe.getEventsFolder()
									if evF and evF:FindFirstChild("ZoneChange") then
										pcall(function() evF.ZoneChange:FireServer(enterRoom) end)
									end
								end
								-- Wait for new room's drawers, research & keycard to spawn before scanning
								local roomWait = math.clamp(tonumber(Config.botRoomDelay) or 0.45, 0.20, 1.50)
								FnBot.waitYield(roomWait)
							else
								task.wait(0.15)
							end
						else
							-- Active Exit Probe: walk/hover to the far end of the NEWEST room so StreamingEnabled streams the door in!
							if (State.botNoDoorSince or 0) == 0 then State.botNoDoorSince = now end
							if (now - State.botNoDoorSince) >= 3.5 then
								table.clear(State.botOpenedDoors)
							end
							local tailRm = roomsL[#roomsL]
							if tailRm and tailRm.Parent then
								State.botStatus = "Approaching Exit..."
								local probePts = {}
								local nodes = tailRm:FindFirstChild("EntityNodes")
								if nodes then
									local exitN = nodes:FindFirstChild("Exit")
									if exitN and exitN:IsA("BasePart") then probePts[#probePts + 1] = exitN.Position end
									local numNodes = {}
									for _, nc in ipairs(nodes:GetChildren()) do
										local nn = tonumber(nc.Name)
										if nn and nc:IsA("BasePart") then numNodes[#numNodes + 1] = { n = nn, pos = nc.Position } end
									end
									table.sort(numNodes, function(a, b) return a.n > b.n end)
									if numNodes[1] then probePts[#probePts + 1] = numNodes[1].pos end
									local entN = nodes:FindFirstChild("Entrance")
									if entN and entN:IsA("BasePart") then probePts[#probePts + 1] = entN.Position end
								end
								local okP, cfP = pcall(function() return tailRm:GetPivot() end)
								if okP and typeof(cfP) == "CFrame" then probePts[#probePts + 1] = cfP.Position end
								if #probePts > 0 then
									State.botProbeIdx = ((State.botProbeIdx or 0) % #probePts) + 1
									FnBot.setHoverHold(probePts[State.botProbeIdx] + Vector3.new(0, 3.0, 0))
									local evF = FnSafe.getEventsFolder()
									if evF and evF:FindFirstChild("ZoneChange") then
										pcall(function() evF.ZoneChange:FireServer(tailRm) end)
									end
								end
								FnBot.waitYield(0.55)
							else
								State.botStatus = "Scanning Room..."
								task.wait(0.25)
							end
						end
					end
				end
			end
		end
		end)
		if not okTick then
			State.botSuppressPassiveDoors = false
			State.botStatus = "Bot Recovering..."
			if liveLog then liveLog("BOT_ERR: " .. tostring(errTick), "BOTERR|" .. tostring(errTick)) end
			task.wait(0.25)
		end
	end

	State.botSuppressPassiveDoors = false
	FnBot.setHoverHold(nil)
	State.botStatus = "OFF"
end

function FnBot.setEnabled(enabled)
	local want = enabled == true
	Config.afkBotEnabled = want
	State.botSession = (State.botSession or 0) + 1
	local mySess = State.botSession
	if want then
		State.botSuiciding = false
		State.botSuppressPassiveDoors = false
		table.clear(State.botFarmedRooms)
		table.clear(State.botSkippedItems)
		table.clear(State.botOpenedDoors)
		table.clear(State.botPuzzleFails)
		State.botStatus = "Starting..."
		-- Run setup + bot loop inside task.spawn so clicking the button NEVER freezes the UI!
		task.spawn(FnBot.runLoop, mySess)
		notifyUser("AFK Bot", T("bot_started"), "bot", 3)
	else
		State.botSuiciding = false
		State.botSuppressPassiveDoors = false
		FnBot.setHoverHold(nil)
		State.botStatus = "OFF"
		notifyUser("AFK Bot", T("bot_stopped"), "square", 2.5)
	end
end
-- === EVENT LISTENERS ===
if Events then
	if Events:FindFirstChild("DozerStare") then
		addConn(Events.DozerStare.OnClientEvent:Connect(function()
			if FnSafe.isAutoResistOn() then
				pcall(function() Events.DozerCrouchingCheck:FireServer() end)
				pcall(function() Events.DozerAttack:FireServer(true) end)
				local mc = resolveMainClient()
				if mc and mc.LocalFish then pcall(function() mc.LocalFish.Appear(false) end) end
			end
		end))
	end
	if Events:FindFirstChild("ParasiteMouseActivation") then
		addConn(Events.ParasiteMouseActivation.OnClientEvent:Connect(function()
			if FnSafe.isAutoResistOn() then
				pcall(function() Events.ParasiteShakeOff:FireServer() end)
				local mc = resolveMainClient()
				if mc and mc.LocalParasites then pcall(function() mc.LocalParasites.ShakeOffScreen() end) end
			end
		end))
	end
	if Events:FindFirstChild("Coagulate") then
		addConn(Events.Coagulate.OnClientEvent:Connect(function()
			if FnSafe.isAutoResistOn() then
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
		elseif fx == "A60StaticIndicator" then
			-- A60StaticIndicatorTrack passes the real entity instance; never blind-lift without distance!
			if Config.monsterAlert then
				notifyUser(T("alert_mon"), "A-60 Incoming!", "alert-triangle", 4.5)
			end
		elseif fx == "WitchingHour" and a1 == true and Config.monsterAlert then
			notifyUser(T("alert_mon"), "Witching Hour (3 AM)!", "alert-triangle", 4.5)
		elseif type(fx) == "string" and string.lower(fx):find("lopee", 1, true) then
			FnSafe.onLopeeTriggered("SpecialEffect:" .. fx)
		end
	end
	if Events:FindFirstChild("SpecialEffect") then addConn(Events.SpecialEffect.OnClientEvent:Connect(onSpecialFx)) end
	if Events:FindFirstChild("URSpecialEffects") then addConn(Events.URSpecialEffects.OnClientEvent:Connect(onSpecialFx)) end
	for _, evCh in ipairs(Events:GetChildren()) do
		if evCh:IsA("RemoteEvent") and string.lower(evCh.Name):find("lopee", 1, true) then
			addConn(evCh.OnClientEvent:Connect(function()
				FnSafe.onLopeeTriggered("Event:" .. evCh.Name)
			end))
		end
	end
	if Events:FindFirstChild("LocalEntityReplicate") then
		addConn(Events.LocalEntityReplicate.OnClientEvent:Connect(function(eType, eArg)
			local isEye = string.lower(tostring(eType or "")):find("eyefest", 1, true) ~= nil
			if isEye then
				if Config.noEyefestation then
					if typeof(eArg) == "Instance" then pcall(function() eArg:SetAttribute("StartDespawn", true) end) end
					task.defer(FnSafe.purgeEyefestationsNow, resolveMainClient(), true)
				end
				return
			end
			if typeof(eArg) == "Instance" then
				registerMonster(eArg, tostring(eType))
			elseif Config.monsterAlert then
				notifyUser(T("alert_mon"), tostring(eType), "alert-triangle", 4)
			end
		end))
	end
end

addConn(Workspace.ChildAdded:Connect(function(ch)
	if State.unloaded or not isInRun() or not ch then return end
	-- God Mode: instantly neutralize any Explosion knockback (mines, tripwires, etc.)!
	if Config.godMode and ch:IsA("Explosion") then
		pcall(function()
			ch.BlastPressure = 0
			ch.BlastRadius = 0
			ch.DestroyJointRadiusPercent = 0
		end)
		return
	end
	-- Detect Mr. Lopee model/effect spawn so bot NEVER yanks player back into void/old room after Lopee cutscene!
	if string.lower(ch.Name):find("lopee", 1, true) then
		task.defer(FnSafe.onLopeeTriggered, "WS:" .. ch.Name)
	end
	-- Instantly bypass NoGood (white punching guy) & SkinlessCorpse so you NEVER get punched or ragdolled!
	if string.lower(ch.Name):find("dweller", 1, true) and not string.lower(ch.Name):find("chunk", 1, true) then
		if FnSafe.isAutoResistOn() then task.defer(FnSafe.scareAndDisarmDweller, ch) end
	end
	if Config.noEyefestation and string.lower(ch.Name):find("eyefest", 1, true) then
		task.defer(function()
			pcall(function() if ch and ch.Parent then ch:SetAttribute("StartDespawn", true) ch:Destroy() end end)
			FnSafe.purgeEyefestationsNow(resolveMainClient(), false)
		end)
		return
	end
	if ch.Name == "NoGood" or string.lower(ch.Name):find("nogood", 1, true) then
		if Config.godMode or Config.enemyImmunity or Config.autoResist then
			task.defer(FnSafe.neutralizeNoGoodModel, ch)
		end
		return
	end
	if ch.Name == "SkinlessCorpse" or string.lower(ch.Name):find("skinless", 1, true) then
		if Config.godMode or Config.enemyImmunity then
			task.defer(function()
				pcall(function()
					for _, d in ipairs(ch:GetDescendants()) do
						if d:IsA("BasePart") then d.CanTouch = false end
					end
				end)
			end)
		end
		return
	end
	-- SYNCHRONOUS instant detection for fast Ridge / Endless rushers (RidgeAngler, RidgeBlitz, Harbinger, etc.!)
	if isRushingMonster(ch) then
		registerMonster(ch, "Rush")
		if Config.espEnabled and Config.espMonstersEnabled then
			task.defer(function() pcall(FnEsp.upsertEsp, ch, "Monster", ch.Name) end)
		end
		return
	end
	task.defer(function()
		if not ch or not ch.Parent then return end
		if ch.Name == "Root" and ch:FindFirstChild("HangerStab") then
			if Config.monsterAlert then
				notifyUser(T("alert_mon"), "Redeemer / Hanger Ghost", "alert-triangle", 4)
			end
			if FnSafe.isAutoResistOn() then
				task.wait(0.22)
				local rem = ch:FindFirstChild("RemoteEvent")
				if rem and ch.Parent then
					pcall(function() rem:FireServer("Fire") rem:FireServer("Death") end)
				end
			end
			return
		end
		if isRushingMonster(ch) then
			registerMonster(ch, "Rush")
		end
	end)
end))

-- SYNCHRONOUS ClientNodeMonster + GameplayFolder.Monsters listeners (ZERO frame delay on front-spawned Anglers!)
addConn(CollectionService:GetInstanceAddedSignal("ClientNodeMonster"):Connect(function(inst)
	if not State.unloaded then registerMonster(inst, "NodeMonster") end
end))
do
	local function watchMonsterContainer(cont)
		if not cont then return end
		addConn(cont.ChildAdded:Connect(function(ch)
			if State.unloaded then return end
			if isRushingMonster(ch) then
				registerMonster(ch, "Rush")
			elseif FnSafe.isAutoResistOn() and (string.lower(ch.Name):find("dweller", 1, true) or ch:FindFirstChild("DwellerModel")) then
				task.defer(FnSafe.scareAndDisarmDweller, ch)
			end
		end))
	end
	local gfInit = Workspace:FindFirstChild("GameplayFolder")
	if gfInit then
		watchMonsterContainer(gfInit)
		watchMonsterContainer(gfInit:FindFirstChild("Monsters"))
		addConn(gfInit.ChildAdded:Connect(function(ch)
			if not State.unloaded and ch.Name == "Monsters" then watchMonsterContainer(ch) end
		end))
	end
end

function FnAudio.isMonsterSoundInstance(d)
	if not d then return false end
	-- Ambience, DeathSFX, UI/PlayerGui (BlitzJumpscare), and Sebastian death cutscene are NEVER live monsters!
	if d:IsA("Sound") and d.SoundGroup then
		local sgLow = string.lower(d.SoundGroup.Name)
		if sgLow:find("death", 1, true) or sgLow:find("music", 1, true) or sgLow:find("ambien", 1, true) then
			return false
		end
	end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg and IsDescendantOf(d, pg) then return false end
	local ambPart = Workspace:FindFirstChild("AmbiencePart")
	if ambPart and IsDescendantOf(d, ambPart) then return false end
	local deathModel = Workspace:FindFirstChild("NewDeathCutsceneModel")
	if deathModel and IsDescendantOf(d, deathModel) then return false end
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local gfAmb = gf and gf:FindFirstChild("Ambience")
	if gfAmb and IsDescendantOf(d, gfAmb) then return false end
	-- Never mute active monsters in GameplayFolder.Monsters (Wall Dweller, etc.)
	local mons = gf and gf:FindFirstChild("Monsters")
	if mons and IsDescendantOf(d, mons) then return true end
	-- Never mute top-level Workspace rushing monsters (Angler, Blitz, Pinkie, Froger, Chainsmoker, Pandemonium, A-60, etc.)
	local cur = d.Parent
	while cur and cur ~= Workspace do
		if cur.Parent == Workspace and isRushingMonster(cur) then
			return true
		end
		cur = cur.Parent
	end
	local sName = d.Name
	local pName = d.Parent and d.Parent.Name or ""
	local lowCombined = string.lower(sName .. " " .. pName)
	return FnAudio.isMonsterAlertSoundName(lowCombined)
end

function FnAudio.isMusicOrAmbienceSound(snd)
	if not (snd and snd:IsA("Sound")) then return false end
	local ambPart = Workspace:FindFirstChild("AmbiencePart")
	if ambPart and IsDescendantOf(snd, ambPart) then return true end
	if snd.SoundGroup then
		local gLow = string.lower(snd.SoundGroup.Name)
		if gLow:find("music", 1, true) or gLow:find("ambien", 1, true) then return true end
	end
	local sLow = string.lower(snd.Name)
	local pName = snd.Parent and snd.Parent.Name or ""
	local pLow = string.lower(pName)
	if pName == "Ambience" or pName == "AmbiencePart" or pName == "FinaleSong" or pName == "MusicPlayer" then return true end
	return sLow:find("music", 1, true) ~= nil or sLow:find("ambien", 1, true) ~= nil
		or sLow:find("searchlights", 1, true) ~= nil or sLow:find("r100", 1, true) ~= nil
		or sLow:find("finale", 1, true) ~= nil or sLow:find("_ost", 1, true) ~= nil or sLow == "ost"
		or sLow:find("song", 1, true) ~= nil or sLow:find("theme", 1, true) ~= nil
		or sLow:find("loop", 1, true) ~= nil or sLow:find("cinematic", 1, true) ~= nil
		or sLow:find("soundtrack", 1, true) ~= nil or sLow:find("elevator", 1, true) ~= nil
		or sLow:find("fungi", 1, true) ~= nil or sLow:find("neonbuzz", 1, true) ~= nil
		or sLow:find("waterleak", 1, true) ~= nil or sLow:find("watersplat", 1, true) ~= nil
		or sLow:find("riversounds", 1, true) ~= nil or sLow:find("ind og ud", 1, true) ~= nil
		or sLow:find("sewerprocessor", 1, true) ~= nil or sLow:find("sewers", 1, true) ~= nil
		or sLow:find("outskirts", 1, true) ~= nil or sLow:find("electricity", 1, true) ~= nil
		or sLow:find("steam", 1, true) ~= nil or sLow:find("drainage", 1, true) ~= nil
		or sLow:find("conveyor", 1, true) ~= nil or sLow:find("radiostatic", 1, true) ~= nil
		or sLow:find("tubes", 1, true) ~= nil or sLow:find("fan", 1, true) ~= nil
		or pLow:find("music", 1, true) ~= nil or pLow:find("ambien", 1, true) ~= nil
		or sLow:find("abominationbuildup", 1, true) ~= nil or sLow:find("abominationmusic", 1, true) ~= nil or sLow:find("abominationfadeout", 1, true) ~= nil
		or pLow:find("fungi", 1, true) ~= nil or pLow:find("waterfall", 1, true) ~= nil
		or sLow:find("deatharea", 1, true) ~= nil or sLow:find("countdown", 1, true) ~= nil
end

function FnAudio.shouldSilenceSound(d)
	if State.unloaded or not isInRun() or not (d and d:IsA("Sound")) then return false end
	if d.Name == "CsPressureAlertSnd" then return false end
	if FnAudio.isMonsterSoundInstance(d) then return false end

	if Config.muteAllNoMonsters then
		return true
	end
	local sName = d.Name
	local pName = d.Parent and d.Parent.Name or ""
	local lowCombined = string.lower(sName .. " " .. pName)

	if Config.muteMusic and FnAudio.isMusicOrAmbienceSound(d) then
		return true
	end
	if (Config.muteImagSfx or Config.noImaginary) then
		if pName == "FriendPart" or sName == "SoundTrigger" or lowCombined:find("imaginary", 1, true) or lowCombined:find("friend", 1, true) then
			return true
		end
	end
	if Config.muteLootSfx then
		if os.clock() < State.suppressPickupSfxUntil or FnAudio.isLootPickupSoundName(sName) or FnAudio.isLootPickupSoundName(pName) then
			return true
		end
	end
	return false
end

function FnAudio.setSoundSilenced(snd, silence)
	if not (snd and (snd:IsA("Sound") or snd:IsA("SoundGroup"))) then return end
	if silence then
		if State.origSoundVol[snd] == nil and snd.Volume > 0 then
			State.origSoundVol[snd] = snd.Volume
		end
		if snd.Volume ~= 0 then
			snd.Volume = 0
		end
	elseif State.origSoundVol[snd] ~= nil then
		snd.Volume = State.origSoundVol[snd]
		State.origSoundVol[snd] = nil
	end
end

local knownSoundGroups = setmetatable({}, { __mode = "k" })
-- WEAK-KEYED Volume locks: auto-GC'd when rooms/sounds are destroyed (ZERO memory leak, ZERO FPS drop, INSTANT silence!)
local soundVolLocks = setmetatable({}, { __mode = "k" })

function FnAudio.syncSoundGroup(sg)
	if not (sg and sg:IsA("SoundGroup")) then return end
	knownSoundGroups[sg] = true
	local low = string.lower(sg.Name)
	local isMon = low:find("monster", 1, true) or low:find("entity", 1, true) or low:find("threat", 1, true)
	local isMus = low:find("music", 1, true) or low:find("ambien", 1, true) or low == "ost" or low:find("bgm", 1, true)
	local isDeath = low:find("death", 1, true) ~= nil
	local wantMute = isInRun() and (((Config.muteMusic or Config.muteAllNoMonsters) and isMus or (Config.muteAllNoMonsters and isDeath)) and not isMon)
	FnAudio.setSoundSilenced(sg, wantMute)
end

function FnAudio.applySilenceToSound(snd)
	if not (snd and snd:IsA("Sound")) then return end
	if snd.Name == "CsPressureAlertSnd" then return end
	if snd.SoundGroup then FnAudio.syncSoundGroup(snd.SoundGroup) end
	if FnAudio.isMonsterSoundInstance(snd) then
		State.mutedLocalSounds[snd] = nil
		if Config.monsterAudioBoost then
			MonAudio.boostSound(snd)
		end
		return
	end
	local want = FnAudio.shouldSilenceSound(snd)
	if want then
		State.mutedLocalSounds[snd] = true
		FnAudio.setSoundSilenced(snd, true)
		if not soundVolLocks[snd] then
			local c
			c = snd:GetPropertyChangedSignal("Volume"):Connect(function()
				if State.unloaded then
					if c then c:Disconnect() end
					soundVolLocks[snd] = nil
					return
				end
				if snd.Volume > 0 and FnAudio.shouldSilenceSound(snd) then
					if State.origSoundVol[snd] == nil then State.origSoundVol[snd] = snd.Volume end
					snd.Volume = 0
				end
			end)
			soundVolLocks[snd] = c
		end
		if not State.soundPlayLocks[snd] then
			local cp
			cp = snd.Played:Connect(function()
				if State.unloaded then
					if cp then cp:Disconnect() end
					State.soundPlayLocks[snd] = nil
					return
				end
				if FnAudio.shouldSilenceSound(snd) then
					if State.origSoundVol[snd] == nil and snd.Volume > 0 then State.origSoundVol[snd] = snd.Volume end
					snd.Volume = 0
				end
			end)
			State.soundPlayLocks[snd] = cp
		end
	else
		State.mutedLocalSounds[snd] = nil
		if State.origSoundVol[snd] ~= nil then
			FnAudio.setSoundSilenced(snd, false)
		end
	end
end

function FnAudio.applySoundGroupVolumes()
	local sgRoots = { SoundService, ReplicatedStorage }
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then sgRoots[#sgRoots + 1] = pg end
	for _, root in ipairs(sgRoots) do
		for _, ch in ipairs(root:GetDescendants()) do
			if ch:IsA("SoundGroup") then
				FnAudio.syncSoundGroup(ch)
			elseif root == SoundService and ch:IsA("Sound") then
				FnAudio.applySilenceToSound(ch)
			end
		end
	end
	for sg in pairs(knownSoundGroups) do
		if sg and sg.Parent then FnAudio.syncSoundGroup(sg) end
	end
end

function FnAudio.anyAudioMuteEnabled()
	if not isInRun() then return false end
	return Config.muteMusic or Config.muteLootSfx or Config.muteImagSfx or Config.muteAllNoMonsters or Config.noImaginary
end

local audioSweepRunning = false
function FnAudio.sweepAndMuteAllSounds()
	FnAudio.applySoundGroupVolumes()
	if not FnAudio.anyAudioMuteEnabled() then
		for snd in pairs(State.origSoundVol) do
			if snd and snd.Parent then
				FnAudio.setSoundSilenced(snd, false)
			else
				State.origSoundVol[snd] = nil
			end
		end
		return
	end
	if audioSweepRunning then return end
	audioSweepRunning = true
	task.spawn(function()
		pcall(function()
			local gf = Workspace:FindFirstChild("GameplayFolder")
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local mainClientMod = pg and pg:FindFirstChild("Main") and pg.Main:FindFirstChild("Client") and pg.Main.Client:FindFirstChild("MainClient")
			local currencyMod = mainClientMod and mainClientMod:FindFirstChild("Currency")
			local adminProps = pg and pg:FindFirstChild("_ReplicatedPropsAdminPanel")
			-- Scan Currency & AdminPanel FIRST so they are ALWAYS muted immediately!
			local mainGuiObj = pg and pg:FindFirstChild("Main")
			local fastContainers = {}
			local function addCont(x) if x then fastContainers[#fastContainers + 1] = x end end
			addCont(currencyMod)
			addCont(mainGuiObj)
			addCont(adminProps)
			addCont(pg and pg:FindFirstChild("Pixel"))
			addCont(Workspace:FindFirstChild("AddTempStuffHere"))
			addCont(Workspace:FindFirstChild("AmbiencePart"))
			addCont(Workspace:FindFirstChild("FriendPart"))
			addCont(Workspace:FindFirstChild("FinaleSong"))
			addCont(Workspace:FindFirstChild("Elevator"))
			addCont(gf and gf:FindFirstChild("Ambience"))
			addCont(gf and gf:FindFirstChild("DroppedItems"))
			addCont(Workspace.CurrentCamera)
			addCont(ReplicatedStorage)
			local checked = 0
			for _, cont in ipairs(fastContainers) do
				if State.unloaded then return end
				if cont and cont.Parent then
					for _, d in ipairs(cont:GetDescendants()) do
						if d:IsA("Sound") then FnAudio.applySilenceToSound(d) end
						checked = checked + 1
						if checked % 120 == 0 then task.wait() end
					end
				end
			end
			for _, ch in ipairs(Workspace:GetChildren()) do
				if ch:IsA("Sound") then FnAudio.applySilenceToSound(ch) end
			end
			local rooms = gf and gf:FindFirstChild("Rooms")
			if rooms then
				for _, rm in ipairs(rooms:GetChildren()) do
					if State.unloaded or not FnAudio.anyAudioMuteEnabled() then return end
					if rm and rm.Parent then
						for _, d in ipairs(rm:GetDescendants()) do
							if State.unloaded or not rm.Parent then break end
							if d:IsA("Sound") then FnAudio.applySilenceToSound(d) end
							checked = checked + 1
							if checked % 100 == 0 then task.wait() end
						end
					end
				end
			end
			for snd in pairs(State.origSoundVol) do
				if snd and snd.Parent then
					if snd:IsA("Sound") and not FnAudio.shouldSilenceSound(snd) then
						FnAudio.setSoundSilenced(snd, false)
					end
				else
					State.origSoundVol[snd] = nil
				end
			end
		end)
		audioSweepRunning = false
	end)
end

function FnAudio.watchAudioContainer(cont)
	if not cont then return end
	for _, d in ipairs(cont:GetDescendants()) do
		if d:IsA("Sound") then FnAudio.applySilenceToSound(d) end
	end
	addConn(cont.DescendantAdded:Connect(function(d)
		if not State.unloaded and FnAudio.anyAudioMuteEnabled() and d:IsA("Sound") then
			FnAudio.applySilenceToSound(d)
		end
	end))
end

-- Instant lightweight watchers on exact audio sources (ZERO PlayerGui/Workspace global DescendantAdded, ZERO leaks!)
addConn(Workspace.ChildAdded:Connect(function(ch)
	if State.unloaded then return end
	if ch:IsA("Sound") then
		if FnAudio.isMonsterSoundInstance(ch) then
			if Config.monsterAudioBoost then MonAudio.boostSound(ch) end
			return
		end
		if not FnAudio.anyAudioMuteEnabled() then return end
		FnAudio.applySilenceToSound(ch)
		-- Only attach child watcher for nested music containers like r100Intro (auto-cleans via weak soundVolLocks, no leak!)
		if string.lower(ch.Name):find("r100", 1, true) then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("Sound") then FnAudio.applySilenceToSound(d) end
			end
			local c
			c = ch.DescendantAdded:Connect(function(d)
				if State.unloaded or not ch.Parent then
					if c then c:Disconnect() end
					return
				end
				if FnAudio.anyAudioMuteEnabled() and d:IsA("Sound") then FnAudio.applySilenceToSound(d) end
			end)
		end
	elseif ch.Name == "AddTempStuffHere" or ch.Name == "FriendPart" or ch.Name == "AmbiencePart" or ch.Name == "FinaleSong" or ch.Name == "Elevator" then
		FnAudio.watchAudioContainer(ch)
	end
end))

for _, cname in ipairs({ "AddTempStuffHere", "FriendPart", "AmbiencePart", "FinaleSong", "Elevator" }) do
	local existing = Workspace:FindFirstChild(cname)
	if existing then FnAudio.watchAudioContainer(existing) end
end
if Workspace.CurrentCamera then FnAudio.watchAudioContainer(Workspace.CurrentCamera) end
FnAudio.watchAudioContainer(ReplicatedStorage)
do
	local gf = Workspace:FindFirstChild("GameplayFolder")
	local amb = gf and gf:FindFirstChild("Ambience")
	if amb then FnAudio.watchAudioContainer(amb) end
	local dropped = gf and gf:FindFirstChild("DroppedItems")
	if dropped then FnAudio.watchAudioContainer(dropped) end
	local rooms = gf and gf:FindFirstChild("Rooms")
	if rooms then
		-- Single listener catches room audio AND instantly disarms EVERY WaterPuddle / puddle / Landmine / Handy exit trigger!
		addConn(rooms.DescendantAdded:Connect(function(d)
			if State.unloaded then return end
			if d:IsA("Sound") then
				if FnAudio.anyAudioMuteEnabled() then FnAudio.applySilenceToSound(d) end

			elseif Config.noEyefestation and string.lower(d.Name):find("eyefest", 1, true) then
				task.defer(function()
					pcall(function()
						if d and d.Parent then
							d:SetAttribute("StartDespawn", true)
							if d:IsA("Model") then d:Destroy() end
						end
					end)
					FnSafe.purgeEyefestationsNow(resolveMainClient(), false)
				end)
			elseif (Config.godMode or Config.enemyImmunity) then
				if d:IsA("Explosion") then
					pcall(function() d.BlastPressure = 0 d.BlastRadius = 0 d.DestroyJointRadiusPercent = 0 end)
				else
					local nl = string.lower(d.Name)
					if nl == "waterpuddle" or nl == "puddle" or nl == "divine" or nl:find("landmine", 1, true)
						or nl:find("tripmine", 1, true) or nl:find("tripwire", 1, true) or nl:find("subspace", 1, true)
						or nl:find("damagepart", 1, true) or nl:find("explosiv", 1, true) then
						task.defer(FnSafe.disarmHazardInstance, d)
					elseif d:IsA("TouchTransmitter") and d.Parent then
						local p = d.Parent
						local comb = string.lower(p.Name .. " " .. (p.Parent and p.Parent.Name or ""))
						if comb:find("puddle", 1, true) or comb:find("landmine", 1, true) or comb:find("tripmine", 1, true)
							or comb:find("tripwire", 1, true) or comb:find("subspace", 1, true) or comb:find("damagepart", 1, true)
							or comb:find("divine", 1, true) or comb:find("explosiv", 1, true) then
							task.defer(function() pcall(function() if d and d.Parent then d:Destroy() end end) end)
							if p:IsA("BasePart") then pcall(function() p.CanTouch = false end) end
						end
					end
				end
			end
		end))
	end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		local mainGui = pg:FindFirstChild("Main")
		if mainGui then FnAudio.watchAudioContainer(mainGui) end
		local adminProps = pg:FindFirstChild("_ReplicatedPropsAdminPanel")
		if adminProps then FnAudio.watchAudioContainer(adminProps) end
		local pixelGui = pg:FindFirstChild("Pixel")
		if pixelGui then FnAudio.watchAudioContainer(pixelGui) end
		addConn(pg.ChildAdded:Connect(function(ch)
			if not State.unloaded and ch.Name ~= GUI_NAME and ch.Name ~= "CsPressureCursorUnlocker" then
				FnAudio.watchAudioContainer(ch)
				if ch.Name == "Main" then
					task.delay(0.35, function()
						if not State.unloaded then FnSafe.reapplyAfterRespawn(localPlayer and localPlayer.Character) end
					end)
				end
			end
		end))
	end
end

-- (MainClient.GenerateSound hook is now managed per-instance inside onMainClientResolved for respawn/revive safety)

function FnAudio.hookCharacterSounds(charModel)
	if not charModel then return end
	if Config.bypassRestlessDreams and isInRun() then
		task.defer(FnSafe.sweepCharFogNow, charModel)
	end
	addConn(charModel.DescendantAdded:Connect(function(d)
		if State.unloaded then return end
		if FnAudio.anyAudioMuteEnabled() and d:IsA("Sound") then
			FnAudio.applySilenceToSound(d)
		elseif Config.bypassRestlessDreams and isInRun() and FnSafe.isCharFogObj(d) then
			FnSafe.suppressRestlessObj(d, true)
		end
	end))
	addConn(charModel.ChildAdded:Connect(function(ch)
		if State.unloaded then return end
		if ch:IsA("Model") or ch:IsA("Tool") then
			if FnSafe.isSyringeName(ch.Name) and Config.painlessSyringe then
				State.painlessUntil = os.clock() + 3.0
			end
			if (FnSafe.isMedkitName(ch.Name) or FnSafe.isSyringeName(ch.Name)) and Config.instantMedSyringe then
				task.defer(FnSafe.boostConsumableAnimationsNow, ch)
			end
		end
	end))
end
function FnSafe.reapplyAfterRespawn(newChar)
	if State.unloaded then return end
	-- Clear stale per-character physics / avoidance state
	table.clear(State.savedCollide)
	State.isAvoiding = false
	State.isReturning = false
	State.avoidSavedCF = nil
	State.normalCamType = nil
	State.thirdPersonWasOn = false
	if State.safePad and State.safePad.Parent then pcall(function() State.safePad:Destroy() end) end
	State.safePad = nil
	if State.flyBV and State.flyBV.Parent then pcall(function() State.flyBV:Destroy() end) end
	if State.flyBG and State.flyBG.Parent then pcall(function() State.flyBG:Destroy() end) end
	State.flyBV, State.flyBG = nil, nil
	State.flyPos = nil

	if newChar then FnAudio.hookCharacterSounds(newChar) end

	-- Re-resolve MainClient (catches recreated PlayerGui.Main after revive/respawn/Chainsmoker!) & re-apply active toggles
	local function applyNow()
		if State.unloaded then return end
		State.isRunActive = isInRun()
		if not State.isRunActive then
			FnEsp.scanLobbyKeychains(true)
			FnEsp.scanAndRefreshEsp()
			return
		end
		resolveMainClient(true)
		FnSafe.setGodMode(Config.godMode)
		FnSafe.setEnemyImmunity(Config.enemyImmunity)
		FnSafe.setNoEyefestation(Config.noEyefestation)
		FnSafe.setNoSearchlights(Config.noSearchlights)
		FnSafe.setInfOxygen(Config.infOxygen)
		FnSafe.setInstantPrompts(Config.instantPrompts)
		FnSafe.setFullbright(Config.fullbright)
		FnSafe.setBypassHotPotato(Config.bypassHotPotato)
		FnSafe.setBypassRestlessDreams(Config.bypassRestlessDreams)
		FnSafe.setThirdPerson(Config.thirdPerson)
		FnAudio.sweepAndMuteAllSounds()
		FnLoot.enforceHardBlacklistOnWorkspace()
	end
	task.defer(applyNow)
	task.delay(0.8, applyNow)
end

if localPlayer and localPlayer.Character then FnAudio.hookCharacterSounds(localPlayer.Character) end
if localPlayer then addConn(localPlayer.CharacterAdded:Connect(FnSafe.reapplyAfterRespawn)) end
if Events then
	for _, evName in ipairs({ "Respawn", "ReviveStatus", "PositionAfterReviveArea" }) do
		local ev = Events:FindFirstChild(evName)
		if ev and ev:IsA("RemoteEvent") then
			addConn(ev.OnClientEvent:Connect(function()
				if not State.unloaded then
					task.delay(0.4, function() FnSafe.reapplyAfterRespawn(localPlayer and localPlayer.Character) end)
				end
			end))
		end
	end
end

addConn(SoundService.DescendantAdded:Connect(function(d)
	if State.unloaded or not FnAudio.anyAudioMuteEnabled() then return end
	if d:IsA("Sound") then
		FnAudio.applySilenceToSound(d)
	elseif d:IsA("SoundGroup") then
		FnAudio.applySoundGroupVolumes()
	end
end))

addConn(ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
	if State.unloaded or plr ~= localPlayer then return end
	if Config.muteLootSfx or Config.muteAllNoMonsters then
		local target = prompt.Parent and (prompt.Parent:FindFirstAncestorOfClass("Model") or prompt.Parent)
		local it = target and target:GetAttribute("InteractionType")
		if it == "CurrencyBase" or it == "ItemBase" or it == "Battery" or it == "NeoStykPickup"
			or it == "KeyCard" or it == "InnerKeyCard" or it == "PasswordPaper" or it == "Document"
			or it == "OxygenTank" or it == "DwellerPickup" or it == "SmallCrate" or it == "WoodenChest" or it == "HealthCrate" then
			State.suppressPickupSfxUntil = os.clock() + 0.65
		end
	end
end))

-- === FAST QTE, NATIVE CROUCH SPEED (CrouchWalkSpeed), CANDLEBEARER FREEZE & FULLBRIGHT ===
function FnSafe.isPlayerCrouching(mc)
	local cObj = localPlayer and localPlayer:FindFirstChild("Crouching")
	if cObj and cObj:IsA("BoolValue") and cObj.Value == true then return true end
	if localPlayer and localPlayer:GetAttribute("IsCrouching") == true then return true end
	if mc and mc.Crouching then
		if typeof(mc.Crouching) == "Instance" and mc.Crouching:IsA("BoolValue") and mc.Crouching.Value == true then return true end
		if mc.Crouching == true then return true end
	end
	return false
end

function FnSafe.isInFirewallSequence(mc)
	local fw = Workspace:FindFirstChild("Firewall")
	if fw and (fw:GetAttribute("FireOn") == true or (tonumber(fw:GetAttribute("Speed")) or 0) > 0) then
		return true
	end
	if mc and mc.Zones and mc.Zones.CurrentRoom then
		if string.lower(tostring(mc.Zones.CurrentRoom)):find("firewall", 1, true) then
			return true
		end
	end
	local char = localPlayer and localPlayer.Character
	if char then
		if char:FindFirstChild("JetSuit") or char:GetAttribute("JetSuit") == true or char:GetAttribute("FirewallSuit") == true then
			return true
		end
	end
	if localPlayer and (localPlayer:GetAttribute("JetSuit") == true or localPlayer:GetAttribute("InFirewall") == true) then
		return true
	end
	return false
end

-- Rock-solid Abomination / HydroGlide Detector (covers intro mount window, case-insensitive Glider, NEVER sticks true after chase ends!)
function FnSafe.isInAbominationChase(mc)
	if os.clock() < (State.abomEventUntil or 0) then
		return true
	end
	local char = localPlayer and localPlayer.Character
	if char then
		if char:FindFirstChild("Glider") then return true end
		for _, ch in ipairs(char:GetChildren()) do
			if string.lower(ch.Name):find("glider", 1, true) then
				return true
			end
		end
	end
	if Workspace:FindFirstChild("Abomination") ~= nil then return true end
	if not mc then return false end
	if type(mc.Swimming) == "table" then
		if mc.Swimming.Glider == true or mc.Swimming.GliderActive == true or mc.Swimming.OverWriteGliderPhysics == true then
			return true
		end
	end
	if type(mc.ChaseLocal) == "table" then
		if mc.ChaseLocal.Active == true or mc.ChaseLocal.Playing == true or mc.ChaseLocal.InChase == true then
			return true
		end
		local mon = mc.ChaseLocal.Monster
		if typeof(mon) == "Instance" and IsDescendantOf(mon, Workspace) then
			return true
		end
	end
	local rm = mc.Zones and mc.Zones.CurrentRoom
	if rm then
		if typeof(rm) == "Instance" and rm:FindFirstAncestor("ChaseRooms") then
			return true
		end
		local rLow = string.lower(tostring(rm))
		if rLow:find("abom", 1, true) or rLow:find("chase", 1, true) or rLow:find("glider", 1, true) then
			return true
		end
	end
	return false
end

-- Anti-Void pause during ANY active swimming, Abomination, Firewall, or game teleports (NEVER fires inside flooded rooms!)
function FnSafe.isInBossOrChaseSequence(mc)
	if not mc then return false end
	if mc.IsTeleporting == true then return true end
	if os.clock() < State.endingCutsceneUntil then return true end
	if FnSafe.isInAbominationChase(mc) or FnSafe.isInFirewallSequence(mc) then return true end
	if type(mc.Swimming) == "table" then
		if mc.Swimming.State == true or mc.Swimming.CameraUnderWater == true then
			return true
		end
	end
	local rm = mc.Zones and mc.Zones.CurrentRoom
	if rm then
		local rLow = string.lower(tostring(rm))
		if rLow:find("flooded", 1, true) or rLow:find("swim", 1, true) or rLow:find("airlock", 1, true) then
			return true
		end
	end
	return false
end

-- === BOSS INTRO CUTSCENE SKIPPER (PRESERVES PRESSURE'S NATIVE SCRIPTABLE FIRST-PERSON CAMERA!) ===
-- Mr. Lopee Post-Cutscene Shield: stops botHoldPos/Fly from yanking player back into void/old room & syncs player into latest live room!
function FnSafe.onLopeeTriggered(srcTag)
	if State.unloaded or State.botSuiciding then return end
	local now = os.clock()
	State.lopeeShieldUntil = math.max(State.lopeeShieldUntil or 0, now + 5.0)
	State.botHoldPos = nil
	if State.botBV and State.botBV.Parent then pcall(function() State.botBV:Destroy() end) State.botBV = nil end
	if State.isAvoiding then
		State.isAvoiding = false
		State.avoidSavedCF = nil
		if State.safePad and State.safePad.Parent then pcall(function() State.safePad:Destroy() end) State.safePad = nil end
	end
	if (now - (State.lopeeLastRecoveryAt or 0)) < 1.5 then return end
	State.lopeeLastRecoveryAt = now
	task.spawn(function()
		-- Wait for Lopee cutscene teleport, then anchor player safely in the NEWEST live room + send ZoneChange & SyncedPivot!
		for _, delayS in ipairs({ 0.35, 1.4, 2.8 }) do
			task.wait(delayS)
			if State.unloaded or State.botSuiciding then return end
			local charL, hrpL, humL = getRoot()
			local mcL = resolveMainClient()
			if not (charL and hrpL) or FnSafe.isEffectivelyDead(mcL) then return end
			local gfL = Workspace:FindFirstChild("GameplayFolder")
			local roomsL = gfL and gfL:FindFirstChild("Rooms")
			local _, _, latestRm, allR = FnBot.findFrontierDoor()
			local targetRm = (latestRm and latestRm.Parent) and latestRm or (allR and allR[#allR])
			if not targetRm and roomsL then
				local chs = roomsL:GetChildren()
				targetRm = chs[#chs]
			end
			-- Only reposition if player is falling/in void/far from latest room (keeps normal safe Lopee teleport intact!)
			if targetRm and targetRm.Parent then
				local nodes = targetRm:FindFirstChild("EntityNodes")
				local ent = nodes and nodes:FindFirstChild("Entrance")
				local safeCF = ent and (ent.CFrame + Vector3.new(0, 3.5, 0)) or (targetRm:GetPivot() + Vector3.new(0, 4.0, 0))
				local distToLatest = (hrpL.Position - safeCF.Position).Magnitude
				local killPlane = (Workspace.FallenPartsDestroyHeight or -500) + 120
				if hrpL.Position.Y < killPlane or distToLatest > 160 then
					hrpL.Anchored = false
					hrpL.AssemblyLinearVelocity = Vector3.zero
					hrpL.AssemblyAngularVelocity = Vector3.zero
					charL:PivotTo(safeCF)
					hrpL.CFrame = safeCF
					State.flyPos = safeCF.Position
					local evF = FnSafe.getEventsFolder()
					if evF and evF:FindFirstChild("ZoneChange") then pcall(function() evF.ZoneChange:FireServer(targetRm) end) end
					if evF and evF:FindFirstChild("SyncedPivot") then pcall(function() evF.SyncedPivot:InvokeServer(safeCF) end) end
				elseif Config.flyEnabled then
					State.flyPos = hrpL.Position
				end
				if humL and humL.Health > 0 and Config.godMode then
					pcall(function() CollectionService:AddTag(localPlayer, "GodMode") end)
				end
			end
		end
	end)
end

function FnSafe.skipBossCutsceneNow(silent)
	local mc = resolveMainClient()
	local char, hrp, hum = getRoot()
	if FnSafe.isEffectivelyDead(mc) or (mc and mc.LockerState) then return end
	if os.clock() < State.endingCutsceneUntil then return end

	-- Skip Entry Submarine / Start Gate countdown (works for BOTH Workspace.EntrySubmarine and Rooms.Start.EntrySubmarine!)
	local gfS = Workspace:FindFirstChild("GameplayFolder")
	local startRm = gfS and gfS:FindFirstChild("Rooms") and gfS.Rooms:FindFirstChild("Start")
	local sub = (startRm and startRm:FindFirstChild("EntrySubmarine")) or Workspace:FindFirstChild("EntrySubmarine")
	if sub then
		local skipInt = sub:FindFirstChild("SkipInteraction")
		if skipInt then FnLoot.fireAllPromptsIn(skipInt, skipInt, 1.5) end
		local subRem = sub:FindFirstChildWhichIsA("RemoteEvent", true)
		if subRem then pcall(function() subRem:FireServer() end) end
		if Events then
			if Events:FindFirstChild("SkipSubmarine") then pcall(function() Events.SkipSubmarine:FireServer() end) end
			if Events:FindFirstChild("SkipSubReq") then pcall(function() Events.SkipSubReq:FireServer() end) end
		end
	end

	-- Clear cutscene lock WITHOUT ever changing Workspace.CurrentCamera.CameraType away from Scriptable!
	if localPlayer and localPlayer:GetAttribute("IsInCutscene") then
		pcall(function() localPlayer:SetAttribute("IsInCutscene", nil) end)
	end
	local cam = Workspace.CurrentCamera
	if cam and cam.CameraType ~= Enum.CameraType.Scriptable and isInRun() then
		pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
	end
	if mc and type(mc.CameraModule) == "table" then
		pcall(function()
			mc.CameraModule.CanControl = true
			mc.CameraModule.LockTween = false
			mc.CameraModule.ForceLookX = 0
			mc.CameraModule.ForceLookY = 0
			if State.normalCamType ~= nil and mc.CameraModule.CameraType ~= State.normalCamType then
				mc.CameraModule.CameraType = State.normalCamType
			end
		end)
	end
	if hrp and hrp.Anchored and not State.isAvoiding and os.clock() >= (State.lopeeShieldUntil or 0) then
		pcall(function() hrp.Anchored = false end)
	end
	if hum and hum.Health > 0 then
		if hum.WalkSpeed == 0 and not Config.flyEnabled then
			pcall(function() hum.WalkSpeed = Config.walkSpeedBoost and Config.walkSpeedVal or 16 end)
		end
		local anim = hum:FindFirstChildOfClass("Animator")
		if anim then
			for _, tr in ipairs(anim:GetPlayingAnimationTracks()) do
				local low = string.lower(tostring(tr.Name or ""))
				if low:find("cutscene", 1, true) or low:find("intro", 1, true) then
					pcall(function() tr:AdjustSpeed(10) end)
				end
			end
		end
	end
	if not silent then
		notifyUser("Cutscene Skip", "OK", "fast-forward", 2)
	end
end

-- === REAL THIRD-PERSON CAMERA (SMOOTH MOUSE ROTATION + VISIBLE HEAD + WALL COLLISION + CLEAN REVERT!) ===
local function setThirdPersonVisibility(char, showFullBody)
	if not char then return end
	local mod = showFullBody and 0 or 1
	local head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.LocalTransparencyModifier = mod
	end
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Accessory") or ch:IsA("Hat") then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = mod
				end
			end
		elseif showFullBody and ch:IsA("BasePart") and ch.Name ~= "HumanoidRootPart" then
			ch.LocalTransparencyModifier = 0
		end
	end
end

function FnSafe.setThirdPerson(enabled)
	Config.thirdPerson = enabled == true
	local char = localPlayer and localPlayer.Character
	local cam = Workspace.CurrentCamera
	if cam and isInRun() and cam.CameraType ~= Enum.CameraType.Scriptable then
		pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
	end
	if not Config.thirdPerson and State.thirdPersonWasOn then
		State.thirdPersonWasOn = false
		setThirdPersonVisibility(char, false)
	end
end

do
	local tpRay = RaycastParams.new()
	tpRay.FilterType = Enum.RaycastFilterType.Exclude
	tpRay.IgnoreWater = true

	-- Pre-Camera Eyefestation Gaze-Pull Killer (runs BEFORE Pressure CameraModule so camera NEVER twitches or pulls!)
	bindStep("CsPressurePreCamGuard", Enum.RenderPriority.Camera.Value - 10, function()
		if State.unloaded or not isInRun() or not Config.noEyefestation then return end
		local mc = MainClient
		if not mc then return end
		if mc.ActiveEyefestation then mc.ActiveEyefestation = false end
		if type(mc.CameraModule) == "table" then
			if mc.CameraModule.ForceLookX ~= 0 then mc.CameraModule.ForceLookX = 0 end
			if mc.CameraModule.ForceLookY ~= 0 then mc.CameraModule.ForceLookY = 0 end
		end
	end)

	-- Standing Eye-Height Camera for Hot Potato Virtual Crouch (runs right after Pressure CameraModule, before ThirdPerson!)
	bindStep("CsPressureHotPotatoCam", Enum.RenderPriority.Camera.Value + 40, function()
		if State.unloaded or not isInRun() then return end
		local cam = Workspace.CurrentCamera
		local _, hrp, hum = getRoot()
		if not (cam and hrp and hum and hum.Health > 0) then return end
		local mc = resolveMainClient()
		if FnSafe.isEffectivelyDead(mc) or (mc and mc.LockerState) then return end
		local curRelY = cam.CFrame.Position.Y - hrp.Position.Y
		if not Config.bypassHotPotato then
			if not Config.thirdPerson and not FnSafe.isPlayerCrouching(mc) and curRelY >= 1.1 and curRelY <= 2.3 then
				State.standingCamRelY = curRelY
			end
			return
		end
		if Config.thirdPerson or FnSafe.isInAbominationChase(mc) or FnSafe.isInFirewallSequence(mc) then return end
		if hum.CameraOffset.Y < -0.05 then
			hum.CameraOffset = Vector3.new(hum.CameraOffset.X, 0, hum.CameraOffset.Z)
		end
		local targetRelY = State.standingCamRelY or 1.55
		if curRelY < (targetRelY - 0.10) and (cam.CFrame.Position - hrp.Position).Magnitude < 4.5 then
			cam.CFrame = cam.CFrame + Vector3.new(0, targetRelY - curRelY, 0)
		end
	end)

	bindStep("CsPressureThirdPerson", Enum.RenderPriority.Camera.Value + 50, function()
		if State.unloaded then return end
		local mc = resolveMainClient()
		local char, hrp, hum = getRoot()
		local active = Config.thirdPerson and isInRun() and char and hrp and hum and hum.Health > 0
			and not FnSafe.isEffectivelyDead(mc) and not (mc and mc.LockerState)

		if not active then
			if State.thirdPersonWasOn then
				State.thirdPersonWasOn = false
				setThirdPersonVisibility(char, false)
			end
			return
		end

		local cam = Workspace.CurrentCamera
		if not cam then return end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end

		State.thirdPersonWasOn = true
		setThirdPersonVisibility(char, true)

		-- Take the exact look direction Pressure's CameraModule just computed from mouse input!
		local lookVec = cam.CFrame.LookVector
		local crouchOff = (FnSafe.isPlayerCrouching(mc) and not Config.bypassHotPotato) and 0.65 or 1.65
		local anchor = hrp.Position + Vector3.new(0, crouchOff, 0)
		local dist = math.clamp(tonumber(Config.thirdPersonDist) or 10, 4, 24)
		local desiredOffset = -lookVec * dist

		local gf = Workspace:FindFirstChild("GameplayFolder")
		local charsFolder = gf and gf:FindFirstChild("Characters")
		tpRay.FilterDescendantsInstances = charsFolder and { char, charsFolder } or { char }
		local hit = Workspace:Raycast(anchor, desiredOffset, tpRay)
		local finalPos = hit and (hit.Position + lookVec * 0.45) or (anchor + desiredOffset)
		cam.CFrame = CFrame.lookAt(finalPos, finalPos + lookVec)
	end)
end

-- Listen to Chase events: protect Abomination glider mount & EndingCutscene so camera/glider NEVER get corrupted!
if Events and Events:FindFirstChild("Chase") then
	addConn(Events.Chase.OnClientEvent:Connect(function(a1)
		if State.unloaded then return end
		local s = string.lower(tostring(a1 or ""))
		if a1 == "EndingCutscene" or s:find("end", 1, true) or s:find("finish", 1, true) or s:find("stop", 1, true) then
			State.abomEventUntil = 0
			State.endingCutsceneUntil = os.clock() + 14
		else
			-- Protect the Abomination intro/glider mount window (prevents skipBossCutscenes / autoFixCamera / GodMode from breaking glider!)
			State.abomEventUntil = os.clock() + 18
		end
	end))
end

do
local lastConsumableBoostTick = 0
local lastCutsceneSkipTick = 0
bindStep("CsPressureFastLoop", Enum.RenderPriority.Last.Value + 150, function()
	if State.unloaded or not isInRun() then return end
	local mc = resolveMainClient()
	local char, _, hum = getRoot()
	local inFirewall = FnSafe.isInFirewallSequence(mc)
	local inAbom = FnSafe.isInAbominationChase(mc)

	-- Record Pressure's true normal CameraModule.CameraType when not in a cutscene
	if mc and type(mc.CameraModule) == "table" and State.normalCamType == nil then
		if mc.CameraModule.CanControl == true and mc.CameraModule.LockTween == false and (not localPlayer or localPlayer:GetAttribute("IsInCutscene") ~= true) then
			if mc.CameraModule.CameraType ~= nil and mc.CameraModule.CameraType ~= "LockedDeathCam" then
				State.normalCamType = mc.CameraModule.CameraType
			end
		end
	end

	-- Auto-skip boss intro cutscenes ONLY when actually in a cutscene (NEVER runs during Abomination Glider chase!)
	if Config.skipBossCutscenes and mc and not inAbom and not FnSafe.isEffectivelyDead(mc) and not mc.LockerState and os.clock() >= State.endingCutsceneUntil then
		local inActualCutscene = (Workspace:FindFirstChild("EntrySubmarine") ~= nil)
			or (localPlayer and localPlayer:GetAttribute("IsInCutscene") == true)
			or (mc.CameraModule and (mc.CameraModule.CanControl == false or mc.CameraModule.LockTween == true))
		if inActualCutscene and (os.clock() - lastCutsceneSkipTick) >= 0.2 then
			lastCutsceneSkipTick = os.clock()
			FnSafe.skipBossCutsceneNow(true)
		end
	end

	-- Native WalkSpeed / CrouchWalkSpeed / SwimSpeed — COMPLETELY PAUSED during Firewall AND Abomination Glider so chase physics never glitch!
	if not inFirewall and not inAbom then
		if mc and mc.CameraModule then
			if Config.bypassHotPotato then
				local targetHpSpd = Config.walkSpeedBoost and Config.walkSpeedVal or 16
				if Config.crouchSpeedBoost and Config.crouchSpeedVal > targetHpSpd then targetHpSpd = Config.crouchSpeedVal end
				if mc.CameraModule.CrouchWalkSpeed ~= targetHpSpd then mc.CameraModule.CrouchWalkSpeed = targetHpSpd end
			elseif Config.crouchSpeedBoost and mc.CameraModule.CrouchWalkSpeed ~= Config.crouchSpeedVal then
				mc.CameraModule.CrouchWalkSpeed = Config.crouchSpeedVal
			end
			if Config.walkSpeedBoost and mc.CameraModule.WalkSpeed ~= Config.walkSpeedVal then
				mc.CameraModule.WalkSpeed = Config.walkSpeedVal
			end
		end
		if mc and type(mc.Swimming) == "table" and not mc.Swimming.Glider and not mc.Swimming.GliderActive then
			if Config.swimSpeedBoost then
				if State.origSwimSpeed == nil and type(mc.Swimming.SwimmingSpeed) == "number" and mc.Swimming.SwimmingSpeed > 0 and mc.Swimming.SwimmingSpeed < 30 then
					State.origSwimSpeed = mc.Swimming.SwimmingSpeed
				end
				if mc.Swimming.SwimmingSpeed ~= Config.swimSpeedVal then
					mc.Swimming.SwimmingSpeed = Config.swimSpeedVal
				end
				if mc.Swimming.CurrentSwimSpeed ~= Config.swimSpeedVal then
					mc.Swimming.CurrentSwimSpeed = Config.swimSpeedVal
				end
			end
		end
		if hum and hum.Health > 0 and not Config.flyEnabled then
			if Config.bypassHotPotato then
				local targetHpSpd = Config.walkSpeedBoost and Config.walkSpeedVal or 16
				if Config.crouchSpeedBoost and Config.crouchSpeedVal > targetHpSpd then targetHpSpd = Config.crouchSpeedVal end
				if hum.WalkSpeed > 0 and hum.WalkSpeed < targetHpSpd then hum.WalkSpeed = targetHpSpd end
			elseif Config.crouchSpeedBoost and FnSafe.isPlayerCrouching(mc) and hum.WalkSpeed ~= Config.crouchSpeedVal then
				hum.WalkSpeed = Config.crouchSpeedVal
			elseif Config.walkSpeedBoost and not FnSafe.isPlayerCrouching(mc) and hum.WalkSpeed > 0 and hum.WalkSpeed < Config.walkSpeedVal then
				hum.WalkSpeed = Config.walkSpeedVal
			end
		end
	end

	-- Active Medkit / Syringe animation boost (throttled to 0.12s -> 10x less CPU, still instant!) & Painless Syringe trigger
	if char and (Config.instantMedSyringe or Config.painlessSyringe) then
		local nowStep = os.clock()
		if (nowStep - lastConsumableBoostTick) >= 0.12 then
			local held, isMed, isSyr = FnSafe.getActiveConsumableModelInChar(char)
			if held then
				lastConsumableBoostTick = nowStep
				if isSyr and Config.painlessSyringe then
					State.painlessUntil = math.max(State.painlessUntil, nowStep + 1.5)
				end
				if Config.instantMedSyringe and (isMed or isSyr) then
					FnSafe.boostConsumableAnimationsNow(held)
				end
			end
		end
	end

	if (Config.autoQTE or FnSafe.isAutoResistOn()) and mc and mc.UI then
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
			if tr.IsPlaying and tr.Speed == 0 then tr.TimePosition = -0.02 end
		end
	end

	if FnSafe.isAutoResistOn() and mc and mc.LocalStatues then
		for _, st in ipairs(mc.LocalStatues.ActiveStatues or {}) do
			st.Looking = true
			if st.Model and st.Model.PrimaryPart then
				st.Model.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
			end
		end
		for _, cr in ipairs(mc.LocalStatues.ActiveCrookeds or {}) do
			cr.Looking = true
		end
	end

	-- Unconditional Skinless & Active LocalEntity Phase-2 Suppression (works even during Fly / AFK Bot!)
	if (Config.godMode or Config.enemyImmunity) and not State.botSuiciding then
		if mc and mc.SkinlessClient and mc.SkinlessClient.Spawned then
			mc.SkinlessClient.OnLineOfSight = false
			mc.SkinlessClient.Chase = false
			mc.SkinlessClient.JumpscareTime = -1
		end
		for entObj in pairs(State.activeLocalEntObjs) do
			neutralizeLocalEntInstance(entObj)
		end
	end

	-- Anti-Fling & Anti-Ragdoll (keeps you upright & inside map on 500% modifiers!)
	if (Config.godMode or Config.enemyImmunity) and hum and hum.Health > 0 and not Config.flyEnabled and not Config.afkBotEnabled and not State.isAvoiding and not (mc and mc.LockerState) and not FnSafe.isInAbominationChase(mc) then
		local _, hrpF = getRoot()
		if hrpF then
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
				pcall(function()
					hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
					hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
					hum.PlatformStand = false
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end)
			elseif hum.PlatformStand and not (mc and type(mc.Swimming) == "table" and mc.Swimming.State == true) then
				pcall(function() hum.PlatformStand = false end)
			end
			-- Clamp sudden modifier fling/knockback impulse so you NEVER get thrown out of the map!
			local v = hrpF.AssemblyLinearVelocity
			local hSpeed = math.sqrt(v.X * v.X + v.Z * v.Z)
			if hSpeed > 95 and not FnSafe.isInFirewallSequence(mc) then
				hrpF.AssemblyLinearVelocity = Vector3.new(0, math.clamp(v.Y, -30, 20), 0)
			end
		end
	end

	-- Auto Camera & Movement Recovery (prevents Wall Dweller grab or random cutscene from turning camera into mush!)
	if Config.autoFixCamera and mc and hum and hum.Health > 0 and not FnSafe.isEffectivelyDead(mc)
		and not mc.LockerState and not mc.InMinigame and not State.isAvoiding and not State.isReturning
		and not inAbom and not inFirewall and os.clock() >= State.endingCutsceneUntil
		and not Workspace:FindFirstChild("EntrySubmarine") and mc.IsTeleporting ~= true then
		local nowC = os.clock()
		if (nowC - (State.lastCamRecoveryAt or 0)) >= 0.18 then
			local _, hrpC = getRoot()
			local camC = Workspace.CurrentCamera
			local camStuck = (mc.CameraModule and (mc.CameraModule.CanControl == false or mc.CameraModule.LockTween == true or (State.normalCamType ~= nil and mc.CameraModule.CameraType ~= State.normalCamType)))
				or (camC and camC.CameraSubject ~= nil and camC.CameraSubject ~= hum)
			local bodyStuck = (hrpC and hrpC.Anchored == true and nowC >= (State.lopeeShieldUntil or 0))
				or (not Config.flyEnabled and not Config.afkBotEnabled and hum.WalkSpeed <= 0)
				or (not Config.flyEnabled and not Config.afkBotEnabled and hrpC and hrpC.CFrame.UpVector.Y < 0.7 and not (type(mc.Swimming) == "table" and mc.Swimming.State == true))
			if camStuck or bodyStuck then
				State.lastCamRecoveryAt = nowC
				FnSafe.fixCameraAndMovement(false)
			end
		end
	end

	if Config.fullbright and (Lighting.Brightness < 2 or Lighting.FogEnd < 900000) then
		FnSafe.applyFullbrightNow()
	end
	if Config.noEyefestation and mc then
		if mc.ActiveEyefestation then mc.ActiveEyefestation = false end
		if mc.CameraModule then
			if mc.CameraModule.ForceLookX ~= 0 then mc.CameraModule.ForceLookX = 0 end
			if mc.CameraModule.ForceLookY ~= 0 then mc.CameraModule.ForceLookY = 0 end
		end
	end
end)
end

-- === NOCLIP STEPPED (FAST DIRECT-CHILDREN LOOP; COMPLETELY PAUSED IN ABOMINATION/GLIDER & NEVER TOUCHES SWIMMING PHYSICS!) ===
addConn(RunService.Stepped:Connect(function()
	if State.unloaded then return end
	local char = localPlayer and localPlayer.Character
	if not char then return end
	local mc = resolveMainClient()
	if State.isAvoiding and State.avoidSavedCF and isInRun() and not State.botSuiciding then
		local hrpA = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
		if hrpA then
			local th = Config.safeHeight or 220
			if Config.afkBotEnabled and th < 220 then th = 220 end
			hrpA.AssemblyLinearVelocity = Vector3.zero
			hrpA.AssemblyAngularVelocity = Vector3.zero
			hrpA.CFrame = State.avoidSavedCF + Vector3.new(0, th, 0)
		end
	else
		local inAbomNow = FnSafe.isInAbominationChase(mc)
		local isBotHold = (Config.afkBotEnabled and State.botHoldPos and not State.botSuiciding and not inAbomNow)
		local isManualFlyHold = (Config.flyEnabled and State.flyPos ~= nil)
		local holdTarget = isBotHold and State.botHoldPos or (isManualFlyHold and State.flyPos or nil)
		if holdTarget and isInRun() and not State.isAvoiding and not State.isReturning and not (mc and mc.LockerState) then
			local hrpS = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
			if hrpS and not hrpS.Anchored then
				hrpS.AssemblyLinearVelocity = Vector3.zero
				hrpS.AssemblyAngularVelocity = Vector3.zero
				hrpS.CFrame = CFrame.new(holdTarget) * State.flyYawCF
			end
		end
	end
	local inAbomClip = FnSafe.isInAbominationChase(mc)
	-- Normal Abomination Glider ride pauses NoClip so water/tunnel triggers never break; toggling Fly+NoClip ON lets you fly straight through!
	local allowNoClip = isInRun() and (os.clock() >= (State.noClipPauseUntil or 0))
		and ((not inAbomClip and (Config.noClip or (Config.afkBotEnabled and not State.botSuiciding))) or (inAbomClip and Config.noClip and Config.flyEnabled))
	if allowNoClip then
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

-- === MAIN GAMEPLAY HEARTBEAT ===
do
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include

	local lastImmunityTick = 0
	local lastImagTick = 0
	local lastTurretTick = 0
	local lastQteTick = 0
	local lastDoorTick = 0
	local lastDoorLootTick = 0
	local lastSafeSyncTick = 0
	local lastHangerTick = 0
	local lastVoidRescue = 0
	local lastFloorRayTick = 0
	local godDisarmedCache = {}

	addConn(RunService.Heartbeat:Connect(function()
		if State.unloaded then return end
		local now = os.clock()
		if #State.pendingNcLogs > 0 then
			local q = State.pendingNcLogs
			State.pendingNcLogs = {}
			if (State.liveActive or State.spyAllRemotes) and liveLog then
				for _, item in ipairs(q) do
					if item[1] == "PLS" then
						if State.liveActive then
							local sndObj = item[2]
							local nm = (typeof(sndObj) == "Instance") and sndObj:GetFullName() or tostring(sndObj)
							local idStr = (typeof(sndObj) == "Instance" and sndObj:IsA("Sound")) and tostring(sndObj.SoundId) or ""
							liveLog(string.format("PLAY_LOCAL_SND(blocked=%s): %s | id=%s", tostring(item[3]), nm, idStr), "PLS|" .. nm .. "|" .. tostring(item[3]))
						end
					else
						local remObj = item[2]
						local nm = (typeof(remObj) == "Instance") and remObj:GetFullName() or tostring(remObj)
						if nm == "ReplicatedStorage.Events.ReplicateCharacter" or nm == "ReplicatedStorage.Events.ReplicateSound" or State.dwellerRemotes[remObj] then
							-- Skip high-frequency footstep / character / blocked dweller spam in SPY logs
						else
						local argsOut = {}
						local lastNonNil = 0
						for ai = 3, 7 do
							if item[ai] ~= nil then lastNonNil = ai end
						end
						for ai = 3, lastNonNil do
							argsOut[#argsOut + 1] = fmtSpyArg(item[ai])
						end
						local argStr = table.concat(argsOut, ", ")
						liveLog(string.format("NC_%s: %s (%s)", tostring(item[1]), nm, argStr), "NC|" .. tostring(item[1]) .. "|" .. nm .. "|" .. argStr)
						end
					end
				end
				if State.spyAllRemotes and not State.liveActive then
					ScanUI.status.Text = string.format("SPY ON | Captured: %d unique (%d dupes) | RightShift->COPY", #State.liveLogs, State.liveDupesTotal)
				end
			end
		end
		local inRunNow = isInRun()
		State.isRunActive = inRunNow
		if not inRunNow then return end
		if not (Events and Events.Parent) then Events = ReplicatedStorage:FindFirstChild("Events") end
		local mc = resolveMainClient()
		local char, hrp = getRoot()

		if char then
			local eq = char:FindFirstChildOfClass("Tool")
			if eq then FnSafe.hookConsumableTool(eq) end
		end

		local gfNow = Workspace:FindFirstChild("GameplayFolder")
		local roomsNow = gfNow and gfNow:FindFirstChild("Rooms")

		-- Track safe room floor CFrame (throttled to 0.15s -> 10x less raycast CPU load!)
		if (now - lastFloorRayTick) >= 0.15 and hrp and roomsNow and not State.isAvoiding and not State.isReturning and not Config.flyEnabled and not FnSafe.isEffectivelyDead(mc) then
			lastFloorRayTick = now
			floorRay.FilterDescendantsInstances = { roomsNow }
			local down = Workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), floorRay)
			local up = Workspace:Raycast(hrp.Position, Vector3.new(0, 65, 0), floorRay)
			if down and up then
				State.lastGroundedCF = hrp.CFrame
			end
		end

		-- Smart Anti-Void / Fall Rescue: kill-plane emergency rescue works EVEN in Fly/AFK Bot (never during intentional botSuiciding!)
		if Config.antiVoid and hrp and char and not State.botSuiciding and not State.isAvoiding and isInRun() and not FnSafe.isInBossOrChaseSequence(mc) then
			local killPlane = (Workspace.FallenPartsDestroyHeight or -500) + 95
			local nearKillPlane = hrp.Position.Y < killPlane
			local fallingHardInVoid = false
			if not nearKillPlane and not Config.flyEnabled and not Config.afkBotEnabled and State.lastGroundedCF and hrp.Position.Y < (State.lastGroundedCF.Position.Y - 32) and hrp.AssemblyLinearVelocity.Y < -45 then
				if roomsNow then
					floorRay.FilterDescendantsInstances = { roomsNow }
					-- Only treat as void if NO room geometry exists within 260 studs below the player!
					if Workspace:Raycast(hrp.Position, Vector3.new(0, -260, 0), floorRay) == nil then
						fallingHardInVoid = true
					end
				end
			end
			if (nearKillPlane or fallingHardInVoid) and (now - lastVoidRescue) > 1.5 then
				local safeCF = getSafeRoomCFrame()
				if safeCF then
					lastVoidRescue = now
					-- Pause NoClip briefly on floor rescue so character lands solidly instead of falling infinitely!
					if Config.noClip and not Config.flyEnabled then
						State.noClipPauseUntil = now + 1.8
						for p, orig in pairs(State.savedCollide) do
							if p and p.Parent then p.CanCollide = orig end
						end
						table.clear(State.savedCollide)
					end
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					State.botHoldPos = nil
					State.flyPos = safeCF.Position
					char:PivotTo(safeCF)
					hrp.CFrame = safeCF
					if Events and Events:FindFirstChild("SyncedPivot") then
						task.spawn(function() pcall(function() Events.SyncedPivot:InvokeServer(safeCF) end) end)
					end
					notifyUser("Anti-Void", T("void_rescued"), "shield", 2.5)
				end
			end
		end

		-- Ensure active Generator minigame model remotes are always registered for God Mode
		if Config.godMode and mc and mc.FixMiniGame and mc.FixMiniGame.SavedModel then
			FnSafe.watchGeneratorForGodMode(mc.FixMiniGame.SavedModel)
		end

		-- Keep GodMode CollectionService tag permanently locked (prevents SKYCRASH / Lopee modifier from resuming!)
		if not State.botSuiciding and (Config.godMode or Config.enemyImmunity) and localPlayer and not CollectionService:HasTag(localPlayer, "GodMode") then
			pcall(function() CollectionService:AddTag(localPlayer, "GodMode") end)
		end
		-- Strip any foreign pull forces (SKYCRASH / CementShoes) on HRP while GodMode is active — NEVER touches Glider/Swim/Abomination/Firewall movers!
		if Config.godMode and not State.botSuiciding and hrp
			and not FnSafe.isInAbominationChase(mc) and not FnSafe.isInFirewallSequence(mc)
			and not (mc and type(mc.Swimming) == "table" and (mc.Swimming.State == true or mc.Swimming.Glider == true or mc.Swimming.GliderActive == true)) then
			local swimBV = mc and type(mc.Swimming) == "table" and mc.Swimming.BodyVel
			local swimBG = mc and type(mc.Swimming) == "table" and mc.Swimming.BodyGyro
			for _, ch in ipairs(hrp:GetChildren()) do
				if (ch:IsA("BodyVelocity") or ch:IsA("LinearVelocity") or ch:IsA("VectorForce") or ch:IsA("AlignPosition") or ch:IsA("BodyForce"))
					and ch ~= State.flyBV and ch ~= State.botBV and ch ~= State.safeZeroVel and ch ~= swimBV and ch ~= swimBG then
					local cn = string.lower(ch.Name)
					if not (cn:find("swim", 1, true) or cn:find("glider", 1, true) or cn:find("chase", 1, true) or cn:find("jet", 1, true) or cn:find("water", 1, true) or cn:find("abom", 1, true)) then
						pcall(function() ch:Destroy() end)
					end
				end
			end
		end
		-- Native Painless Syringe & GodMode immunity sync + clear stuck PandeMinigame attr
		if mc and type(mc.LocalDamage) == "table" then
			local wantImm = (not State.botSuiciding) and (Config.godMode or (Config.painlessSyringe and (now < State.painlessUntil)))
			if mc.LocalDamage.DamageImunity ~= wantImm then
				mc.LocalDamage.DamageImunity = wantImm
			end
			if mc.LocalDamage.DamageImmunity ~= nil and mc.LocalDamage.DamageImmunity ~= wantImm then
				mc.LocalDamage.DamageImmunity = wantImm
			end
		end
		if (Config.godMode or Config.enemyImmunity) and localPlayer and localPlayer:GetAttribute("PandeMinigame") == true then
			local pandeUi = mc and mc.UI and mc.UI:FindFirstChild("PandemoniumMiniGame")
			if not (pandeUi and pandeUi.Visible) then
				pcall(function() localPlayer:SetAttribute("PandeMinigame", nil) end)
			end
		end

		-- Oxygen & Swim Speed (nil-safe!)
		if Config.infOxygen and mc and mc.OxygenTank and mc.OxygenTank.TankValue and mc.OxygenTank.TankValue.Value < 100 then
			mc.OxygenTank.TankValue.Value = 100
		end
		if mc and type(mc.Swimming) == "table" then
			if FnSafe.isInAbominationChase(mc) then
				if State.origSwimSpeed ~= nil and mc.Swimming.SwimmingSpeed == Config.swimSpeedVal then
					mc.Swimming.SwimmingSpeed = State.origSwimSpeed
					mc.Swimming.CurrentSwimSpeed = State.origSwimSpeed
				end
			elseif Config.swimSpeedBoost then
				if State.origSwimSpeed == nil and type(mc.Swimming.SwimmingSpeed) == "number" and mc.Swimming.SwimmingSpeed > 0 and mc.Swimming.SwimmingSpeed < 30 then
					State.origSwimSpeed = mc.Swimming.SwimmingSpeed
				end
				mc.Swimming.SwimmingSpeed = Config.swimSpeedVal
				mc.Swimming.CurrentSwimSpeed = Config.swimSpeedVal
			end
		end

		-- Remove / Hide Imaginary Friends safely (NEVER touch PlayerGui.Main, LocalPlayer, WindUI, or mc.ImaginaryFriend back-refs!)
		if (Config.noImaginary or Config.muteImagSfx) and (now - lastImagTick) >= 0.4 then
			lastImagTick = now
			if mc and type(mc.ImaginaryFriend) == "table" then
				mc.ImaginaryFriend.TalkDisabled = true
				mc.ImaginaryFriend.ConvoDisabled = true
			end
			local fp = Workspace:FindFirstChild("FriendPart")
			if fp then
				for _, s in ipairs(fp:GetDescendants()) do
					if s:IsA("Sound") then FnAudio.applySilenceToSound(s) end
				end
				if Config.noImaginary and fp:IsA("BasePart") then
					fp.Transparency = 1
				end
			end
			if Config.noImaginary then
				local function isSafeFriendModel(obj)
					if not (obj and obj.Parent) then return false end
					if obj == Workspace or obj == localPlayer or obj == char or obj:IsA("Player") or obj:IsA("Camera") or obj:IsA("Terrain") then
						return false
					end
					if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
					local low = string.lower(obj.Name)
					return low:find("imaginary", 1, true) ~= nil
						or low == "redfriend" or low == "bluefriend" or low == "friendmodel"
				end

				local function hideFriendModelOnly(obj)
					if not isSafeFriendModel(obj) then return end
					if obj:IsA("BasePart") then obj.Transparency = 1 end
					for _, d in ipairs(obj:GetDescendants()) do
						if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
							d.Transparency = 1
						elseif d:IsA("Sound") then
							d.Volume = 0
						elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("Highlight") then
							d.Enabled = false
						end
					end
				end

				for _, cont in ipairs({ Workspace.CurrentCamera, Workspace }) do
					if cont then
						for _, ch in ipairs(cont:GetChildren()) do
							if isSafeFriendModel(ch) then
								hideFriendModelOnly(ch)
							end
						end
					end
				end

				-- Only hide explicit ImaginaryFriend overlay inside PlayerGui.Main (NEVER disable PlayerGui.Main itself!)
				local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
				local mainGui = pg and pg:FindFirstChild("Main")
				if mainGui then
					for _, child in ipairs(mainGui:GetChildren()) do
						if child:IsA("GuiObject") then
							local low = string.lower(child.Name)
							if low:find("imaginary", 1, true) then
								child.Visible = false
							end
						end
					end
				end
			end
		end

		-- Continuously enforce NoEyefestation, NoTurrets, NoSearchlights, AND Cached O(N) God Mode Immunity!
		if (Config.noEyefestation or Config.noTurrets or Config.noSearchlights or Config.godMode or Config.enemyImmunity or Config.autoResist) and (now - lastTurretTick) >= 0.22 then
			lastTurretTick = now
			if Config.noEyefestation then
				FnSafe.purgeEyefestationsNow(mc, true)
			end
			local function disableTouchOnce(obj)
				if not obj then return end
				-- Once disarmed, rooms.DescendantAdded handles any late-replicated TouchTransmitters (zero periodic GetDescendants!)
				if godDisarmedCache[obj] then return end
				godDisarmedCache[obj] = true
				FnSafe.disarmHazardInstance(obj)
			end
			for _, inst in ipairs(getInteractList()) do
				local it = inst:GetAttribute("InteractionType")
				if Config.noTurrets and (it == "Turret" or it == "CustomTurret") then
					if inst:GetAttribute("Active") then pcall(function() inst:SetAttribute("Active", false) end) end
					if inst:GetAttribute("Target") ~= nil then pcall(function() inst:SetAttribute("Target", nil) end) end
				elseif Config.noSearchlights and (it == "Searchlight" or it == "SearchlightBezier") then
					FnSafe.applyNoSearchlightsToInst(inst)
				elseif (Config.godMode or Config.enemyImmunity) and (it == "Tripwire" or it == "Landmine" or it == "DrawerLandmine" or it == "SubspaceTripmine" or it == "Tripmine" or it == "WaterPuddle" or it == "RebarMonster" or it == "DiVine" or it == "ChaseFan" or it == "ChaseSteam" or it == "SeaMines" or (type(it) == "string" and (string.lower(it):find("mine", 1, true) ~= nil or string.lower(it):find("trip", 1, true) ~= nil))) then
					disableTouchOnce(inst)
					if it == "Tripwire" and inst.Parent then
						local twModel = inst.Parent:FindFirstChild("Tripwire")
						if twModel then
							disableTouchOnce(twModel)
							if hrp then
								local tp = getInteractPart(twModel)
								if tp and (hrp.Position - tp.Position).Magnitude <= 14 then
									FnLoot.fireAllPromptsIn(twModel, twModel, 1.0)
								end
							end
						end
					end
				end
			end
			if Config.godMode or Config.enemyImmunity or Config.autoResist then
				-- Bypass NoGood (white punching guy) & SkinlessCorpse continuously
				for _, wsCh in ipairs(Workspace:GetChildren()) do
					if wsCh.Name == "NoGood" then
						FnSafe.neutralizeNoGoodModel(wsCh)
					elseif wsCh.Name == "SkinlessCorpse" or wsCh.Name == "LandmineSpawn" then
						disableTouchOnce(wsCh)
					elseif Config.godMode and isSightBasedNodeMonster(wsCh) then
						disableTouchOnce(wsCh)
					end
				end
			end
			if Config.godMode or Config.enemyImmunity then
				if roomsNow then
					for _, rm in ipairs(roomsNow:GetChildren()) do
						for _, sub in ipairs(rm:GetChildren()) do
							local sl = string.lower(sub.Name)
							if sl:find("damagepart", 1, true) or sl:find("landmine", 1, true) or sl:find("tripmine", 1, true) or sl:find("tripwire", 1, true) or sl:find("subspace", 1, true) or sl == "waterpuddle" or sl == "divine" then
								disableTouchOnce(sub)
							end
						end
					end
				end
				-- Neutralize Abomination bite hitbox touch without breaking chase progression!
				local abom = (mc and type(mc.ChaseLocal) == "table" and typeof(mc.ChaseLocal.Monster) == "Instance" and mc.ChaseLocal.Monster)
					or Workspace:FindFirstChild("Abomination")
				if abom and IsDescendantOf(abom, Workspace) then
					disableTouchOnce(abom)
				end
			end
		end

		-- Auto Resist & Throttled Entity Freezes
		if FnSafe.isAutoResistOn() and mc then
			pcall(function()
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
					for _, inst in ipairs(getInteractList()) do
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
					for _, inst in ipairs(getInteractList()) do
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

			if (now - lastImmunityTick) >= 0.32 then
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
				for _, dw in ipairs(CollectionService:GetTagged("Dweller")) do FnSafe.scareAndDisarmDweller(dw) end
				for _, inst in ipairs(getInteractList()) do
					if inst:GetAttribute("InteractionType") == "Dweller" then FnSafe.scareAndDisarmDweller(inst) end
				end
				local gfM = gfNow and gfNow:FindFirstChild("Monsters")
				if gfM then
					for _, m in ipairs(gfM:GetChildren()) do
						if m:FindFirstChild("DwellerModel") or m:GetAttribute("InteractionType") == "Dweller" or string.lower(m.Name):find("dweller", 1, true) then
							FnSafe.scareAndDisarmDweller(m)
						end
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
			end
			end)
		end

		if Config.autoQTE and mc and (now - lastQteTick) >= 0.25 then
			if Config.godMode and mc.FixMiniGame and mc.FixMiniGame.SavedModel then
				FnSafe.watchGeneratorForGodMode(mc.FixMiniGame.SavedModel)
			end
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
				for _, inst in ipairs(getInteractList()) do
					if inst:GetAttribute("InteractionType") == "Notebook" and inst:FindFirstChild("ValidateMathProblem") then
						local c = inst:GetAttribute("CorrectChoice")
						if c then pcall(function() inst.ValidateMathProblem:FireServer(c) end) end
					end
				end
			end
		end

		-- Instant Doors & Keypads/Keycards (every 0.04s — zero delay!) + Switches + Auto-Loot
		if isInRun() and hrp and (Config.autoDoors or Config.autoSwitches or Config.autoSkipStart) and (now - lastDoorTick) >= 0.04 then
			lastDoorTick = now
			if Config.autoSkipStart or Config.autoDoors then
				pcall(function()
					local startRm = roomsNow and roomsNow:FindFirstChild("Start")
					if startRm then
						if Config.autoSkipStart and not State.startShopSkipped then
							local pfS = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
							local dOpen = pfS and pfS:FindFirstChild("DoorsOpened")
							if not dOpen or dOpen.Value == 0 then
								State.startShopSkipped = true
								if Events and Events:FindFirstChild("PreRoundShop") then
									pcall(function() Events.PreRoundShop:FireServer({ Items = {}, Batteries = 0 }) end)
								end
								local pgS = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
								local mGui = pgS and pgS:FindFirstChild("Main")
								if mGui then
									for _, ch in ipairs(mGui:GetChildren()) do
										local cl = string.lower(ch.Name)
										if ch:IsA("GuiObject") and (cl:find("pregame", 1, true) or cl:find("preround", 1, true) or cl:find("deadshop", 1, true)) then
											ch.Visible = false
										end
									end
								end
							end
						end
						-- Auto-open Start Gate (40-60s countdown skip at spawn)
						local sub = startRm:FindFirstChild("EntrySubmarine")
						local skipInt = sub and sub:FindFirstChild("SkipInteraction")
						if skipInt then
							local sp = getInteractPart(skipInt)
							if Config.autoSkipStart or (sp and (hrp.Position - sp.Position).Magnitude <= 45) then
								FnLoot.fireAllPromptsIn(skipInt, skipInt, 1.5)
								local sRem = sub:FindFirstChildWhichIsA("RemoteEvent", true)
								if sRem then
									local lsr = State.lockCooldown[sRem]
									if not lsr or (now - lsr) >= 2.0 then
										State.lockCooldown[sRem] = now
										pcall(function() sRem:FireServer() end)
									end
								end
							end
						end
					end
				end)
			end
			if Config.autoDoors and not (Config.afkBotEnabled and State.botSuppressPassiveDoors) then
				pcall(function()
					for inst in pairs(DoorSet) do
						if inst and inst.Parent then
							FnLoot.tryOpenDoorInstance(inst, hrp.Position, 11.5)
						else
							DoorSet[inst] = nil
						end
					end
				end)
			end
			if Config.autoSwitches then
				pcall(FnLoot.tryActivateSwitchesAndValves, hrp.Position, 9.5)
			end
		end
		if isInRun() and hrp and Config.autoLoot and (now - lastDoorLootTick) >= 0.12 then
			lastDoorLootTick = now
			pcall(FnLoot.tryCollectNearbyLoot, hrp.Position, Config.autoLootRange or 13)
		end

		-- Hot Potato Virtual Crouch + Auto Pipe Solver + Lightweight Fog Sync (ZERO PlayerGui scanning!)
		if (now - lastSafeSyncTick) >= 0.40 then
			lastSafeSyncTick = now
			if Config.bypassHotPotato then pcall(FnSafe.enforceHotPotatoCrouch, false) end
			if Config.autoPipePuzzle and hrp and not State.solvingPipeBoard then
				local pf = FnLoot.findNearbyPipePuzzle(hrp.Position, 14, false)
				if pf then task.spawn(FnLoot.solvePipeBoard, pf, true) end
			end
		end

		-- Monster Evasion (STRICT distance + Front-Spawn <=220m Guard + Receding/Passed Fast-Return!)
		if not State.botSuiciding and (Config.autoHideLocker or Config.avoidSkyZone or (Config.flyEnabled and Config.speedFlyGuard) or State.isAvoiding) and hrp and char and mc and not FnSafe.isEffectivelyDead(mc) then
			local refOrigin = (State.isAvoiding and State.avoidSavedCF and State.avoidSavedCF.Position) or hrp.Position

			local nearestDist = math.huge
			local nearestA200Dist = math.huge
			local hasNormalSkyThreat = false
			local hasFrontSpawnThreat = false
			local anyStillBlockingReturn = false

			for _, ch in ipairs(Workspace:GetChildren()) do
				if isA200Monster(ch) then State.activeA200[ch] = true State.activeRushers[ch] = true
				elseif isRushingMonster(ch) then State.activeRushers[ch] = true end
			end
			local gfMons = gfNow and gfNow:FindFirstChild("Monsters")
			if gfMons then
				for _, ch in ipairs(gfMons:GetChildren()) do
					if isA200Monster(ch) then State.activeA200[ch] = true State.activeRushers[ch] = true
					elseif isRushingMonster(ch) then State.activeRushers[ch] = true end
				end
			end
			for inst in pairs(State.activeA200) do
				if inst and inst.Parent then
					local mp = getEntityPos(inst)
					if mp then nearestA200Dist = math.min(nearestA200Dist, (refOrigin - mp).Magnitude) end
				else
					State.activeA200[inst] = nil
				end
			end

			-- In AFK Bot mode, enforce a safe minimum triggerDist (280 studs) so fast rebounds (Froger/Blitz) NEVER kill during server replication lag!
			local trigDist = Config.afkBotEnabled and math.max(Config.triggerDist or 320, 280) or (Config.triggerDist or 320)
			local frontLim = Config.frontSpawnDist or 220

			local skyTimedOut = State.isAvoiding and ((now - (State.avoidStartedAt or now)) >= 16.0)
			for inst in pairs(State.activeRushers) do
				if inst and inst.Parent then
					local info, d = updateRusherTrack(inst, refOrigin, now)
					if d ~= nil and not info.stale then
						-- Never lift into open sky above ceilings for Pipsqueak/Pandemonium/Harbinger when GodMode+EnemyImmunity already neutralize them (prevents Frame-1 open-sky Phase 2 LOS!)
						local skipSightSky = (Config.godMode and Config.enemyImmunity and isSightBasedNodeMonster(inst))
						nearestDist = math.min(nearestDist, d)
						local isPastSafe = info.receding and (d > (Config.afkBotEnabled and 145 or 115))
						if not isA200Monster(inst) and not skipSightSky then
							-- 1) Front-Spawn Guard (only monsters that SPAWNED <= frontSpawnDist, e.g. 220m ahead!)
							if Config.flyEnabled and Config.speedFlyGuard and info.isFrontSpawn and (d <= frontLim) and not isPastSafe then
								hasFrontSpawnThreat = true
							end
							-- 2) Normal Sky Safe Zone: uses effective trigDist (>=280m in AFK Bot), ignores receding or truly stationary monsters!
							if Config.avoidSkyZone and (d <= trigDist) and not isPastSafe and (not skyTimedOut or not info.receding) then
								hasNormalSkyThreat = true
							end
							-- 3) While in sky: NEVER drop back onto an actively approaching monster (even past 16s cap for slow Chainsmoker / multi-pass Froger)!
							if (not info.receding and d <= (trigDist + 35) and (Config.avoidSkyZone or info.isFrontSpawn)) or (not skyTimedOut and d <= (Config.afkBotEnabled and 145 or 115)) then
								anyStillBlockingReturn = true
							end
						end
					end
				else
					State.activeRushers[inst] = nil
					State.rusherInfo[inst] = nil
				end
			end

			local lockerTargetDist = Config.avoidSkyZone and nearestA200Dist or nearestDist
			local wantLockerNow = Config.autoHideLocker and (lockerTargetDist <= Config.a200LockerDist)
			local wantSkyNow = (not wantLockerNow) and (
				hasFrontSpawnThreat
				or hasNormalSkyThreat
				or (State.isAvoiding and (now < (State.avoidMinUntil or 0) or anyStillBlockingReturn))
			)

			if wantLockerNow then
				if State.isAvoiding then
					returnFromSafeZone(State.avoidSavedCF or State.lastGroundedCF)
				elseif not mc.LockerState then
					local locker, prompt, startPart = findNearestSafeLocker(160)
					if locker and prompt and startPart then
						char:PivotTo(startPart.CFrame)
						if Events and Events:FindFirstChild("SyncedPivot") then
							task.spawn(function() pcall(function() Events.SyncedPivot:InvokeServer(startPart.CFrame) end) end)
						end
						if fireproximityprompt then pcall(fireproximityprompt, prompt) end
						State.autoHidLocker = locker
						State.autoHidUntil = now + 3.2
					end
				end
			elseif wantSkyNow then
				if not mc.LockerState and not State.isAvoiding then
					State.avoidSession = State.avoidSession + 1
					State.isReturning = false
					State.isAvoiding = true
					State.avoidStartedAt = now
					State.avoidWasFlying = Config.flyEnabled == true
					State.avoidLastSync = 0
					State.avoidMinUntil = now + 0.75
					if Config.flyEnabled then
						State.avoidSavedCF = hrp.CFrame
					elseif State.lastGroundedCF and (hrp.Position - State.lastGroundedCF.Position).Magnitude <= 25 then
						State.avoidSavedCF = State.lastGroundedCF
					else
						State.avoidSavedCF = hrp.CFrame
					end
				end

				if State.isAvoiding and State.avoidSavedCF then
					applySafeZoneHold(char, hrp)
				end
			else
				if State.autoHidLocker and mc.LockerState and mc.Locker and not mc.Locker.CantExit and (now >= State.autoHidUntil or lockerTargetDist > (Config.a200LockerDist + 50)) then
					State.autoHidLocker = nil
					task.spawn(function() pcall(mc.Locker.Exit) end)
				end
				if State.isAvoiding and now >= (State.avoidMinUntil or 0) then
					returnFromSafeZone(State.avoidSavedCF or State.lastGroundedCF)
				end
			end
		end
	end))
end

-- === PERIODIC ESP, HARD BLACKLIST & RADAR HUD LOOP ===
task.spawn(function()
	local lastMonDist = nil
	while not State.unloaded do
		local inRunNow = isInRun()
		State.isRunActive = inRunNow
		if inRunNow then
			pcall(FnLoot.enforceHardBlacklistOnWorkspace)
		end
		pcall(FnEsp.scanAndRefreshEsp)
		if inRunNow and Config.monsterAudioBoost and next(State.activeRushers) ~= nil then
			pcall(MonAudio.refreshAll)
		end

		if (not Config.radarHud and not Config.afkBotEnabled) or not inRunNow then
			radarFrame.Visible = false
			lastMonDist = nil
		else
			radarFrame.Visible = true
			if Config.afkBotEnabled then
				RadarUI.bot.Visible = true
				local stSec = math.max(0, math.floor(os.clock() - (State.botLastProgressAt or os.clock())))
				RadarUI.bot.Text = string.format("BOT: %s (%ds/%ds)", tostring(State.botStatus or "ON"), stSec, tonumber(Config.botStuckTimeout) or 50)
			else
				RadarUI.bot.Visible = false
			end
			if not isInRun() then
				RadarUI.room.Text = T("hud_mode") .. ": " .. T("hud_lobby")
				local kcCount, nearKcDist, nearKcName = 0, nil, nil
				local _, hrpL = getRoot()
				for t, info in pairs(State.lobbyKeychains) do
					if t and t.Parent and info.part and info.part.Parent then
						kcCount = kcCount + 1
						if hrpL then
							local d = (hrpL.Position - info.part.Position).Magnitude
							if not nearKcDist or d < nearKcDist then
								nearKcDist, nearKcName = d, info.label
							end
						end
					end
				end
				if kcCount > 0 then
					RadarUI.threat.Text = string.format("%s: %d", T("hud_keychains"), kcCount)
					RadarUI.threat.TextColor3 = Color3.fromRGB(255, 220, 65)
					RadarUI.locker.Text = nearKcDist and string.format("%s: %dm (%s)", T("hud_nearest"), math.floor(nearKcDist + 0.5), string.sub(tostring(nearKcName or ""), 1, 14)) or (T("hud_nearest") .. ": —")
					RadarUI.stroke.Color = Color3.fromRGB(255, 220, 65)
				else
					RadarUI.threat.Text = T("hud_keychains") .. ": 0"
					RadarUI.threat.TextColor3 = Color3.fromRGB(150, 160, 175)
					RadarUI.locker.Text = T("hud_nearest") .. ": —"
					RadarUI.stroke.Color = Color3.fromRGB(52, 56, 68)
				end
			else
				local pf = localPlayer and localPlayer:FindFirstChild("PlayerFolder")
				local doors = pf and pf:FindFirstChild("DoorsOpened")
				RadarUI.room.Text = string.format("%s: #%d", T("hud_room"), doors and doors.Value or 0)

				local _, hrp = getRoot()
				local nearestM, nearestD = nil, nil
				if hrp then
					for inst in pairs(State.activeRushers) do
						if inst and inst.Parent then
							local mp = getEntityPos(inst)
							if mp then
								local d = (hrp.Position - mp).Magnitude
								if not nearestD or d < nearestD then nearestD, nearestM = d, inst.Name end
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
					RadarUI.threat.Text = string.format("%s: %s %dm %s", T("hud_monster"), nearestM, math.floor(nearestD + 0.5), arrow)
					RadarUI.threat.TextColor3 = Color3.fromRGB(255, 80, 80)
					RadarUI.stroke.Color = Color3.fromRGB(255, 80, 80)
				else
					lastMonDist = nil
					RadarUI.threat.Text = T("hud_monster") .. ": " .. T("hud_safe")
					RadarUI.threat.TextColor3 = Color3.fromRGB(115, 225, 145)
					RadarUI.stroke.Color = Color3.fromRGB(52, 56, 68)
				end

				local _, _, _, lDist = findNearestSafeLocker(250)
				RadarUI.locker.Text = (lDist < 250) and string.format("%s: %dm", T("hud_locker"), math.floor(lDist + 0.5)) or (T("hud_locker") .. ": —")
			end
		end

		task.wait(0.25)
	end
end)

-- === CONFIG SYSTEM ===
local CfgSys = (function()
	local CFG_DIR = PUBLIC_DIR .. "/configs"
	local AUTO_FILE = PUBLIC_DIR .. "/_autoload.txt"
	local BACKUP_FILE = PUBLIC_DIR .. "/_last_deleted.json"
	local BACKUP_NAME_FILE = PUBLIC_DIR .. "/_last_deleted_name.txt"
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
		-- Allow Cyrillic & Unicode letters; strip only filesystem-unsafe characters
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
			if fn and fn:sub(-5) == ".json" then table.insert(out, fn:sub(1, -6)) end
		end
		table.sort(out)
		return out
	end

	local function serialize()
		local payload = { __lang = CurrentLang, hud = captureHudLayout(), data = {} }
		for k, v in pairs(Config) do
			if k == "afkBotEnabled" then v = false end
			if typeof(v) == "EnumItem" then
				payload.data[k] = { __key = v.Name }
			elseif type(v) == "table" then
				local copy = {}
				for tk, tv in pairs(v) do copy[tk] = tv end
				payload.data[k] = copy
			elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
				payload.data[k] = v
			end
		end
		return HttpService:JSONEncode(payload)
	end

	local function applyAll()
		local inRunNow = isInRun()
		State.isRunActive = inRunNow
		if inRunNow then
			FnSafe.setGodMode(Config.godMode)
			FnSafe.setEnemyImmunity(Config.enemyImmunity)
			FnSafe.setNoEyefestation(Config.noEyefestation)
			FnSafe.setNoSearchlights(Config.noSearchlights)
			FnSafe.setInfOxygen(Config.infOxygen)
			FnSafe.setInstantPrompts(Config.instantPrompts)
			FnSafe.setFullbright(Config.fullbright)
			FnSafe.setBypassHotPotato(Config.bypassHotPotato)
			FnSafe.setBypassRestlessDreams(Config.bypassRestlessDreams)
			FnAudio.sweepAndMuteAllSounds()
			MonAudio.refreshAll()
			setFlyEnabled(Config.flyEnabled)
			FnSafe.setThirdPerson(Config.thirdPerson)
			radarFrame.Visible = Config.radarHud
			FnLoot.enforceHardBlacklistOnWorkspace()
			if Config.botAutoStartOnRun and not Config.afkBotEnabled then
				task.delay(1.2, function()
					if not State.unloaded and isInRun() and Config.botAutoStartOnRun and not Config.afkBotEnabled then
						FnBot.setEnabled(true)
						syncWindUIFromConfig()
					end
				end)
			end
		else
			stopFly()
			if Config.afkBotEnabled then FnBot.setEnabled(false) end
			radarFrame.Visible = false
			FnEsp.scanLobbyKeychains(true)
		end
		FnEsp.clearAllEsp()
		FnEsp.scanAndRefreshEsp()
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
				elseif k == "itemBlacklist" and type(v) == "table" then
					local map = {}
					for bk, bv in pairs(v) do
						if bv == true then map[bk] = true
						elseif type(bv) == "string" then map[bv] = true end
					end
					Config.itemBlacklist = map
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
			syncShiftLockGuard()
			if activeWindow and type(activeWindow.SetToggleKey) == "function" then
				pcall(function() activeWindow:SetToggleKey(Config.menuKey or Enum.KeyCode.RightShift) end)
			end
			if CurrentLang ~= prevLang and rebuildFn then
				task.defer(rebuildFn)
			else
				syncWindUIFromConfig()
				task.delay(0.5, function()
					if not State.unloaded then
						FnEsp.clearAllEsp()
						FnEsp.scanAndRefreshEsp()
					end
				end)
			end
		end
		return true, T("cfg_loaded") .. name
	end

	local function delete(rawName)
		if not hasFS then return false, T("cfg_nofs") end
		local name = cleanName(rawName)
		if name == "" then return false, T("cfg_empty") end
		local path = CFG_DIR .. "/" .. name .. ".json"
		local okE, ex = pcall(isfile, path)
		if okE and ex then
			local okR, raw = pcall(readfile, path)
			if okR and type(raw) == "string" and raw ~= "" and ensureDirs() then
				pcall(writefile, BACKUP_FILE, raw)
				pcall(writefile, BACKUP_NAME_FILE, name)
			end
		end
		if delfile then pcall(delfile, path) end
		if getAuto() == name then
			if delfile then pcall(delfile, AUTO_FILE) else pcall(writefile, AUTO_FILE, "") end
		end
		return true, T("cfg_deleted") .. name
	end

	local function restoreLastDeleted(rebuildFn)
		if not hasFS then return false, T("cfg_nofs") end
		local okE, ex = pcall(isfile, BACKUP_FILE)
		if not (okE and ex) then return false, T("cfg_no_backup") end
		local okR, raw = pcall(readfile, BACKUP_FILE)
		if not (okR and type(raw) == "string" and raw ~= "") then return false, T("cfg_no_backup") end
		local name = "restored"
		local okNE, nex = pcall(isfile, BACKUP_NAME_FILE)
		if okNE and nex then
			local okNR, nr = pcall(readfile, BACKUP_NAME_FILE)
			if okNR and type(nr) == "string" and cleanName(nr) ~= "" then name = cleanName(nr) end
		end
		if ensureDirs() then pcall(writefile, CFG_DIR .. "/" .. name .. ".json", raw) end
		local okL, msgL = load(name, false, rebuildFn, false)
		if okL then return true, T("cfg_restored") .. name, name end
		return false, msgL
	end

	local function importJson(rawJson, rawName, rebuildFn)
		local payload = type(rawJson) == "string" and rawJson or ""
		if payload:gsub("%s+", "") == "" and type(getclipboard) == "function" then
			local okC, clipTxt = pcall(getclipboard)
			if okC and type(clipTxt) == "string" then payload = clipTxt end
		end
		if payload:gsub("%s+", "") == "" then return false, "Empty JSON" end
		local okD, dec = pcall(function() return HttpService:JSONDecode(payload) end)
		if not okD or type(dec) ~= "table" then return false, "Invalid JSON" end
		local name = cleanName(rawName)
		if name == "" then name = "imported" end
		if ensureDirs() then
			pcall(writefile, CFG_DIR .. "/" .. name .. ".json", payload)
			local okL, msgL = load(name, false, rebuildFn, false)
			if okL then return true, T("cfg_imported") .. name, name end
			return false, msgL
		end
		-- Fallback even if executor has no filesystem: apply directly in memory!
		local prevLang = CurrentLang
		local data = type(dec.data) == "table" and dec.data or dec
		for k, v in pairs(data) do
			if Config[k] ~= nil then
				if type(v) == "table" and v.__key then
					local okK, kc = pcall(function() return Enum.KeyCode[v.__key] end)
					if okK and kc then Config[k] = kc end
				elseif k == "itemBlacklist" and type(v) == "table" then
					local map = {}
					for bk, bv in pairs(v) do
						if bv == true then map[bk] = true
						elseif type(bv) == "string" then map[bv] = true end
					end
					Config.itemBlacklist = map
				elseif type(v) == type(Config[k]) then
					Config[k] = v
				end
			end
		end
		if type(dec.__lang) == "string" and LangData[dec.__lang] then CurrentLang = dec.__lang end
		if type(dec.hud) == "table" then applyHudLayout(dec.hud) end
		applyAll()
		if CurrentLang ~= prevLang and rebuildFn then task.defer(rebuildFn) else syncWindUIFromConfig() end
		return true, T("cfg_imported") .. name, name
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
		importJson = importJson,
		delete = delete,
		restoreLastDeleted = restoreLastDeleted,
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

function FnUI.parseKeybindArg(val)
	if typeof(val) == "EnumItem" then return val end
	if type(val) == "string" and val ~= "" and val ~= "None" then
		local ok, kc = pcall(function() return Enum.KeyCode[val] end)
		if ok and kc then return kc end
	end
	return nil
end

function FnUI.getPaletteLabels()
	local out = {}
	for _, c in ipairs(EspPalette) do table.insert(out, T(c.Key)) end
	return out
end

function FnUI.findPaletteIdx(lbl)
	for i, c in ipairs(EspPalette) do
		if T(c.Key) == lbl then return i end
	end
	return 1
end

function FnUI.getBlacklistArray()
	local out = {}
	local addedAllLights = false
	for k, v in pairs(Config.itemBlacklist) do
		if v == true then
			if isAllLightsKey(k) then
				if not addedAllLights then
					addedAllLights = true
					table.insert(out, ALL_LIGHTS_LABELS[CurrentLang] or ALL_LIGHTS_LABELS.en)
				end
			else
				table.insert(out, k)
			end
		end
	end
	return out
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
	FnUI.regSync(function()
		if el and type(el.Set) == "function" then el:Set(Config[cfgKey]) end
	end)
	return el
end

function FnUI.bindDropdown(sec, opts, getValFn, onChange)
	local el = sec:Dropdown({
		Title = opts.Title,
		Values = opts.Values,
		Value = getValFn(),
		Multi = opts.Multi,
		AllowNone = opts.AllowNone,
		Callback = function(val)
			if isUiSyncGuarded() then return end
			if onChange then onChange(val) end
		end,
	})
	FnUI.regSync(function()
		if not el then return end
		local v = getValFn()
		if type(el.Select) == "function" then el:Select(v)
		elseif type(el.Set) == "function" then el:Set(v) end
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
		-- CRITICAL: Window:Destroy() kills WindUI's internal ScreenGui, so reload a fresh WindUI instance!
		local fresh = loadFreshWindUI()
		if not fresh then return end
	elseif not WindUI then
		local fresh = loadFreshWindUI()
		if not fresh then return end
	end

	local Window = WindUI:CreateWindow({
		Title = "Hadal Pressure",
		Icon = "compass",
		Author = "9icon",
		Folder = PUBLIC_DIR,
		Size = UDim2.fromOffset(610, 450),
		Transparent = true,
		Theme = Config.uiTheme or "Dark",
		Resizable = true,
		SideBarWidth = 178,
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
	State.syncGuardUntil = os.clock() + 0.45
	pcall(function()
		if type(Window.SetToggleKey) == "function" then Window:SetToggleKey(Config.menuKey or Enum.KeyCode.RightShift) end
		if type(Window.OnOpen) == "function" then Window:OnOpen(function() windOpenHint = true State.lastMenuToggleAt = os.clock() end) end
		if type(Window.OnClose) == "function" then Window:OnClose(function() windOpenHint = false State.lastMenuToggleAt = os.clock() end) end
		if type(Window.OnDestroy) == "function" then Window:OnDestroy(function() windOpenHint = false end) end
		Window:Tag({ Title = isInLobby() and "v4.7.9 • LOBBY" or "v4.7.9 • RUN", Color = isInLobby() and Color3.fromHex("#ffdc41") or Color3.fromHex("#30ff6a") })
	end)

	-- 1. VISUALS (ESP)
	local tabEsp = Window:Tab({ Title = T("tab_visuals"), Icon = "eye" })
	do
		local palLabels = FnUI.getPaletteLabels()
		local function addEspBlock(parentSec, langTitleKey, meta)
			local title = T(langTitleKey)
			FnUI.bindToggle(parentSec, title, meta.en, function() FnEsp.scanAndRefreshEsp() end)
			FnUI.bindToggle(parentSec, title .. " • " .. T("sub_dot"), meta.dot, function() FnEsp.scanAndRefreshEsp() end)
			FnUI.bindToggle(parentSec, title .. " • " .. T("sub_name"), meta.name, function() FnEsp.scanAndRefreshEsp() end)
			FnUI.bindToggle(parentSec, title .. " • " .. T("sub_dist"), meta.dist, function() FnEsp.scanAndRefreshEsp() end)
			FnUI.bindToggle(parentSec, title .. " • " .. T("sub_chams"), meta.chams, function() FnEsp.scanAndRefreshEsp() end)
			FnUI.bindDropdown(parentSec, { Title = title .. " • " .. T("sub_color"), Values = palLabels },
				function() return palLabels[Config[meta.col]] or palLabels[1] end,
				function(val) Config[meta.col] = FnUI.findPaletteIdx(val) FnEsp.scanAndRefreshEsp() end)
		end

		local secLobby = tabEsp:Section({ Title = T("sec_esp_lobby"), Opened = isInLobby() })
		addEspBlock(secLobby, "esp_cat_keychains", ESP_META.Keychain)
		FnUI.bindToggle(secLobby, T("opt_lobby_all_pickups"), "espLobbyAllPickups", function()
			FnEsp.scanLobbyKeychains(true)
			FnEsp.scanAndRefreshEsp()
		end)
		secLobby:Button({
			Title = T("opt_lobby_tp_keychain"),
			Icon = "navigation",
			Callback = function()
				local ok, msg = FnEsp.teleportToNearestLobbyKeychain()
				notifyUser("Lobby Keychains", msg, ok and "check" or "alert-triangle", 3.5)
			end,
		})
		secLobby:Button({
			Title = T("opt_lobby_rescan"),
			Icon = "refresh-cw",
			Callback = function()
				if not isInLobby() then
					notifyUser("Lobby Keychains", T("lobby_not_in"), "alert-triangle", 2.5)
					return
				end
				FnEsp.scanLobbyKeychains(true)
				FnEsp.scanAndRefreshEsp()
				local cnt = 0
				for _ in pairs(State.lobbyKeychains) do cnt = cnt + 1 end
				notifyUser("Lobby Keychains", T("lobby_kc_found") .. tostring(cnt), cnt > 0 and "check" or "info", 3)
			end,
		})

		local secMain = tabEsp:Section({ Title = T("sec_esp_main"), Opened = not isInLobby() })
		FnUI.bindToggle(secMain, T("opt_esp_master"), "espEnabled", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindToggle(secMain, T("opt_esp_fade"), "espFade", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindToggle(secMain, T("opt_esp_nofade_imp"), "espNoFadeImportant", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_maxdist"), 25, 50, 1000, "espMaxDist", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_text_size"), 1, 8, 28, "espTextSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_dot_size"), 1, 4, 24, "espDotSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_keys_text"), 1, 10, 32, "espKeysTextSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_keys_dot"), 1, 4, 28, "espKeysDotSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_doors_text"), 1, 10, 28, "espDoorsTextSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_doors_dot"), 1, 4, 24, "espDoorsDotSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_res_text"), 1, 8, 30, "espResearchTextSize", function() FnEsp.scanAndRefreshEsp() end)
		FnUI.bindSlider(secMain, T("opt_esp_res_dot"), 1, 4, 26, "espResearchDotSize", function() FnEsp.scanAndRefreshEsp() end)

		local secEnemies = tabEsp:Section({ Title = T("sec_esp_enemies"), Opened = false })
		addEspBlock(secEnemies, "esp_cat_monsters", ESP_META.Monster)
		addEspBlock(secEnemies, "esp_cat_bunnies", ESP_META.Bunny)
		addEspBlock(secEnemies, "esp_cat_bossexit", ESP_META.BossExit)

		local secObjs = tabEsp:Section({ Title = T("sec_esp_objects"), Opened = false })
		addEspBlock(secObjs, "esp_cat_generators", ESP_META.Generator)
		addEspBlock(secObjs, "esp_cat_keys", ESP_META.Key)
		addEspBlock(secObjs, "esp_cat_doors", ESP_META.Door)
		addEspBlock(secObjs, "esp_cat_locked_doors", ESP_META.LockedDoor)
		FnUI.bindToggle(secObjs, T("opt_esp_doors_side"), "espDoorsSideRooms", function() FnEsp.scanAndRefreshEsp() end)
		addEspBlock(secObjs, "esp_cat_traps", ESP_META.Trap)
		addEspBlock(secObjs, "esp_cat_lockers", ESP_META.Locker)
		addEspBlock(secObjs, "esp_cat_documents", ESP_META.Document)
		addEspBlock(secObjs, "esp_cat_research", ESP_META.Research)
		addEspBlock(secObjs, "esp_cat_gifts", ESP_META.Gift)
		addEspBlock(secObjs, "esp_cat_items", ESP_META.Item)
	end

	-- 2. SAFETY & GOD
	local tabSafe = Window:Tab({ Title = T("tab_safety"), Icon = "shield" })
	do
		local secSurv = tabSafe:Section({ Title = T("sec_survival"), Opened = true })
		FnUI.bindToggle(secSurv, T("opt_godmode"), "godMode", FnSafe.setGodMode)
		FnUI.bindToggle(secSurv, T("opt_antivoid"), "antiVoid")
		FnUI.bindToggle(secSurv, T("opt_autoresist"), "autoResist")
		FnUI.bindToggle(secSurv, T("opt_immunity"), "enemyImmunity", FnSafe.setEnemyImmunity)
		FnUI.bindToggle(secSurv, T("opt_noturrets"), "noTurrets")
		FnUI.bindToggle(secSurv, T("opt_noeyefest"), "noEyefestation", FnSafe.setNoEyefestation)
		FnUI.bindToggle(secSurv, T("opt_nosearch"), "noSearchlights", FnSafe.setNoSearchlights)
		FnUI.bindToggle(secSurv, T("opt_noimag"), "noImaginary", function(v)
			if v then FnAudio.sweepAndMuteAllSounds() FnLoot.enforceHardBlacklistOnWorkspace() end
		end)
		FnUI.bindToggle(secSurv, T("opt_infoxygen"), "infOxygen", FnSafe.setInfOxygen)
		FnUI.bindToggle(secSurv, T("opt_bypass_hotpotato"), "bypassHotPotato", FnSafe.setBypassHotPotato)
		FnUI.bindToggle(secSurv, T("opt_auto_fix_cam"), "autoFixCamera")
		secSurv:Button({
			Title = T("opt_fix_cam_btn"),
			Icon = "camera",
			Callback = function() FnSafe.fixCameraAndMovement(true) end,
		})

		local secEv = tabSafe:Section({ Title = T("sec_evasion"), Opened = true })
		FnUI.bindToggle(secEv, T("opt_mon_alert"), "monsterAlert")
		FnUI.bindToggle(secEv, T("opt_autohide"), "autoHideLocker")
		FnUI.bindSlider(secEv, T("opt_a200_dist"), 5, 40, 150, "a200LockerDist")
		FnUI.bindToggle(secEv, T("opt_avoid_sky"), "avoidSkyZone", function(v)
			if not v and State.isAvoiding then returnFromSafeZone(State.avoidSavedCF) end
		end)
		FnUI.bindToggle(secEv, T("opt_speedfly_guard"), "speedFlyGuard")
		FnUI.bindSlider(secEv, T("opt_front_spawn_dist"), 10, 80, 400, "frontSpawnDist")
		FnUI.bindSlider(secEv, T("opt_trigger_dist"), 10, 100, 700, "triggerDist")
		FnUI.bindSlider(secEv, T("opt_safe_height"), 10, 80, 700, "safeHeight")
		secEv:Button({
			Title = T("opt_unstuck_btn"),
			Icon = "corner-down-left",
			Callback = function()
				returnFromSafeZone(getSafeRoomCFrame())
				notifyUser("Hadal Pressure", T("unstuck_ok"), "check", 2.5)
			end,
		})
	end

	-- 3. AUTOMATION
	local tabAuto = Window:Tab({ Title = T("tab_auto"), Icon = "zap" })
	do
		local secBot = tabAuto:Section({ Title = T("sec_afk_bot"), Opened = true })
		FnUI.bindToggle(secBot, T("opt_afk_bot"), "afkBotEnabled", FnBot.setEnabled)
		local kbBot = secBot:Keybind({
			Title = T("opt_bot_key"),
			Value = Config.botKey and Config.botKey.Name or "F6",
			Callback = function(v)
				if isUiSyncGuarded() then return end
				Config.botKey = FnUI.parseKeybindArg(v)
			end,
		})
		FnUI.regSync(function()
			if kbBot and type(kbBot.Set) == "function" and Config.botKey then kbBot:Set(Config.botKey.Name) end
		end)
		FnUI.bindToggle(secBot, T("opt_bot_autosetup"), "botAutoSetup")
		FnUI.bindToggle(secBot, T("opt_bot_autostart"), "botAutoStartOnRun")
		FnUI.bindToggle(secBot, T("opt_bot_loot_res"), "botCollectResearch")
		FnUI.bindSlider(secBot, T("opt_bot_min_res"), 5, 5, 100, "botMinResearch")
		FnUI.bindToggle(secBot, T("opt_bot_loot_docs"), "botCollectDocuments")
		FnUI.bindToggle(secBot, T("opt_bot_loot_cb"), "botCollectCodeBreacher")
		local slDelay = secBot:Slider({
			Title = T("opt_bot_delay"),
			Step = 10,
			Value = { Min = 60, Max = 300, Default = math.floor((Config.botLootDelay or 0.11) * 1000 + 0.5) },
			Callback = function(v)
				if isUiSyncGuarded() then return end
				local n = tonumber(v)
				if n then Config.botLootDelay = n / 1000 end
			end,
		})
		FnUI.regSync(function()
			if slDelay and type(slDelay.Set) == "function" then slDelay:Set(math.floor((Config.botLootDelay or 0.13) * 1000 + 0.5)) end
		end)
		local slRoomDelay = secBot:Slider({
			Title = T("opt_bot_room_delay"),
			Step = 50,
			Value = { Min = 200, Max = 1500, Default = math.floor((Config.botRoomDelay or 0.45) * 1000 + 0.5) },
			Callback = function(v)
				if isUiSyncGuarded() then return end
				local n = tonumber(v)
				if n then Config.botRoomDelay = n / 1000 end
			end,
		})
		FnUI.regSync(function()
			if slRoomDelay and type(slRoomDelay.Set) == "function" then slRoomDelay:Set(math.floor((Config.botRoomDelay or 0.45) * 1000 + 0.5)) end
		end)
		FnUI.bindSlider(secBot, T("opt_bot_stuck"), 5, 25, 180, "botStuckTimeout")
		FnUI.bindSlider(secBot, T("opt_bot_stop_door"), 25, 0, 1000, "botStopDoor")
		FnUI.bindToggle(secBot, T("opt_bot_autosuicide"), "botAutoSuicide")
		FnUI.bindToggle(secBot, T("opt_bot_autorestart"), "botAutoRestart")
		secBot:Button({
			Title = T("opt_bot_cashout_btn"),
			Icon = "skull",
			Callback = function()
				if not isInRun() then return end
				task.spawn(FnBot.performCleanSuicide, "Manual Cashout")
			end,
		})

		local secItems = tabAuto:Section({ Title = T("sec_items_use"), Opened = false })
		FnUI.bindToggle(secItems, T("opt_inst_med_syr"), "instantMedSyringe")
		FnUI.bindToggle(secItems, T("opt_painless_syr"), "painlessSyringe")
		FnUI.bindDropdown(secItems, {
			Title = T("opt_give_item"),
			Values = { "Medkit", "HealthBoost", "SPRINT", "NeoStyk", "CodeBreacher", "NormalKeyCard", "RidgeKeyCard", "InnerKeyCard", "Flashlight", "Lantern" },
		}, function() return Config.selectedGiveItem end, function(val) Config.selectedGiveItem = tostring(val) end)
		secItems:Button({
			Title = T("opt_give_btn"),
			Icon = "package-plus",
			Callback = function()
				local target = string.lower(Config.selectedGiveItem)
				local grabbed = false
				for _, inst in ipairs(getInteractList()) do
					if not FnLoot.isShopItem(inst) then
						local dn = string.lower(tostring(inst:GetAttribute("DisplayName") or inst.Name))
						if dn:find(target, 1, true) then
							local p = getInteractPart(inst)
							local char, hrp = getRoot()
							if p and char and hrp then
								local oldCF = hrp.CFrame
								char:PivotTo(CFrame.new(p.Position + Vector3.new(0, 2.5, 0)))
								task.wait(0.1)
								FnLoot.interactWithPickupInstant(inst, hrp)
								task.wait(0.1)
								char:PivotTo(oldCF)
								grabbed = true
								break
							end
						end
					end
				end
				notifyUser("Items", grabbed and ("Grabbed: " .. Config.selectedGiveItem) or ("Not spawned on map yet: " .. Config.selectedGiveItem), grabbed and "check" or "info", 3)
			end,
		})

		local secLoot = tabAuto:Section({ Title = T("sec_autoloot"), Opened = true })
		FnUI.bindToggle(secLoot, T("opt_inst_prompts"), "instantPrompts", FnSafe.setInstantPrompts)
		FnUI.bindToggle(secLoot, T("opt_auto_loot"), "autoLoot")
		FnUI.bindSlider(secLoot, T("opt_loot_range"), 1, 6, 16, "autoLootRange")
		FnUI.bindToggle(secLoot, T("opt_loot_research"), "lootResearch")
		FnUI.bindToggle(secLoot, T("opt_loot_documents"), "lootDocuments")
		FnUI.bindToggle(secLoot, T("opt_loot_keys"), "lootKeys")
		FnUI.bindToggle(secLoot, T("opt_smart_flash"), "smartFlashlightSwap")
		FnUI.bindDropdown(secLoot, {
			Title = T("opt_item_blacklist"),
			Values = getIgnorableItemsList(),
			Multi = true,
			AllowNone = true,
		}, FnUI.getBlacklistArray, function(sel)
			Config.itemBlacklist = {}
			if type(sel) == "table" then
				for k, v in pairs(sel) do
					if v == true then Config.itemBlacklist[k] = true
					elseif type(v) == "string" then Config.itemBlacklist[v] = true end
				end
			end
			FnLoot.enforceHardBlacklistOnWorkspace()
			FnEsp.scanAndRefreshEsp()
		end)

		local secDQ = tabAuto:Section({ Title = T("sec_doors_qte"), Opened = false })
		FnUI.bindToggle(secDQ, T("opt_auto_doors"), "autoDoors")
		FnUI.bindToggle(secDQ, T("opt_auto_switches"), "autoSwitches")
		FnUI.bindToggle(secDQ, T("opt_auto_qte"), "autoQTE")
		FnUI.bindToggle(secDQ, T("opt_auto_pipes"), "autoPipePuzzle")
		secDQ:Button({
			Title = T("opt_solve_pipes_btn"),
			Icon = "cpu",
			Callback = function()
				local _, hrpP = getRoot()
				local pf = hrpP and FnLoot.findNearbyPipePuzzle(hrpP.Position, 35, true)
				if pf then
					task.spawn(FnLoot.solvePipeBoard, pf, true)
				else
					notifyUser("Pipe Solver", "No unsolved PipeBoardPuzzle nearby.", "info", 2.5)
				end
			end,
		})
		FnUI.bindToggle(secDQ, T("opt_auto_skip_start"), "autoSkipStart")
		FnUI.bindToggle(secDQ, T("opt_skip_cutscenes"), "skipBossCutscenes")
		secDQ:Button({
			Title = T("opt_skip_cutscene_btn"),
			Icon = "fast-forward",
			Callback = function() FnSafe.skipBossCutsceneNow(false) end,
		})
	end

	-- 4. MOVEMENT & WORLD
	local tabMove = Window:Tab({ Title = T("tab_move"), Icon = "gauge" })
	do
		local secM = tabMove:Section({ Title = T("sec_movement"), Opened = true })
		FnUI.bindToggle(secM, T("opt_fly"), "flyEnabled", setFlyEnabled)
		local kbFly = secM:Keybind({
			Title = T("opt_fly_key"),
			Value = Config.flyKey and Config.flyKey.Name or "X",
			Callback = function(v)
				if isUiSyncGuarded() then return end
				Config.flyKey = FnUI.parseKeybindArg(v)
			end,
		})
		FnUI.regSync(function()
			if kbFly and type(kbFly.Set) == "function" and Config.flyKey then kbFly:Set(Config.flyKey.Name) end
		end)
		FnUI.bindSlider(secM, T("opt_fly_speed"), 5, 20, 160, "flySpeed")
		FnUI.bindToggle(secM, T("opt_fly_flat"), "flyFlatMove")
		FnUI.bindToggle(secM, T("opt_walkspeed"), "walkSpeedBoost", function(v)
			if not v then
				local mc = resolveMainClient()
				if mc and mc.CameraModule then mc.CameraModule.WalkSpeed = 16 end
				local _, _, hum = getRoot()
				if hum and hum.Health > 0 and not FnSafe.isPlayerCrouching(mc) and not FnSafe.isInFirewallSequence(mc) then
					hum.WalkSpeed = 16
				end
			end
		end)
		FnUI.bindSlider(secM, T("opt_walk_val"), 1, 16, 50, "walkSpeedVal")
		FnUI.bindToggle(secM, T("opt_crouchspeed"), "crouchSpeedBoost", function(v)
			if not v then
				local mc = resolveMainClient()
				if mc and mc.CameraModule then mc.CameraModule.CrouchWalkSpeed = 10 end
			end
		end)
		FnUI.bindSlider(secM, T("opt_crouch_val"), 1, 10, 40, "crouchSpeedVal")
		FnUI.bindToggle(secM, T("opt_swimspeed"), "swimSpeedBoost", function(v)
			if not v then
				local mc = resolveMainClient()
				if mc and type(mc.Swimming) == "table" then
					mc.Swimming.SwimmingSpeed = 18
					mc.Swimming.CurrentSwimSpeed = 18
				end
			end
		end)
		FnUI.bindSlider(secM, T("opt_swim_val"), 2, 18, 110, "swimSpeedVal")
		FnUI.bindToggle(secM, T("opt_noclip"), "noClip")
		FnUI.bindToggle(secM, T("opt_third_person"), "thirdPerson", FnSafe.setThirdPerson)
		FnUI.bindSlider(secM, T("opt_third_person_dist"), 1, 4, 24, "thirdPersonDist")

		local secW = tabMove:Section({ Title = T("sec_world_audio"), Opened = true })
		FnUI.bindToggle(secW, T("opt_fullbright"), "fullbright", FnSafe.setFullbright)
		FnUI.bindToggle(secW, T("opt_bypass_restless"), "bypassRestlessDreams", FnSafe.setBypassRestlessDreams)
		FnUI.bindToggle(secW, T("opt_mute_music"), "muteMusic", function() FnAudio.sweepAndMuteAllSounds() end)
		FnUI.bindToggle(secW, T("opt_mute_loot_sfx"), "muteLootSfx", function() FnAudio.sweepAndMuteAllSounds() end)
		FnUI.bindToggle(secW, T("opt_mute_imag_sfx"), "muteImagSfx", function() FnAudio.sweepAndMuteAllSounds() end)
		FnUI.bindToggle(secW, T("opt_mute_all_nomon"), "muteAllNoMonsters", function() FnAudio.sweepAndMuteAllSounds() end)
		FnUI.bindToggle(secW, T("opt_mon_audio_boost"), "monsterAudioBoost", function() MonAudio.refreshAll() end)
		FnUI.bindSlider(secW, T("opt_mon_vol_pct"), 10, 0, 300, "monsterVolumePct", function() MonAudio.refreshAll() end)
		FnUI.bindSlider(secW, T("opt_mon_hear_dist"), 50, 200, 2000, "monsterHearDist", function() MonAudio.refreshAll() end)
		FnUI.bindToggle(secW, T("opt_mon_alert_beep"), "monsterAlertBeep", function(v) if v then MonAudio.playBeep() end end)
		FnUI.bindDropdown(secW, { Title = T("opt_mon_alert_snd"), Values = { "Beep", "Alert", "Siren" } },
			function() return Config.monsterAlertSound or "Beep" end,
			function(val) Config.monsterAlertSound = tostring(val) if Config.monsterAlertBeep then MonAudio.playBeep() end end)
		FnUI.bindSlider(secW, T("opt_mon_alert_vol"), 10, 10, 200, "monsterAlertVol")
		FnUI.bindToggle(secW, T("opt_radar_hud"), "radarHud", function(v) radarFrame.Visible = v and isInRun() end)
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
				local kc = FnUI.parseKeybindArg(v)
				if kc then
					Config.menuKey = kc
					syncShiftLockGuard()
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
		local importJsonTxt = ""
		secCfg:Input({
			Title = T("cfg_import"),
			Value = "",
			Placeholder = T("cfg_import_ph"),
			Callback = function(txt) importJsonTxt = tostring(txt or "") end,
		})
		secCfg:Button({
			Title = T("cfg_import"),
			Icon = "download",
			Callback = function()
				local ok, msg, sn = CfgSys.importJson(importJsonTxt, stripStar(typedName), function() rebuildWindUI(true) end)
				if ok and sn then selCfg = sn end
				refreshDd()
				notifyUser(T("cfg_title"), msg, ok and "check" or "alert-triangle", 3.5)
			end,
		})
		local secDanger = tabSet:Section({ Title = T("sec_cfg_danger"), Opened = false })
		local delConfirmTarget, delConfirmUntil = nil, 0
		secDanger:Button({
			Title = T("cfg_del"),
			Icon = "trash-2",
			Callback = function()
				local target = stripStar(selCfg)
				if target == "" or target == T("lbl_none") then target = stripStar(typedName) end
				if target == "" or target == T("lbl_none") then
					notifyUser(T("cfg_title"), T("cfg_empty"), "alert-triangle", 2.5)
					return
				end
				local now = os.clock()
				if delConfirmTarget ~= target or now > delConfirmUntil then
					delConfirmTarget = target
					delConfirmUntil = now + 4.0
					notifyUser(T("cfg_title"), string.format(T("cfg_del_confirm"), target), "alert-triangle", 4)
					return
				end
				delConfirmTarget = nil
				delConfirmUntil = 0
				local ok, msg = CfgSys.delete(target)
				refreshDd()
				notifyUser(T("cfg_title"), msg, "trash-2", 3)
			end,
		})
		secDanger:Button({
			Title = T("cfg_restore_last"),
			Icon = "rotate-ccw",
			Callback = function()
				local ok, msg, rn = CfgSys.restoreLastDeleted(function() rebuildWindUI(true) end)
				if ok and rn then selCfg = rn typedName = rn end
				refreshDd()
				notifyUser(T("cfg_title"), msg, ok and "check" or "alert-triangle", 3.5)
			end,
		})

		local secTools = tabSet:Section({ Title = T("sec_tools"), Opened = true })
		secTools:Button({
			Title = T("opt_scanner"),
			Icon = "terminal",
			Callback = function()
				scanWin.Visible = not scanWin.Visible
				if scanWin.Visible then
					setScannerCompact(false)
					runPressureScan()
				end
			end,
		})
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
				if ENV.__CsPressureCleanup then pcall(ENV.__CsPressureCleanup) end
			end,
		})
	end

	-- 7. CREDITS
	local tabCred = Window:Tab({ Title = T("tab_credits"), Icon = "heart" })
	do
		tabCred:Paragraph({
			Title = T("cred_by") .. ": 9icon",
			Desc = table.concat({ T("cred_l1"), T("cred_l2"), T("cred_l3"), "", T("cred_l4") }, "\n"),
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
	if keepClosed then
		task.defer(function() setMenuOpen(false) end)
	end
	if not silent then
		local kl = Config.menuKey and Config.menuKey.Name or "RightShift"
		notifyUser("Hadal Pressure", T("wind_loaded") .. kl, "compass", 4)
	end
end

-- === CLEAN UNLOAD ===
ENV.__CsPressureCleanup = function()
	State.unloaded = true
	ENV.__CsPressureNcHandler = nil
	stopLiveScanner()
	Config.avoidSkyZone = false
	Config.autoHideLocker = false
	Config.flyEnabled = false
	Config.afkBotEnabled = false
	State.botSuiciding = false
	State.botSession = (State.botSession or 0) + 1
	FnBot.setHoverHold(nil)

	for name in pairs(State.renderSteps) do
		pcall(function() RunService:UnbindFromRenderStep(name) end)
	end
	table.clear(State.renderSteps)
	restoreCursor()
	if State.origBoundKeysObj and State.origBoundKeysObj.Parent and State.origBoundKeysVal ~= nil then
		pcall(function() State.origBoundKeysObj.Value = State.origBoundKeysVal end)
	end
	stopFly()
	FnSafe.setThirdPerson(false)
	FnLoot.restoreBlockedPrompts()
	Config.muteMusic = false
	Config.muteLootSfx = false
	Config.muteImagSfx = false
	Config.muteAllNoMonsters = false
	Config.noImaginary = false
	for snd, c in pairs(soundVolLocks) do
		pcall(function() c:Disconnect() end)
		soundVolLocks[snd] = nil
	end
	for snd, c in pairs(State.soundPlayLocks) do
		pcall(function() c:Disconnect() end)
		State.soundPlayLocks[snd] = nil
	end
	for inst, c in pairs(searchlightAttrLocks) do
		pcall(function() c:Disconnect() end)
		searchlightAttrLocks[inst] = nil
	end
	for obj, conns in pairs(State.fogPropLocks) do
		if type(conns) == "table" then
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end
		State.fogPropLocks[obj] = nil
	end
	for snd, vol in pairs(State.origSoundVol) do
		if snd and snd.Parent then pcall(function() snd.Volume = vol end) end
	end
	table.clear(State.origSoundVol)

	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
	end
	if cursorGui and cursorGui.Parent then cursorGui:Destroy() end

	FnEsp.clearAllEsp()
	FnSafe.setGodMode(false)
	FnSafe.setEnemyImmunity(false)
	FnSafe.syncAntiRagdollRemotes()
	FnSafe.setInfOxygen(false)
	FnSafe.setBypassHotPotato(false)
	FnSafe.setBypassRestlessDreams(false)
	FnSafe.setFullbright(false)
	FnSafe.setInstantPrompts(false)

	local char, hrp, hum = getRoot()
	if State.isAvoiding then
		local dest = State.avoidSavedCF or State.lastGroundedCF or getSafeRoomCFrame()
		State.isAvoiding = false
		State.avoidSavedCF = nil
		if dest and char and hrp then
			pcall(function()
				hrp.Anchored = false
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				char:PivotTo(dest)
				hrp.CFrame = dest
			end)
		end
	end
	setSafeStabilizer(hrp, false)
	if State.safePad and State.safePad.Parent then pcall(function() State.safePad:Destroy() end) end
	if hum and hum.Health > 0 and Config.walkSpeedBoost then pcall(function() hum.WalkSpeed = 16 end) end
	for p, orig in pairs(State.savedCollide) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
	end
	table.clear(State.savedCollide)

	local mc = resolveMainClient()
	if mc then
		mc.CantOverrideCFrame = false
		if mc.CameraModule then mc.CameraModule.WalkSpeed = 16 mc.CameraModule.CrouchWalkSpeed = 10 end
		if type(mc.Swimming) == "table" then mc.Swimming.SwimmingSpeed = 18 mc.Swimming.CurrentSwimSpeed = 18 end

		if State.origHooks.genSound then mc.GenerateSound = State.origHooks.genSound end
		if State.origHooks.eyeHooks and mc.LocalEntities and mc.LocalEntities.List then
			for entName, fnMap in pairs(State.origHooks.eyeHooks) do
				if type(mc.LocalEntities.List[entName]) == "table" then
					for fnName, origFn in pairs(fnMap) do mc.LocalEntities.List[entName][fnName] = origFn end
				end
			end
		elseif State.origHooks.eyefest and mc.LocalEntities and mc.LocalEntities.List and mc.LocalEntities.List.Eyefestation then
			mc.LocalEntities.List.Eyefestation.new = State.origHooks.eyefest
		end
		if State.origHooks.eden and mc.LocalEdentree then mc.LocalEdentree.raycastEdentree = State.origHooks.eden end
		if State.origHooks.fish and mc.LocalFish then mc.LocalFish.AttackFunction = State.origHooks.fish end
		if State.origHooks.atmosFns and type(mc.AtmosphereManage) == "table" then
			for k, fn in pairs(State.origHooks.atmosFns) do mc.AtmosphereManage[k] = fn end
		end
		if State.origHooks.imagNew and type(mc.ImaginaryFriend) == "table" then mc.ImaginaryFriend.new = State.origHooks.imagNew end
		if State.origHooks.localDmgFns and type(mc.LocalDamage) == "table" then
			for k, fn in pairs(State.origHooks.localDmgFns) do mc.LocalDamage[k] = fn end
		end
		if mc.LocalEntities and mc.LocalEntities.List then
			if State.origHooks.localEntDirect then
				for k, fn in pairs(State.origHooks.localEntDirect) do
					mc.LocalEntities.List[k] = fn
				end
			end
			if State.origHooks.localEntFns then
				for entName, fnMap in pairs(State.origHooks.localEntFns) do
					if type(mc.LocalEntities.List[entName]) == "table" then
						for k, fn in pairs(fnMap) do mc.LocalEntities.List[entName][k] = fn end
					end
				end
			end
		end
		if State.origHooks.goodPeopleFire and type(mc.AttackedByGoodPeople) == "table" then
			mc.AttackedByGoodPeople.Fire = State.origHooks.goodPeopleFire
		elseif State.origHooks.goodPeopleFn then
			mc.AttackedByGoodPeople = State.origHooks.goodPeopleFn
		end
		if State.origHooks.fixMgFns and type(mc.FixMiniGame) == "table" then
			for k, fn in pairs(State.origHooks.fixMgFns) do mc.FixMiniGame[k] = fn end
		end
	end

	for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
	table.clear(State.connections)
	table.clear(State.damageRemotes)
	table.clear(State.genFailRemotes)
	table.clear(State.changeHealthRemotes)
	table.clear(State.hookedMainClients)
	table.clear(State.genWatched)
	table.clear(State.lockCooldown)
	table.clear(State.failedKeypadCodes)
	table.clear(State.failedKeypadCounts)
	table.clear(State.switchCooldown)
	table.clear(State.pickupCooldown)
	if screenGui and screenGui.Parent then screenGui:Destroy() end
end

do
	local autoName = CfgSys.getAuto()
	if autoName and autoName ~= "" then
		CfgSys.load(autoName, true, nil, true)
	end
	rebuildWindUI(false)
	if autoName and autoName ~= "" then
		task.defer(function()
			if not State.unloaded then
				CfgSys.applyAll()
			end
		end)
	end
end

if isInRun() and Workspace.CurrentCamera and Workspace.CurrentCamera.CameraType == Enum.CameraType.Custom then
	pcall(function() Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable end)
end

print("[Hadal Pressure v4.7.9 | WindUI] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
