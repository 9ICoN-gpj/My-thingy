if _G.__CsGuiCleanup then
	pcall(_G.__CsGuiCleanup)
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Tween = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local LocalizationService = game:GetService("LocalizationService")

local _getupvalues = (debug and debug.getupvalues) or getupvalues
local _getconstants = (debug and debug.getconstants) or getconstants
local _islclosure = islclosure or (function(f) return type(f) == "function" end)
local _getfenv = getfenv

local VIM = nil
pcall(function()
	VIM = game:GetService("VirtualInputManager")
end)

local GUI_NAME = "CsGuiEmpty"
local CONTACT_PLATFORM = "Telegram"
local CONTACT_HANDLE = "@mi_sonik"
local CONTACT_URL = "https://t.me/mi_sonik"
local localPlayer = Players.LocalPlayer

local Theme = {
	Accent = Color3.fromRGB(255, 255, 255),
	Accent2 = Color3.fromRGB(200, 200, 200),
	Main = Color3.fromRGB(12, 12, 12),
	Child = Color3.fromRGB(18, 18, 18),
	Control = Color3.fromRGB(24, 24, 24),
	Dim = Color3.fromRGB(150, 150, 150),
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(255, 75, 75),
	Green = Color3.fromRGB(90, 230, 130),
	Amber = Color3.fromRGB(255, 195, 75),
}

local TraderColors = {
	{ Key = "col_pink", Fill = Color3.fromRGB(255, 85, 220), Outline = Color3.fromRGB(255, 185, 240) },
	{ Key = "col_orange", Fill = Color3.fromRGB(255, 145, 50), Outline = Color3.fromRGB(255, 210, 150) },
	{ Key = "col_cyan", Fill = Color3.fromRGB(60, 235, 255), Outline = Color3.fromRGB(175, 245, 255) },
	{ Key = "col_yellow", Fill = Color3.fromRGB(255, 230, 80), Outline = Color3.fromRGB(255, 245, 180) },
	{ Key = "col_white", Fill = Color3.fromRGB(245, 245, 245), Outline = Color3.fromRGB(255, 255, 255) },
	{ Key = "col_green", Fill = Color3.fromRGB(85, 245, 150), Outline = Color3.fromRGB(185, 255, 210) },
}

local FarmModes = { "Teleport", "Tween", "Walk" }
local ParryKeys = { "F", "RMB", "Q", "E", "R", "V" }
local SuperTriggerModes = { "Auto", "AfterParry", "ManualKey" }

-- === ЛОКАЛИЗАЦИЯ (RU / EN / UA — АВТООПРЕДЕЛЕНИЕ ПО ЯЗЫКУ ROBLOX, ИНАЧЕ EN) ===
local function detectInitialLang()
	local loc = ""
	pcall(function()
		if localPlayer and type(localPlayer.LocaleId) == "string" and localPlayer.LocaleId ~= "" then
			loc = string.lower(localPlayer.LocaleId)
		elseif LocalizationService and type(LocalizationService.RobloxLocaleId) == "string" then
			loc = string.lower(LocalizationService.RobloxLocaleId)
		end
	end)
	local prefix = loc:sub(1, 2)
	if prefix == "uk" or prefix == "ua" then
		return "uk"
	elseif prefix == "ru" then
		return "ru"
	end
	return "en"
end
local CurrentLang = detectInitialLang()

local LangData = {
	ru = {
		tab_visuals = "Визуал",
		tab_combat = "Бой",
		tab_misc = "Разное",
		tab_guide = "Гайд",
		tab_credits = "Авторы",

		grp_esp = "Подсветка (ESP)",
		grp_world = "Мир и радар",
		grp_combat_parry = "Парирование",
		grp_combat_super = "Супер-удар (КМ)",
		grp_gameplay = "Фарм и движение",
		grp_interface = "Интерфейс",

		opt_enabled = "Включить ESP",
		opt_scrap = "Металлолом (Scrap)",
		opt_items = "Предметы (Items)",
		opt_skilltower = "Башня скиллов",
		opt_killer = "Киллер",
		opt_trader = "Торговец",
		opt_shop = "Магазин (Спавн)",
		opt_bandits = "Бандиты",
		opt_mimics = "Мимики",
		opt_rare = "Редкий моб (25%)",

		sub_dot = "Точка",
		sub_names = "Названия",
		sub_dist = "Дистанция",
		sub_fade = "Тускнеть вдали",
		sub_maxdist = "Макс. дальность",
		sub_spawners = "Спавнеры",
		sub_blacklist = "Игнор предметов",
		sub_chams = "Контур (ест FPS)",
		sub_color = "Цвет",
		sub_alert = "Уведомление",

		opt_tablet = "Радар (как Tablet)",
		sub_alertdist = "Тревога (метры)",
		opt_fullbright = "Полная яркость",
		opt_nofog = "Убрать туман",
		opt_nokillerzoom = "Убрать зум на киллера",
		sub_zoom_align = "Откл. Camera.Align",
		sub_zoom_fov = "Блок зума FOV",
		sub_zoom_antiyank = "Блок поворота камеры",
		sub_zoom_effects = "Глушить Effects (Scream)",
		sub_zoom_noshake = "Убрать тряску камеры",
		sub_zoom_mutesnd = "Убрать звук скримера",
		opt_antidelusion = "Анти-Delusion (25%)",
		opt_mutechase = "Убрать музыку погони",
		sub_chase_keepfight = "Оставлять в бою",
		sub_chase_dist = "Дистанция боя",
		opt_limbalert = "Тревога конечностей",
		sub_limbpct = "Порог тревоги",
		sub_limbalways = "Показывать всегда",

		opt_autoparry = "Авто-парирование",
		sub_parryrange = "Дальность удара",
		sub_parrykey = "Кнопка блока",
		sub_parrydelay = "Задержка реакции",
		sub_parryhold = "Удержание блока",
		sub_parrycd = "КД между блоками",
		opt_autoequip = "Автовыбор оружия",
		sub_equipdist = "Дистанция киллера",

		opt_autosuper = "Авто супер-анимация",
		sub_supermode = "Способ запуска",
		sub_superclicks = "Нажатий КМ",
		sub_superint = "Интервал КМ",
		sub_superkey = "Кнопка серии КМ",

		opt_instpickup = "Мгновенный сбор",
		opt_instbandage = "Ускорение бинта (+30%)",
		opt_infinv = "Дубликаты в инвентаре",
		opt_autocollect = "Автоподбор скрапа",
		sub_range = "Радиус подбора",
		sub_col_delay = "Интервал E",
		sub_col_hold = "Зажатие E",
		sub_col_prompts = "По промпту игры",
		sub_onscreen = "Только на экране",
		opt_autofarm = "АФК фарм скрапа",
		sub_mode = "Режим движения",
		sub_delay = "Пауза (Delay)",
		sub_safekiller = "Бояться врагов",
		sub_aimcam = "Поворот камеры",
		sub_safeheight = "Высота сейв-зоны",
		opt_infstam = "Беск. стамина",
		sub_stam_run = "Бег (Sprint)",
		sub_stam_jump = "Прыжки (2 вида)",
		sub_stam_swing = "Удары оружием",
		sub_stam_parry = "Блок / Парирование",
		sub_stam_lock = "Держать 100% всегда",

		opt_menukey = "Клавиша меню",
		opt_mobilebtn = "Кнопка CS на экране",
		opt_configs = "Сетапы (Конфиги)",
		opt_scanner = "Встроенный сканер",
		opt_resetui = "Сбросить позиции окон",
		opt_unload = "Выгрузить скрипт",

		cfg_title = "СЕТАПЫ (КОНФИГИ)",
		cfg_placeholder = "Имя сетапа...",
		cfg_save = "Сохранить",
		cfg_copy = "Копир.",
		cfg_copied = "Конфиг скопирован в буфер!",
		cfg_load = "Загрузить",
		cfg_del = "Удал.",
		cfg_empty = "Пока нет сохранённых сетапов",
		cfg_nofs = "Экзекутор не поддерживает сохранение файлов",
		cfg_saved = "Сохранено: ",
		cfg_loaded = "Загружено: ",
		cfg_deleted = "Удалено: ",
		cfg_auto_on = "Автозагрузка: ",
		cfg_auto_off = "Автозагрузка снята",

		lbl_none = "Нет",
		lbl_selected = "выбрано",
		lbl_presskey = "Нажми...",
		lbl_inf = "Беск.",

		col_pink = "Розовый",
		col_orange = "Оранжевый",
		col_cyan = "Голубой",
		col_yellow = "Жёлтый",
		col_white = "Белый",
		col_green = "Изумрудный",

		hud_time = "ВРЕМЯ",
		hud_calm = "СПОКОЙНО",
		hud_hunt = "ОХОТА",
		hud_killer = "КИЛЛЕР",
		hud_rare = "ИВЕНТ",
		hud_rare_wait = "Обычная ночь",
		hud_rare_soon = "АКТИВНО:",
		hud_rare_live = "DELUSION!",
		hud_none = "Нет",
		limb_warn = "БЛОК / БИНТ!",
		limb_ok = "КОНЕЧНОСТИ: OK",
		limb_nodata = "КОНЕЧНОСТИ: ожидание...",
		limb_head = "Голова",
		limb_torso = "Торс",
		limb_larm = "Л.Рука",
		limb_rarm = "П.Рука",
		limb_lleg = "Л.Нога",
		limb_rleg = "П.Нога",

		esp_skilltower = "Башня скиллов",
		esp_killer = "Киллер",
		esp_trader = "Торговец",
		esp_shop = "Магазин (Спавн)",
		esp_bandit = "Бандит",
		esp_mimic = "Мимик",
		esp_rare = "РЕДКИЙ",

		alert_rare_title = "ПОЯВИЛСЯ РЕДКИЙ МОБ (25%)!",
		alert_rare_sub = "Обнаружен на карте: ",

		cred_for = "Разработан для",
		cred_by = "Разработали",
		cred_l1 = "Данный скрипт разработан мощной командой из двух человек — @buaag и 9icon.",
		cred_l2 = "В проект вложены время, старания и немного нервных клеток.",
		cred_l3 = "А в качестве оплаты мы всегда рады вашим комплиментам и отзывам о том, какие же мы молодцы!",
		cred_contact_hint = "Оставить комплимент / связь",
		cred_copied = "✓ Скопировано: ",
		cred_l4 = "❤️ Отдельная благодарность семпайчику (9icon) за доверие!",
		cred_l5 = "❤️ Отдельная благодарность оппайчику (@buaag) за время и старания!",
	},

	en = {
		tab_visuals = "Visuals",
		tab_combat = "Combat",
		tab_misc = "Misc",
		tab_guide = "Guide",
		tab_credits = "Credits",

		grp_esp = "Highlights (ESP)",
		grp_world = "World & Radar",
		grp_combat_parry = "Parrying",
		grp_combat_super = "Super Attack (MMB)",
		grp_gameplay = "Farm & Movement",
		grp_interface = "Interface",

		opt_enabled = "Enable ESP",
		opt_scrap = "Scrap",
		opt_items = "Items",
		opt_skilltower = "Skill Tower",
		opt_killer = "Killer",
		opt_trader = "Trader",
		opt_shop = "Shop (Spawn)",
		opt_bandits = "Bandits",
		opt_mimics = "Mimics",
		opt_rare = "Rare Entity (25%)",

		sub_dot = "Dot",
		sub_names = "Names",
		sub_dist = "Distance",
		sub_fade = "Fade When Far",
		sub_maxdist = "Max Distance",
		sub_spawners = "Spawners",
		sub_blacklist = "Ignore Items",
		sub_chams = "Glow Body (FPS)",
		sub_color = "Color",
		sub_alert = "Spawn Alert",

		opt_tablet = "Tablet Radar HUD",
		sub_alertdist = "Danger Distance",
		opt_fullbright = "Fullbright",
		opt_nofog = "No Fog",
		opt_nokillerzoom = "No Killer Cam Zoom",
		sub_zoom_align = "Disable Camera.Align",
		sub_zoom_fov = "Block FOV Zoom",
		sub_zoom_antiyank = "Block Camera Yank",
		sub_zoom_effects = "Mute Effects (Scream)",
		sub_zoom_noshake = "Remove Camera Shake",
		sub_zoom_mutesnd = "Mute Scare Sound",
		opt_antidelusion = "Anti-Delusion (25%)",
		opt_mutechase = "Mute Chase Music",
		sub_chase_keepfight = "Keep When Fighting",
		sub_chase_dist = "Fight Distance",
		opt_limbalert = "Limb Health Alert",
		sub_limbpct = "Alert Threshold",
		sub_limbalways = "Always Show",

		opt_autoparry = "Auto Parry",
		sub_parryrange = "Trigger Range",
		sub_parrykey = "Parry Key",
		sub_parrydelay = "Reaction Delay",
		sub_parryhold = "Block Hold",
		sub_parrycd = "Parry Cooldown",
		opt_autoequip = "Auto-Equip Weapon",
		sub_equipdist = "Killer Distance",

		opt_autosuper = "Auto Super Finisher",
		sub_supermode = "Trigger Mode",
		sub_superclicks = "MMB Clicks",
		sub_superint = "Click Interval",
		sub_superkey = "Manual Burst Key",

		opt_instpickup = "Instant Pickup",
		opt_instbandage = "Faster Bandage (+30%)",
		opt_infinv = "Allow Item Duplicates",
		opt_autocollect = "Auto Collect Scrap",
		sub_range = "Pickup Range",
		sub_col_delay = "E Interval",
		sub_col_hold = "E Hold Time",
		sub_col_prompts = "Use Game Prompt",
		sub_onscreen = "Only On Screen",
		opt_autofarm = "AFK Farm Scrap",
		sub_mode = "Move Mode",
		sub_delay = "Pause (Delay)",
		sub_safekiller = "Avoid Enemies",
		sub_aimcam = "Aim Camera",
		sub_safeheight = "Safe Zone Height",
		opt_infstam = "Infinite Stamina",
		sub_stam_run = "Sprint / Run",
		sub_stam_jump = "Jumps (Both)",
		sub_stam_swing = "Weapon Swings",
		sub_stam_parry = "Block / Parry",
		sub_stam_lock = "Lock Full 100%",

		opt_menukey = "Menu Hotkey",
		opt_mobilebtn = "On-Screen CS Button",
		opt_configs = "Configs (Setups)",
		opt_scanner = "Built-in Scanner",
		opt_resetui = "Reset Window Positions",
		opt_unload = "Unload Script",

		cfg_title = "CONFIGS (SETUPS)",
		cfg_placeholder = "Setup name...",
		cfg_save = "Save",
		cfg_copy = "Copy",
		cfg_copied = "Config copied to clipboard!",
		cfg_load = "Load",
		cfg_del = "Del",
		cfg_empty = "No saved setups yet",
		cfg_nofs = "Executor does not support file saving",
		cfg_saved = "Saved: ",
		cfg_loaded = "Loaded: ",
		cfg_deleted = "Deleted: ",
		cfg_auto_on = "Auto-load: ",
		cfg_auto_off = "Auto-load cleared",

		lbl_none = "None",
		lbl_selected = "selected",
		lbl_presskey = "Press key...",
		lbl_inf = "Inf",

		col_pink = "Pink",
		col_orange = "Orange",
		col_cyan = "Cyan",
		col_yellow = "Yellow",
		col_white = "White",
		col_green = "Emerald",

		hud_time = "TIME",
		hud_calm = "CALM",
		hud_hunt = "HUNT",
		hud_killer = "KILLER",
		hud_rare = "EVENT",
		hud_rare_wait = "Normal",
		hud_rare_soon = "ACTIVE:",
		hud_rare_live = "DELUSION!",
		hud_none = "None",
		limb_warn = "BLOCK / BANDAGE!",
		limb_ok = "LIMBS: OK",
		limb_nodata = "LIMBS: waiting...",
		limb_head = "Head",
		limb_torso = "Torso",
		limb_larm = "L.Arm",
		limb_rarm = "R.Arm",
		limb_lleg = "L.Leg",
		limb_rleg = "R.Leg",

		esp_skilltower = "Skill Tower",
		esp_killer = "Killer",
		esp_trader = "Trader",
		esp_shop = "Shop (Spawn)",
		esp_bandit = "Bandit",
		esp_mimic = "Mimic",
		esp_rare = "RARE",

		alert_rare_title = "RARE NIGHT ENTITY SPAWNED (25%)!",
		alert_rare_sub = "Detected on map: ",

		cred_for = "Developed for",
		cred_by = "Developed by",
		cred_l1 = "This script was built by a mighty team of two — @buaag and 9icon.",
		cred_l2 = "Time, effort, and a few brain cells went into this project.",
		cred_l3 = "As payment, we are always happy to receive your compliments and feedback on how great we did!",
		cred_contact_hint = "Leave a compliment / contact",
		cred_copied = "✓ Copied: ",
		cred_l4 = "❤️ Special thanks to senpai (9icon) for the trust!",
		cred_l5 = "❤️ Special thanks to oppai-chik (@buaag) for the time and effort!",
	},

	uk = {
		tab_visuals = "Візуал",
		tab_combat = "Бій",
		tab_misc = "Різне",
		tab_guide = "Гайд",
		tab_credits = "Автори",

		grp_esp = "Підсвітка (ESP)",
		grp_world = "Світ і радар",
		grp_combat_parry = "Парирування",
		grp_combat_super = "Супер-удар (СКМ)",
		grp_gameplay = "Фарм і рух",
		grp_interface = "Інтерфейс",

		opt_enabled = "Увімкнути ESP",
		opt_scrap = "Металобрухт (Scrap)",
		opt_items = "Предмети (Items)",
		opt_skilltower = "Вежа скілів",
		opt_killer = "Кілер",
		opt_trader = "Торговець",
		opt_shop = "Магазин (Спавн)",
		opt_bandits = "Бандити",
		opt_mimics = "Міміки",
		opt_rare = "Рідкісний моб (25%)",

		sub_dot = "Крапка",
		sub_names = "Назви",
		sub_dist = "Дистанція",
		sub_fade = "Тьмяніти вдалині",
		sub_maxdist = "Макс. дальність",
		sub_spawners = "Спавнери",
		sub_blacklist = "Ігнор предметів",
		sub_chams = "Контур (їсть FPS)",
		sub_color = "Колір",
		sub_alert = "Сповіщення",

		opt_tablet = "Радар (як Tablet)",
		sub_alertdist = "Тривога (метри)",
		opt_fullbright = "Повна яскравість",
		opt_nofog = "Прибрати туман",
		opt_nokillerzoom = "Прибрати зум на кілера",
		sub_zoom_align = "Вимк. Camera.Align",
		sub_zoom_fov = "Блок зуму FOV",
		sub_zoom_antiyank = "Блок повороту камери",
		sub_zoom_effects = "Глушити Effects (Scream)",
		sub_zoom_noshake = "Прибрати тряску камери",
		sub_zoom_mutesnd = "Прибрати звук скрімера",
		opt_antidelusion = "Анти-Delusion (25%)",
		opt_mutechase = "Прибрати музику погоні",
		sub_chase_keepfight = "Залишати в бою",
		sub_chase_dist = "Дистанція бою",
		opt_limbalert = "Тривога кінцівок",
		sub_limbpct = "Поріг тривоги",
		sub_limbalways = "Показувати завжди",

		opt_autoparry = "Авто-парирування",
		sub_parryrange = "Дальність удару",
		sub_parrykey = "Кнопка блоку",
		sub_parrydelay = "Затримка реакції",
		sub_parryhold = "Утримання блоку",
		sub_parrycd = "КД між блоками",
		opt_autoequip = "Автовибір зброї",
		sub_equipdist = "Дистанція кілера",

		opt_autosuper = "Авто супер-анімація",
		sub_supermode = "Спосіб запуску",
		sub_superclicks = "Кліків СКМ",
		sub_superint = "Інтервал СКМ",
		sub_superkey = "Кнопка серії СКМ",

		opt_instpickup = "Миттєвий збір",
		opt_instbandage = "Прискорення бинта (+30%)",
		opt_infinv = "Дублікати в інвентарі",
		opt_autocollect = "Автопідбір скрапу",
		sub_range = "Радіус підбору",
		sub_col_delay = "Інтервал E",
		sub_col_hold = "Затиск E",
		sub_col_prompts = "За промптом гри",
		sub_onscreen = "Тільки на екрані",
		opt_autofarm = "АФК фарм скрапу",
		sub_mode = "Режим руху",
		sub_delay = "Пауза (Delay)",
		sub_safekiller = "Уникати ворогів",
		sub_aimcam = "Поворот камери",
		sub_safeheight = "Висота сейв-зони",
		opt_infstam = "Нескінч. стаміна",
		sub_stam_run = "Біг (Sprint)",
		sub_stam_jump = "Стрибки (2 види)",
		sub_stam_swing = "Удари зброєю",
		sub_stam_parry = "Блок / Парирування",
		sub_stam_lock = "Тримати 100% завжди",

		opt_menukey = "Клавіша меню",
		opt_mobilebtn = "Кнопка CS на екрані",
		opt_configs = "Сетапи (Конфіги)",
		opt_scanner = "Вбудований сканер",
		opt_resetui = "Скинути позиції вікон",
		opt_unload = "Вивантажити скрипт",

		cfg_title = "СЕТАПИ (КОНФІГИ)",
		cfg_placeholder = "Назва сетапу...",
		cfg_save = "Зберегти",
		cfg_copy = "Копія",
		cfg_copied = "Конфіг скопійовано в буфер!",
		cfg_load = "Завантаж.",
		cfg_del = "Видал.",
		cfg_empty = "Поки немає збережених сетапів",
		cfg_nofs = "Екзекутор не підтримує збереження файлів",
		cfg_saved = "Збережено: ",
		cfg_loaded = "Завантажено: ",
		cfg_deleted = "Видалено: ",
		cfg_auto_on = "Автозавантаження: ",
		cfg_auto_off = "Автозавантаження знято",

		lbl_none = "Нічого",
		lbl_selected = "обрано",
		lbl_presskey = "Натисни...",
		lbl_inf = "Неск.",

		col_pink = "Рожевий",
		col_orange = "Помаранчевий",
		col_cyan = "Блакитний",
		col_yellow = "Жовтий",
		col_white = "Білий",
		col_green = "Смарагдовий",

		hud_time = "ЧАС",
		hud_calm = "СПОКІЙНО",
		hud_hunt = "ПОЛЮВАННЯ",
		hud_killer = "КІЛЕР",
		hud_rare = "ІВЕНТ",
		hud_rare_wait = "Звичайна ніч",
		hud_rare_soon = "АКТИВНО:",
		hud_rare_live = "DELUSION!",
		hud_none = "Немає",
		limb_warn = "БЛОК / БИНТ!",
		limb_ok = "КІНЦІВКИ: OK",
		limb_nodata = "КІНЦІВКИ: очікування...",
		limb_head = "Голова",
		limb_torso = "Торс",
		limb_larm = "Л.Рука",
		limb_rarm = "П.Рука",
		limb_lleg = "Л.Нога",
		limb_rleg = "П.Нога",

		esp_skilltower = "Вежа скілів",
		esp_killer = "Кілер",
		esp_trader = "Торговець",
		esp_shop = "Магазин (Спавн)",
		esp_bandit = "Бандит",
		esp_mimic = "Мімік",
		esp_rare = "РІДКІСНИЙ",

		alert_rare_title = "З'ЯВИВСЯ РІДКІСНИЙ МОБ (25%)!",
		alert_rare_sub = "Виявлено на мапі: ",

		cred_for = "Розроблено для",
		cred_by = "Розробили",
		cred_l1 = "Цей скрипт розроблено потужною командою з двох людей — @buaag та 9icon.",
		cred_l2 = "У проєкт вкладені час, старання та трохи нервових клітин.",
		cred_l3 = "А як оплату ми завжди раді вашим компліментам та відгукам про те, які ж ми молодці!",
		cred_contact_hint = "Залишити комплімент / зв'язок",
		cred_copied = "✓ Скопійовано: ",
		cred_l4 = "❤️ Окрема подяка семпайчику (9icon) за довіру!",
		cred_l5 = "❤️ Окрема подяка оппайчику (@buaag) за час і старання!",
	},
}

local GuideTopics = {
	{
		id = "esp_base",
		title = { ru = "Как работает подсветка (ESP)", en = "How ESP Works", uk = "Як працює підсвітка (ESP)" },
		body = {
			ru = "ESP показывает важные объекты, лут и врагов сквозь стены на неограниченной дистанции (MaxDistance = 0).\n\n• Включить ESP — главный рубильник. Пока он выключен, никакие метки не отображаются.\n• Кнопка «•••» справа от каждой строки открывает подробные настройки:\n  - Точка: аккуратный цветной кружок на объекте.\n  - Названия: подпись объекта над маркером.\n  - Дистанция: точное расстояние в метрах до цели.\n  - Контур (ест FPS): полная цветная обводка 3D-модели (Highlight). Красиво, но на слабом ПК может просаживать FPS вблизи.\n\n• Важно про дальность >300–450м (StreamingEnabled):\n  Сервер Roblox в этой игре использует StreamingEnabled — выгружает части далёких моделей с клиента. Скрипт обходит это максимально возможно: снимает ограничение дальности отрисовки (∞), читает координаты пустых моделей через WorldPivot (GetPivot), запоминает последние координаты Магазина, Башни скиллов, Торговца и Киллера и ставит клиентский якорь до их обратной прогрузки. Но если сервер ещё вообще не прислал объект клиенту (например, моб заспавнился на другом конце карты в 800м), движок Roblox не передаёт его данные до приближения.",
			en = "ESP shows loot, landmarks, and enemies through walls at unlimited render distance (MaxDistance = 0).\n\n• Enable ESP — master switch. Nothing is drawn while this is off.\n• The '•••' button next to each row opens detailed settings:\n  - Dot: small colored circle on the target.\n  - Names: text label above the marker.\n  - Distance: distance in meters/studs to the target.\n  - Glow Body (FPS): full 3D Highlight silhouette. Looks great, but may lower FPS up close on weak PCs.\n\n• Note on >300–450m range (StreamingEnabled):\n  The game uses Roblox StreamingEnabled, which streams out distant parts. The script maximizes range by setting infinite Billboard distance, reading streamed-out Model coordinates via WorldPivot (GetPivot), and caching last-known positions for Shop, Skill Tower, Trader, and Killer with client anchors until they stream back in.",
			uk = "ESP показує важливі об'єкти, лут і ворогів крізь стіни на необмеженій дистанції (MaxDistance = 0).\n\n• Увімкнути ESP — головний перемикач. Поки він вимкнений, жодні мітки не відображаються.\n• Кнопка «•••» праворуч від кожного рядка відкриває детальні налаштування:\n  - Крапка: невеликий кольоровий маркер на об'єкті.\n  - Назви: підпис об'єкта над маркером.\n  - Дистанція: точна відстань у метрах до цілі.\n  - Контур (їсть FPS): повна 3D-підсвітка моделі. Гарно виглядає, але на слабкому ПК може знижувати FPS поблизу.\n\n• Про дальність >300–450м (StreamingEnabled):\n  Гра використовує Roblox StreamingEnabled. Скрипт знімає ліміт дальності (∞), читає координати вивантажених моделей через WorldPivot (GetPivot) і запам'ятовує останні координати Магазину, Вежі скілів, Торговця й Кілера до їхньої повторної прогрузки.",
		},
	},
	{
		id = "scrap_items",
		title = { ru = "Металлолом и Предметы", en = "Scrap & Items ESP", uk = "Металобрухт та Предмети" },
		body = {
			ru = "Показывает скрап и все предметы на земле и в спавнерах (включая вложенное оружие вроде Sword, DualAxe, Katana, Spear, Shovel, Bat, Bandage, Soda, Bag и т.д.). Как только предмет подбирают — метка сразу исчезает.\n\nНастройки внутри «•••»:\n• Точка / Названия / Дистанция — что именно рисовать на луте.\n• Тускнеть вдали — близкий лут яркий и крупный, далёкий становится мелким и полупрозрачным.\n• Макс. дальность (50m – Беск.) — скрывает всё, что дальше выбранной дистанции. Поставь максимум («Беск.»), чтобы видеть все прогруженные предметы без обрезки.\n• Спавнеры (у Предметов) — показывать заводские точки спавна на карте или только вещи, выброшенные игроками (Drops).\n• Игнор предметов — отметь ненужный лут (например Flashlight), и он перестанет подсвечиваться.",
			en = "Tracks scrap and all items on the ground and spawners (including nested weapons like Sword, DualAxe, Katana, Spear, Shovel, Bat, Bandage, Soda, Bag). Markers vanish as soon as an item is picked up.\n\nInside '•••':\n• Dot / Names / Distance — choose what to show on loot.\n• Fade When Far — nearby loot stays bright, distant loot shrinks and fades.\n• Max Distance (50m – Inf) — hides loot beyond this distance. Set to Inf to show all streamed loot.\n• Spawners (Items) — toggle map spawners vs. player drops.\n• Ignore Items — check clutter items (like Flashlight) to hide them.",
			uk = "Показує скрап і всі предмети на землі та в спавнерах (включно з вкладеною зброєю на кшталт Sword, DualAxe, Katana, Spear, Shovel, Bat, Bandage, Soda, Bag). Щойно предмет підбирають — мітка одразу зникає.\n\nНалаштування в «•••»:\n• Крапка / Назви / Дистанція — що саме малювати на луті.\n• Тьмяніти вдалині — близький лут яскравий, далекий стає дрібним і напівпрозорим.\n• Макс. дальність (50m – Неск.) — приховує все далі заданої відстані. Став «Неск.», щоб бачити все прогружене.\n• Спавнери (у Предметів) — чи показувати стандартні точки спавну, чи лише викинуті речі.\n• Ігнор предметів — познач непотрібні речі (наприклад Flashlight), щоб приховати їх.",
		},
	},
	{
		id = "enemies",
		title = { ru = "Киллер, Торговец, Магазин, NPC", en = "Killer, Trader, Shop & NPCs", uk = "Кілер, Торговець, Магазин, NPC" },
		body = {
			ru = "Отдельные метки на всех существ и ключевые точки карты (у каждой есть «•••» с Точкой, Названием, Дистанцией и Контуром):\n\n• Башня скиллов — фиолетовая метка на башню прокачки. С первой секунды берет точные координаты из MapLandmarks и не пропадает на любой дистанции.\n• Киллер — главный монстр (красная метка). Работает на бесконечной дистанции отрисовки, поддерживает чтение WorldPivot и запоминает последнюю точку, если модель временно выгрузилась.\n• Торговец — бродячий торговец (Dealer). В «•••» можно сменить цвет (розовый, белый, оранжевый, голубой и др.). Показывает текущую или последнюю известную позицию днём (плюс ориентир DealerPos).\n• Магазин (Спавн) — стационарный магазин на спавне (изумрудный по умолчанию, цвет меняется в «•••»). С первой секунды берет координаты из MapLandmarks и виден с любого конца карты.\n• Бандиты — оранжевые метки на враждебных бандитов (мирные NPC вроде квестодателя, Shopkeeper и ботов-выживших игнорируются).\n• Мимики — розовые метки на двойников игроков во время ивента Mimic.\n• Редкий моб (25%) — ловит Delusion и ночные ивенты. В «•••» есть «Уведомление» (верхний баннер при появлении).",
			en = "Dedicated trackers for all NPCs and landmarks (each has '•••' for Dot, Names, Distance, Glow Body):\n\n• Skill Tower — purple marker with cached coordinates so it never disappears when streamed out.\n• Killer — red marker on Monster with infinite Billboard range, WorldPivot fallback, and brief last-known memory.\n• Trader — roaming Dealer NPC with customizable color inside '•••' and cached daytime position.\n• Shop (Spawn) — spawn shop marker with customizable color and permanent coordinate cache.\n• Bandits — orange markers on hostile bandits (friendly NPCs and survivor bots are ignored).\n• Mimics — highlights player clones during the Mimic event.\n• Rare Entity (25%) — tracks Delusion and night events, with a 'Spawn Alert' banner toggle inside '•••'.",
			uk = "Окремі мітки на всіх істот і ключові точки мапи (у кожної є «•••» з Крапкою, Назвою, Дистанцією та Контуром):\n\n• Вежа скілів — фіолетова мітка із запам'ятовуванням координат.\n• Кілер — червона мітка на монстра з нескінченною дальністю відмальовки, підтримкою WorldPivot та пам'яттю останньої точки.\n• Торговець — мандрівний Dealer зі зміною кольору в «•••» та кешем позиції вдень.\n• Магазин (Спавн) — стаціонарний магазин на спавні зі зміною кольору та постійним кешем координат.\n• Бандити — помаранчеві мітки на ворожих бандитів (мирні NPC та боти-виживші ігноруються).\n• Міміки — рожеві мітки на двійників під час івенту Mimic.\n• Рідкісний моб (25%) — ловить Delusion та нічні івенти, має банер сповіщення в «•••».",
		},
	},
	{
		id = "tablet_world",
		title = { ru = "Радар, Зум, Музыка, Конечности", en = "Radar, Zoom, Music & Limbs", uk = "Радар, Зум, Музика, Кінцівки" },
		body = {
			ru = "Вкладка «Визуал → Мир и радар»:\n\n• Радар (как Tablet) — перетаскиваемая плашка времени, фазы (СПОКОЙНО / ОХОТА), дистанции до киллера со стрелкой (▲ к тебе, ▼ от тебя) и активных ивентов / Delusion.\n  - Тревога (метры) в «•••»: если киллер ближе этого расстояния (по умолчанию 150м), рамка краснеет, а АФК-фарм избегает эту зону.\n• Полная яркость — убирает темноту ночью без пролагов.\n• Убрать туман — очищает видимость по всей карте.\n• Убрать зум на киллера — включает Fearless и убирает принудительный зум/поворот при встрече с монстром (без поломки супер-удара и Glory Kill). В «•••»:\n  - Откл. Camera.Align: отключает скрипт наводки CameraModule.Align (держи выкл., если в 1-м лице видно своё тело при беге).\n  - Блок зума FOV: автоматически берёт твой родной FOV игры (FovMultiplier) и не даёт камере сжиматься при встрече с киллером (без рывков и конфликтов).\n  - Блок поворота камеры: не даёт игре принудительно дёргать взгляд на монстра.\n  - Глушить Effects (Scream): отключает ивенты Seen/PreChase/Peak/Scream (не трогая Cutscene и UnSeen).\n  - Убрать тряску камеры: отключает CameraShaker, Shaker и CameraModule.Shaking.\n  - Убрать звук скримера: глушит противный звук обнаружения/зума киллера (Character.Head.Spotted, Character.Client.seen, PartForSounds.In/Out, Effects.Focus/SFX/Sound), сохраняя все боевые звуки ударов, парирования и супер-ударов.\n• Анти-Delusion (25%) — отключает DelusionClient, глушит DelusionEncounter, убирает красного чёрта (25%) и его FOV-эффекты.\n• Убрать музыку погони — напрямую перехватывает игровой модуль Music (Start/Chase/Stop) и глушит музыку погони, когда ты не дерёшься с киллером. В «•••»:\n  - Оставлять в бою: возвращает музыку, когда ты сам подошёл к киллеру.\n  - Дистанция боя (15–150м): радиус, в котором музыка включается для боя.\n• Тревога конечностей — показывает ВСЕ 6 частей тела (HD, TR, LA, RA, LL, RL) с цветовой индикацией (белый 100%, жёлтый <100%, оранжевый <=60%, жирный мигающий красный <=порога).\n  - Умная проверка на отрубленные конечности (0%): если конечность уже оторвана (0%), её невозможно восстановить бинтом, поэтому она спокойно выделяется отдельным приглушённым бордово-сиреневым цветом (0%) и НЕ вызывает бесконечное мигание плашки. Тревога «⚠ БЛОК / БИНТ!» мигает только для живых конечностей (>0%), которые ещё можно спасти.\n  - Порог тревоги (%) и Показывать всегда в «•••».",
			en = "Found in 'Visuals → World & Radar':\n\n• Tablet Radar HUD — draggable timer, phase (CALM / HUNT), Killer distance + arrow (▲ approaching, ▼ moving away), and active events / Delusion. Includes Danger Distance slider inside '•••'.\n• Fullbright & No Fog — clear night visibility without map-loading lag.\n• No Killer Cam Zoom — enables Fearless and blocks forced killer zoom/yank without breaking Super Attacks or Glory Kill. Inside '•••':\n  - Disable Camera.Align (keep OFF if first-person body shows while sprinting).\n  - Block FOV Zoom: auto-tracks your native game FOV and prevents forced zoom-in without jitter.\n  - Block Camera Yank, Mute Effects (Scream), Remove Camera Shake, Mute Scare Sound (silences zoom/scare SFX while keeping all hit/parry/super sounds).\n• Anti-Delusion (25%) — disables DelusionClient, blocks DelusionEncounter, and removes the 25% red demon.\n• Mute Chase Music — hooks RS.Modules.Music directly to silence chase music when far, with 'Keep When Fighting' & 'Fight Distance' inside '•••'.\n• Limb Health Alert — shows ALL 6 limbs (HD, TR, LA, RA, LL, RL) color-coded (white 100%, yellow <100%, orange <=60%, bold flashing red <=threshold). Severed limbs (0%) are shown calmly in muted crimson-pink and NEVER trigger endless flashing — only living limbs (>0%) below your threshold flash the warning.",
			uk = "Вкладка «Візуал → Світ і радар»:\n\n• Радар (як Tablet) — перетягувана плашка часу, фази, дистанції до кілера зі стрілкою та активних івентів / Delusion.\n• Повна яскравість та Прибрати туман — чиста видимість вночі без лагів.\n• Прибрати зум на кілера — вмикає Fearless і блокує примусовий зум/поворот без поломки супер-удару й Glory Kill. У «•••»:\n  - Вимк. Camera.Align (тримай вимк., якщо в 1-й особі видно власне тіло на бігу).\n  - Блок зуму FOV: автоматично читає базовий FOV гри без ривків.\n  - Блок повороту камери, Глушити Effects (Scream), Прибрати тряску, Прибрати звук скрімера (глушить лише звук зуму/виявлення, зберігаючи звуки ударів і парі).\n• Анти-Delusion (25%) — вимикає DelusionClient, глушить DelusionEncounter і прибирає червоного чорта (25%).\n• Прибрати музику погоні — напряму перехоплює RS.Modules.Music і глушить музику вдалині, залишаючи її в бою (налаштовується в «•••»).\n• Тривога кінцівок — показує ВСІ 6 кінцівок з кольоровою підсвіткою. Відірвані кінцівки (0%) спокійно виділяються приглушеним бордово-бузковим кольором і НЕ змушують плашку нескінченно блимати; тривога спрацьовує лише для живих кінцівок (>0%), які ще можна перев'язати.",
		},
	},
	{
		id = "combat",
		title = { ru = "Бой: Перфект-блок, Оружие, Супер", en = "Combat: Perfect Parry & Super", uk = "Бій: Перфект-блок, Зброя, Супер" },
		body = {
			ru = "• Авто-парирование — отслеживает реальные анимации ударов киллера (AnimationPlayed) без гонки потоков и двойных нажатий, точно соблюдая заданную задержку для стабильного Перфект-блока (который почти не тратит прочность оружия и открывает супер-удар).\n  - Дальность удара (6–30m): радиус срабатывания блока (обычно 16–20m).\n  - Кнопка блока: клавиша парирования (по умолчанию F).\n  - Задержка реакции (0–500ms): пауза от начала замаха киллера до нажатия F. Для стабильного Перфект-блока подбери под свой пинг сервера: на EU (40–60ms) обычно 25–80ms, на US (130–160ms) меньше — 0–40ms. Чем точнее попадание в момент удара, тем чаще Перфект-блок вместо обычного.\n  - Удержание блока (50–500ms): сколько держать F (обычно 140–200ms).\n  - КД между блоками (150–1500ms): минимальная пауза между срабатываниями.\n\n• Автовыбор оружия (работает при включённом Авто-пари или Авто-супер):\n  - Если оружие СЛОМАЛОСЬ — сразу достаёт следующее лучшее (Katana → DualAxe → Sword → Spear → Shovel → Bat) или кулаки.\n  - Если ты сам убрал оружие или держишь бинт/соду/кулаки — руки не трогает, пока киллер далеко.\n  - Дистанция киллера (20–200m) в «•••»: если руки пустые и киллер ближе этой дистанции, достанет оружие автоматически.\n\n• Авто супер-анимация (КМ) — автоматически прокликивает среднюю кнопку мыши (MMB) при PerfectParry (окно защиты камеры 3.2с, чтобы анимация не ломалась):\n  - Способ запуска: Auto (ловит PerfectParry), AfterParry (после авто-пари), ManualKey (по кнопке, по умолчанию Z).\n  - Нажатий КМ (2–5x) и Интервал КМ (30–120ms).",
			en = "• Auto Parry — tracks Monster attack animations cleanly with zero race-condition or double-tap jitter, honoring your exact Reaction Delay for consistent Perfect Parries (minimal weapon durability loss + Super Attack opening).\n  - Trigger Range (6–30m), Parry Key (F default), Reaction Delay (0–500ms: tune to server ping — ~25–80ms on EU, ~0–40ms on US), Block Hold (140–200ms), Parry Cooldown.\n• Auto-Equip Weapon — swaps to next best intact weapon when yours breaks, or pulls weapon out when hands are empty and Killer enters Killer Distance.\n• Auto Super Finisher (MMB) — sends MMB burst on PerfectParry (Auto / AfterParry / ManualKey), with camera protection during finishers.",
			uk = "• Авто-парирування — точно відстежує анімації ударів кілера без подвійних спрацьовувань і точно дотримується Затримки реакції для стабільного Перфект-блоку (майже не ламає зброю та відкриває супер-удар).\n  - Дальність удару, Кнопка блоку (F), Затримка реакції (під свій пінг: EU ~25–80ms, US ~0–40ms), Утримання блоку, КД.\n• Автовибір зброї — бере наступну цілу зброю при поломці або коли руки порожні, а кілер ближче заданої дистанції.\n• Авто супер-анімація (СКМ) — автоматично проклікує СКМ при PerfectParry із захистом камери.",
		},
	},
	{
		id = "autofarm",
		title = { ru = "Бинт, Дубликаты, Автосбор, Фарм", en = "Bandage, Duplicates & Farm", uk = "Бинт, Дублікати, Автозбір, Фарм" },
		body = {
			ru = "• Мгновенный сбор — обнуляет 3-секундное удержание на скрапе (CollectionHoldTime = 0).\n• Ускорение бинта (+30%) — разгоняет анимацию перевязки (Viewmodel + Character + ToolAnimationCompletion), сокращая время хила примерно на 20–30% (быстрее не пропускает серверный таймер игры).\n• Дубликаты в инвентаре — снимает клиентский запрет и замок Locked на одинаковые предметы (можно носить по 2+ бинта, 2+ биты и т.д. в рамках твоих слотов). Само количество слотов (3/5 или 4/6 с пассом) проверяется сервером и расширить его с клиента нельзя.\n\n• Автоподбор скрапа — сам жмёт E при пробегании мимо скрапа. В «•••»: Радиус подбора (3–15m), Интервал E (25–250ms), Зажатие E (10–100ms), По промпту игры (ActivePrompts), Только на экране.\n• АФК фарм скрапа — умный автофарм с защитой от падений (FallHit/Ragdoll) и от всех врагов:\n  - Анти-падение: на время Teleport/Tween отключает Freefall/FallingDown и ступенчато спускает персонажа без урона от падения.\n  - Анти-рэгдолл: если тебя сбили с ног (Ragdolled / Downed / Stunned), фарм сразу встаёт на паузу, не дёргает тело (конечности остаются целы), ждёт пока персонаж встанет и продолжает сбор сам.\n  - Бояться врагов (Киллер + Бандиты 40м + Мимики 60м): если враг подошёл близко — сначала телепортирует к безопасному скрапу максимально далеко от врагов, не прерывая фарм даже на соло-сервере.\n  - Режимы: Teleport (вертикальная постановка над скрапом без заморозки), Tween (плавный вертикальный полёт над рельефом), Walk (бег ногами с автопрыжком).\n  - Небесная сейв-зона (+24м по умолчанию, 16–45м в «•••»): удерживает в воздухе ТОЛЬКО когда на карте нет безопасного скрапа; каждые 0.1с проверяет новый скрап, плавно спускается и сразу продолжает сбор.",
			en = "• Instant Pickup — removes the 3s hold timer on scrap (CollectionHoldTime = 0).\n• Faster Bandage (+30%) — speeds up bandage animations (Viewmodel + Character + ToolAnimationCompletion) for ~20–30% faster healing (the server enforces its own minimum heal timer).\n• Allow Item Duplicates — removes client duplicate locks so you can carry multiple Bandages, Bats, etc. within your slot limit (slot count 3/5 or 4/6 is server-enforced).\n\n• Auto Collect Scrap — automatically presses E as you run past scrap. Inside '•••': Pickup Range (3–15m), E Interval, E Hold Time, Use Game Prompt (ActivePrompts), Only On Screen.\n• AFK Farm Scrap — full-map scrap farm with Anti-Fall, Anti-Ragdoll, and All-Enemy avoidance:\n  - Anti-Fall: disables Freefall/FallingDown during Teleport/Tween and uses stepped descent so height changes never cause FallHit/Ragdoll.\n  - Anti-Ragdoll: pauses immediately if knocked down (Ragdolled / Downed / Stunned) without tearing limbs, waits until you get back up, then resumes automatically.\n  - Avoid Enemies (Killer + Bandits 40m + Mimics 60m): teleports to the safest scrap furthest from threats first, keeping solo farming uninterrupted.\n  - Modes: Teleport (upright placement without freezing), Tween (smooth upright flight above terrain), Walk (normal running with auto-jump).\n  - Sky Safe Zone (+24m default, 16–45m in '•••'): holds you safely in the air ONLY when no safe scrap exists, checks every 0.1s, and smoothly descends when scrap spawns.",
			uk = "• Миттєвий збір — прибирає 3-секундне утримання на скрапі (CollectionHoldTime = 0).\n• Прискорення бинта (+30%) — прискорює анімацію перев'язки (Viewmodel + Character + ToolAnimationCompletion) приблизно на 20–30% (швидше не дає серверний таймер гри).\n• Дублікати в інвентарі — знімає клієнтську заборону й замок Locked на однакові предмети (можна носити 2+ бинти, бити тощо в межах твоїх слотів; кількість слотів 3/5 або 4/6 перевіряє сервер).\n\n• Автопідбір скрапу — сам тисне E, коли ти пробігаєш повз скрап (налаштування в «•••»).\n• АФК фарм скрапу — розумний автофарм із захистом від падінь і всіх ворогів:\n  - Анти-падіння: вимикає Freefall/FallingDown під час Teleport/Tween і спускає ступінчасто без шкоди від падіння.\n  - Анти-регдол: якщо тебе збили з ніг (Ragdolled / Downed / Stunned), фарм одразу стає на паузу, не смикає тіло, чекає поки встанеш і сам продовжує збір.\n  - Уникати ворогів (Кілер + Бандити 40м + Міміки 60м): спочатку телепортує до безпечного скрапу максимально далеко від ворогів.\n  - Режими: Teleport, Tween, Walk.\n  - Небесна сейв-зона (+24м за замовчуванням, 16–45м у «•••»): тримає в повітрі ЛИШЕ коли на мапі немає безпечного скрапу, перевіряє кожні 0.1с і плавно спускається за новим скрапом.",
		},
	},
	{
	id = "configs_layout",
		title = { ru = "Сетапы, Позиции плашек, Стамина", en = "Configs, Window Layout & Stamina", uk = "Сетапи, Позиції вікон, Стаміна" },
		body = {
			ru = "• Беск. стамина — напрямую работает с RS.Statistics.<Игрок>.Stamina. В «•••» можно отдельно отключать трату на Бег, Прыжки (2 вида), Удары оружием, Блок/Парирование или включить «Держать 100% всегда».\n\n• Сетапы (Конфиги) — хранятся в папке экзекутора workspace/CsGuiConfigs:\n  - Сохранить: записывает ВСЕ галочки, слайдеры, цвета, клавиши, чёрный список, язык И позиции всех 6 плашек.\n  - Загрузить: мгновенно применяет сетап вместе с сохранёнными позициями плашек.\n  - ★ (Автозагрузка): автоматически загружает этот сетап при каждом запуске скрипта.\n  - Копир.: копирует JSON сетапа в буфер обмена.\n\n• Запоминание ВСЕХ плашек (автоматически):\n  Запоминаются ВСЕ 6 окон: Кнопка CS, Главное меню, Плашка времени и ивентов (Радар), Плашка конечностей, Плашка логов (Сканер) и Окно сетапов. Как только ты перетащил и отпустил любую плашку — её координаты сразу сохраняются в _layout.json И автоматически обновляются внутри твоего активного/автозагруженного сетапа, чтобы при следующем заходе все плашки сами встали ровно по своим местам! Кнопка «Сбросить позиции окон» возвращает их по умолчанию.\n\n• Автоопределение языка — при первом запуске скрипт сам определяет язык Roblox игрока (RU / UA, для всех остальных — EN); переключить язык вручную можно в любой момент внизу слева.\n• Клавиша меню / Кнопка CS / Выгрузить скрипт — управление меню и чистый выход с возвратом всех настроек игры.",
			en = "• Infinite Stamina — configurable zero drain for Sprint, Jumps, Swings, Parry, or Lock 100%.\n• Configs (Setups) — saved in workspace/CsGuiConfigs with Save, Load, Copy JSON, Delete, and ★ Auto-Load.\n• Automatic Window Position Saving — remembers ALL 6 panels (CS button, Main menu, Tablet Radar, Limbs HUD, Scanner/Logs, Configs) in _layout.json AND auto-syncs them into your active/auto-loaded preset whenever you drag any panel. Use 'Reset Window Positions' to restore defaults.\n• Auto Language Detection — automatically picks EN / RU / UA on first launch based on your Roblox locale (and can be switched anytime at the bottom-left).",
			uk = "• Нескінч. стаміна — вибіркове вимкнення витрати на Біг, Стрибки, Удари, Блок або фіксація 100%.\n• Сетапи (Конфіги) — зберігаються у workspace/CsGuiConfigs (Зберегти, Завантажити, ★ Автозавантаження, Копія, Видалити).\n• Автовизначення мови — при першому запуску скрипт сам підбирає мову (UA / RU / EN за замовчуванням), а внизу зліва її завжди можна перемкнути.\n• Автозбереження позицій ВСІХ 6 плашок — Кнопка CS, Меню, Радар (час/івенти), Кінцівки, Сканер (логи) та Сетапи автоматично зберігаються у _layout.json і синхронізуються в активний сетап після кожного перетягування.",
		},
	},
	{
		id = "bug_report",
		title = { ru = "Нашли баг? (Встроенный сканер)", en = "Found a Bug? (Built-in Scanner)", uk = "Знайшли баг? (Вбудований сканер)" },
		body = {
			ru = "В скрипт встроен диагностический сканер, который помогает быстро находить и чинить любые баги после обновлений игры.\n\nКак отправить баг-репорт разработчику (@mi_sonik в Telegram):\n1. Открой вкладку «Разное → Интерфейс» и нажми «Встроенный сканер».\n2. Выбери нужный режим:\n  • SCAN NOW — если баг уже виден прямо сейчас (например, не подсвечивается предмет/моб, сломались конечности, стамина или ESP). Нажми и дождись надписи «Scan done!».\n  • START LIVE — если баг происходит в действии (например, дёрнулась камера на киллере, прошёл лишний звук скримера, не сработало парирование или супер-удар). Нажми START LIVE, поймай этот момент в игре и сразу переходи к шагу 3.\n3. Нажми «COPY LOG» — полный лог автоматически скопируется в буфер обмена (и сохранится в workspace/cs_combat_log.txt).\n4. Отправь этот лог и пару слов о том, что случилось, в Telegram: @mi_sonik (ссылка есть во вкладке «Авторы»).\n\nЧем точнее лог, тем быстрее выйдет фикс!",
			en = "The script includes a built-in diagnostic scanner so we can quickly track down and fix any bugs after game updates.\n\nHow to submit a bug report (Telegram: @mi_sonik):\n1. Go to 'Misc → Interface' and click 'Built-in Scanner'.\n2. Pick the right mode:\n  • SCAN NOW — if the bug is already happening right now (missing ESP target, broken limbs HUD, stamina, or new game items). Wait until it says 'Scan done!'.\n  • START LIVE — if the bug happens during an action (camera yank/zoom, scare sound, missed parry, or super finisher). Press START LIVE, reproduce the issue once in-game, then go to step 3.\n3. Click 'COPY LOG' — the full log is copied to your clipboard (and saved to workspace/cs_combat_log.txt).\n4. Send the log + a short note about what happened to @mi_sonik on Telegram (link is in the Credits tab).\n\nLogs make fixing bugs 10x faster!",
			uk = "У скрипт вбудовано діагностичний сканер, який дозволяє швидко знаходити й виправляти будь-які баги після оновлень гри.\n\nЯк надіслати баг-репорт розробнику (Telegram: @mi_sonik):\n1. Відкрий вкладку «Різне → Інтерфейс» і натисни «Вбудований сканер».\n2. Обери режим:\n  • SCAN NOW — якщо баг видно прямо зараз (не підсвічується предмет/моб, зламалися кінцівки, стаміна або ESP). Дочекайся напису «Scan done!».\n  • START LIVE — якщо баг трапляється під час дії (смикнулась камера, пробився звук скрімера, не спрацювало парі або супер-удар). Натисни START LIVE, відтвори момент у грі й переходь до кроку 3.\n3. Натисни «COPY LOG» — повний лог автоматично скопіюється в буфер обміну (та збережеться у workspace/cs_combat_log.txt).\n4. Надішли цей лог і короткий опис проблеми в Telegram: @mi_sonik (посилання є у вкладці «Автори»).\n\nЗ логом ми пофіксимо баг у рази швидше!",
		},
	},
}

local function T(key)
	local pack = LangData[CurrentLang] or LangData.en
	return pack[key] or LangData.en[key] or key
end

local LangListeners = {}
local function onLangChange(fn)
	table.insert(LangListeners, fn)
	pcall(fn)
end

local function setLanguage(code)
	if not LangData[code] then return end
	CurrentLang = code
	for _, fn in ipairs(LangListeners) do
		pcall(fn)
	end
end

-- === КОНФИГ И СОСТОЯНИЕ ===
local Config = {
	espEnabled = false,

	scrapEnabled = false,
	scrapDot = true,
	scrapDist = true,
	scrapFade = true,
	scrapMaxDist = 350,

	itemsEnabled = false,
	itemsDot = true,
	itemsNames = false,
	itemsDist = true,
	itemsFade = true,
	itemsSpawners = true,
	itemsMaxDist = 450,
	itemBlacklist = {},

	skillTowerEnabled = false,
	skillTowerDot = true,
	skillTowerNames = true,
	skillTowerDist = true,
	skillTowerChams = false,

	killerEnabled = false,
	killerDot = true,
	killerNames = true,
	killerDist = true,
	killerChams = false,

	traderEnabled = false,
	traderDot = true,
	traderNames = true,
	traderDist = true,
	traderChams = false,
	traderColorIdx = 1,

	shopEnabled = false,
	shopDot = true,
	shopNames = true,
	shopDist = true,
	shopChams = false,
	shopColorIdx = 6,

	banditsEnabled = false,
	banditsDot = true,
	banditsNames = true,
	banditsDist = true,
	banditsChams = false,

	mimicsEnabled = false,
	mimicsDot = true,
	mimicsNames = true,
	mimicsDist = true,
	mimicsChams = false,

	rareEnabled = false,
	rareDot = true,
	rareNames = true,
	rareDist = true,
	rareChams = false,
	rareAlert = true,

	tabletHud = false,
	killerAlertDist = 150,
	fullbright = false,
	noFog = false,
	noKillerZoom = false,
	noZoomDisableAlign = false,
	noZoomLockFov = true,
	noZoomAntiYank = true,
	noZoomMuteEffects = true,
	noZoomNoShake = true,
	noZoomMuteSound = true,
	antiDelusion = false,
	muteChaseMusic = false,
	chaseMusicKeepInFight = true,
	chaseMusicFightDist = 45,
	limbAlert = false,
	limbAlertPct = 30,
	limbAlwaysShow = false,

	autoParry = false,
	autoEquipWeapon = true,
	autoEquipRange = 100,
	parryRange = 16,
	parryKeyIdx = 1, -- F
	parryDelayMs = 100,
	parryHoldMs = 220,
	parryCooldownMs = 300,

	autoSuper = false,
	superModeIdx = 1, -- Auto
	superClicks = 3,
	superIntervalMs = 55,
	superManualKey = Enum.KeyCode.Z,

	instantPickup = false,
	instantBandage = false,
	infInventory = false,
	autoCollectScrap = false,
	autoCollectRange = 6,
	autoCollectDelayMs = 50,
	autoCollectHoldMs = 25,
	autoCollectUsePrompts = true,
	autoCollectOnScreen = false,

	autoFarmScrap = false,
	farmModeIdx = 1,
	farmDelayMs = 300,
	farmSafeKiller = true,
	farmAimCam = true,
	farmSafeHeight = 24,

	infStamina = false,
	staminaRun = true,
	staminaJump = true,
	staminaSwing = true,
	staminaParry = true,
	staminaLock = false,

	menuKey = Enum.KeyCode.RightShift,
	showMobileBtn = true,
}

local State = {
	isOpen = false,
	sliderDragging = false,
	waitingKeybind = false,
	activePopupClose = nil,
	connections = {},
	unloaded = false,
	savedMouseBehavior = nil,
	savedMouseIcon = nil,
	cursorConn = nil,
	lastParryTime = 0,
	lastSuperTime = 0,
	inSuperUntil = 0,
	farmAimActive = false,
	delusionUntil = 0,
	lastRareAlertTime = 0,
	cachedShopPos = nil,
	cachedSkillTowerPos = nil,
	shopAnchorPart = nil,
}

local function getPlayerStatsFolder()
	if not localPlayer then return nil end
	local statsRoot = ReplicatedStorage:FindFirstChild("Statistics")
	return statsRoot and statsRoot:FindFirstChild(localPlayer.Name) or nil
end

local function isPlayerInFinisher()
	if os.clock() < (State.inSuperUntil or 0) then return true end
	local st = getPlayerStatsFolder()
	if not st then return false end
	local fin = st:FindFirstChild("Finishing")
	local ufin = st:FindFirstChild("UnderFinishing")
	local cut = st:FindFirstChild("InCutscene")
	return (fin and fin:IsA("BoolValue") and fin.Value == true)
		or (ufin and ufin:IsA("BoolValue") and ufin.Value == true)
		or (cut and cut:IsA("BoolValue") and cut.Value == true)
end

local function isPlayerIncapacitated(hum)
	local st = getPlayerStatsFolder()
	if st then
		for _, flagName in ipairs({ "Ragdolled", "Downed", "Stunned", "Finishing", "UnderFinishing", "InCutscene", "Mash" }) do
			local f = st:FindFirstChild(flagName)
			if f and f:IsA("BoolValue") and f.Value == true then
				return true, flagName
			end
		end
		local inv = st:FindFirstChild("Inventory")
		if inv and inv:IsA("BoolValue") and inv.Value == false then
			return true, "InventoryDisabled"
		end
	end
	if hum and hum.Parent then
		if hum.Health <= 0 or hum.PlatformStand or hum.Sit then
			return true, "HumanoidLocked"
		end
		local hs = hum:GetState()
		if hs == Enum.HumanoidStateType.Ragdoll
			or hs == Enum.HumanoidStateType.FallingDown
			or hs == Enum.HumanoidStateType.Physics
			or hs == Enum.HumanoidStateType.Dead then
			return true, tostring(hs)
		end
	end
	return false, nil
end

-- Сброс старого __namecall хука от предыдущих версий (чтобы не просаживал FPS)
_G.__CsNamecallActive = nil

local ControlRegistry = {}
local function bindControl(cfgKey, handle)
	if cfgKey and handle and type(handle.Set) == "function" then
		ControlRegistry[cfgKey] = handle
	end
	return handle
end

local function addConn(conn)
	if conn then
		table.insert(State.connections, conn)
	end
	return conn
end

local function attachGuiSafely(gui)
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
		local existing = parent:FindFirstChild(GUI_NAME)
		if existing then pcall(function() existing:Destroy() end) end
		local ok = pcall(function() gui.Parent = parent end)
		if ok and gui.Parent == parent then return parent end
	end
	return nil
end

local function getPlayerRoot()
	local char = localPlayer and localPlayer.Character
	if not char then return nil, nil, nil end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local function getPlayerPos()
	local char, hrp = getPlayerRoot()
	if hrp then return hrp.Position end
	if char then
		local ok, pivot = pcall(function() return char:GetPivot().Position end)
		return ok and pivot or nil
	end
	return nil
end

local function getVisiblePart(item)
	if not item or not item.Parent then return nil end
	if item:IsA("BasePart") then
		return item.Transparency < 0.99 and item or nil
	end
	-- Сначала пробуем видимый Handle/PrimaryPart (Main у Scrap и HumanoidRootPart у мобов всегда Transparency=1!)
	local preferred = item:FindFirstChild("Handle")
		or (item:IsA("Model") and item.PrimaryPart)
		or item:FindFirstChild("Main")
		or item:FindFirstChild("HumanoidRootPart")
	if preferred and preferred:IsA("BasePart") and preferred.Transparency < 0.99 then
		return preferred
	end
	-- Быстрый проход по прямым детям (мгновенно находит Scrap [MeshPart] и простые предметы)
	for _, ch in ipairs(item:GetChildren()) do
		if ch:IsA("BasePart") and ch.Transparency < 0.99 then
			return ch
		end
	end
	-- Полный проход по всем потомкам: находит Sword / DualAxe / Katana, у которых MeshPart вложен в Handle или Folder!
	for _, d in ipairs(item:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			return d
		end
	end
	return nil
end

local function getAnyPart(item)
	if not item or not item.Parent then return nil end
	if item:IsA("BasePart") then return item end
	local preferred = item:FindFirstChild("HumanoidRootPart")
		or item:FindFirstChild("Head")
		or item:FindFirstChild("UpperTorso")
		or item:FindFirstChild("Torso")
		or (item:IsA("Model") and item.PrimaryPart)
	if preferred and preferred:IsA("BasePart") then return preferred end
	return item:FindFirstChildWhichIsA("BasePart", true)
end

local function getModelPosition(item)
	if not item or not item.Parent then return nil end
	local part = getAnyPart(item)
	if part then return part.Position end
	if item:IsA("Model") then
		local ok, cf = pcall(function() return item:GetPivot() end)
		if ok and typeof(cf) == "CFrame" then
			local p = cf.Position
			if p.Magnitude > 1 then return p end
		end
	end
	local pg = item:GetAttribute("PatrolGoal")
	if typeof(pg) == "Vector3" and pg.Magnitude > 1 then
		return pg
	end
	return nil
end

local function isRealPlayerCharacter(model)
	if not model then return false end
	if Players:GetPlayerFromCharacter(model) then return true end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character == model then return true end
	end
	return false
end

local friendlyNpcCache = setmetatable({}, { __mode = "k" })

local function isFriendlyNpc(model)
	if not model then return true end
	local cached = friendlyNpcCache[model]
	if cached ~= nil then return cached end

	local res = false
	if model:GetAttribute("ProtectedKeeper") == true or model:GetAttribute("BanditQuestGiver") == true or model:GetAttribute("SurvivorBot") == true then
		res = true
	else
		local nm = model.Name
		if nm == "Dealer" or nm == "SeasonKeeper" or nm == "Shopkeeper" or nm == "DistressedQuestNPC" then
			res = true
		else
			local low = string.lower(nm)
			if low:find("dealer", 1, true) or low:find("trader", 1, true) or low:find("shop", 1, true)
				or low:find("merchant", 1, true) or low:find("vendor", 1, true) or low:find("pass", 1, true)
				or low:find("season", 1, true) or low:find("quest", 1, true) or low:find("keeper", 1, true)
				or low:find("guide", 1, true) or low:find("reward", 1, true) or low:find("lobby", 1, true) then
				res = true
			else
				local map = Workspace:FindFirstChild("Map")
				if map and model:IsDescendantOf(map) then
					res = true
				else
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Dialog") then
							res = true
							break
						end
					end
				end
			end
		end
	end
	friendlyNpcCache[model] = res
	return res
end

local function isBanditModel(model)
	if not model or not model:IsA("Model") or isRealPlayerCharacter(model) or isFriendlyNpc(model) then
		return false
	end
	if model:GetAttribute("BanditQuestId") ~= nil or model:GetAttribute("BanditState") ~= nil
		or model:GetAttribute("BanditAvatar") ~= nil or model:GetAttribute("IsBandit") == true then
		return true
	end
	local low = string.lower(model.Name)
	if low:find("bandit", 1, true) or low:find("raider", 1, true) then
		return true
	end
	return false
end

local function isMimicEventActive()
	local cfg = ReplicatedStorage:FindFirstChild("Configuration")
	local events = cfg and cfg:FindFirstChild("Events")
	local mimicVal = events and events:FindFirstChild("Mimic")
	return mimicVal and mimicVal:IsA("BoolValue") and mimicVal.Value == true
end

local function isMimicModel(model)
	if not model or not model:IsA("Model") then return false end
	if isRealPlayerCharacter(model) or isFriendlyNpc(model) or isBanditModel(model) then return false end
	if model.Name == "Monster" or model.Name == "Dealer" then return false end

	local low = string.lower(model.Name)
	if low:find("mimic", 1, true) or low:find("doppel", 1, true) or low:find("clone", 1, true)
		or low:find("skinwalker", 1, true) or low:find("fake", 1, true) or low:find("impostor", 1, true) then
		return true
	end
	if model:GetAttribute("IsMimic") == true or model:GetAttribute("Mimic") == true then
		return true
	end
	-- Если в Characters появился NPC под именем игрока или с AI=true во время ивента Mimic
	local hum = model:FindFirstChildOfClass("Humanoid")
	local disp = hum and hum.DisplayName or ""
	for _, p in ipairs(Players:GetPlayers()) do
		if model.Name == p.Name or model.Name == p.DisplayName or (disp ~= "" and (disp == p.Name or disp == p.DisplayName)) then
			return true
		end
	end
	if isMimicEventActive() and model:GetAttribute("AI") == true then
		return true
	end
	return false
end

local npcCacheTime = 0
local npcCacheList = {}

local function collectNpcModels()
	local now = os.clock()
	if (now - npcCacheTime) < 0.2 then
		return npcCacheList
	end
	npcCacheTime = now
	local models = {}
	local seen = {}
	local function scanContainer(container)
		if not container then return end
		for _, ch in ipairs(container:GetChildren()) do
			if ch:IsA("Model") and not seen[ch] and not isRealPlayerCharacter(ch) then
				if ch:FindFirstChildOfClass("Humanoid") or ch:FindFirstChild("HumanoidRootPart")
					or ch:GetAttribute("AI") == true or ch:GetAttribute("BanditQuestId") ~= nil
					or ch.Name == "Monster" or ch.Name == "Dealer" then
					seen[ch] = true
					table.insert(models, ch)
				end
			end
		end
	end

	scanContainer(Workspace:FindFirstChild("Characters"))
	scanContainer(Workspace:FindFirstChild("NPCs"))
	scanContainer(Workspace:FindFirstChild("Enemies"))
	scanContainer(Workspace:FindFirstChild("Entities"))
	npcCacheList = models
	return models
end

-- Строгий поиск реального Monster / Dealer ТОЛЬКО в Workspace.Characters (работает даже при StreamingEnabled через GetPivot!)
local function getCharacterTargets(name)
	local chars = Workspace:FindFirstChild("Characters")
	if not chars then return {} end
	local out = {}
	for _, ch in ipairs(chars:GetChildren()) do
		if ch:IsA("Model") and ch.Name == name and not isRealPlayerCharacter(ch) then
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health > 0 then
				if getModelPosition(ch) ~= nil then
					table.insert(out, ch)
				end
			end
		end
	end
	return out
end

local function getBanditTargets()
	local out = {}
	for _, m in ipairs(collectNpcModels()) do
		if isBanditModel(m) then
			table.insert(out, m)
		end
	end
	return out
end

local function getMimicTargets()
	local out = {}
	for _, m in ipairs(collectNpcModels()) do
		if isMimicModel(m) then
			table.insert(out, m)
		end
	end
	return out
end

local function isRareEntityModel(model)
	if not model or not model:IsA("Model") then return false end
	if isRealPlayerCharacter(model) or isBanditModel(model) or isMimicModel(model) or isFriendlyNpc(model) then
		return false
	end
	if model.Name == "Monster" or model.Name == "Dealer" then return false end
	if model:GetAttribute("IsRare") == true or model:GetAttribute("RareEntity") == true or model:GetAttribute("RareMob") == true then
		return true
	end
	local low = string.lower(model.Name)
	if low:find("delusion", 1, true) or low:find("eye", 1, true) or low:find("stare", 1, true)
		or low:find("watch", 1, true) or low:find("stalk", 1, true) or low:find("phantom", 1, true)
		or low:find("entity", 1, true) or low:find("shadow", 1, true) or low:find("halluc", 1, true)
		or low:find("rare", 1, true) or low:find("nightmare", 1, true) or low:find("gaze", 1, true) then
		return true
	end
	return false
end

local function getRareTargets()
	local out = {}
	local seen = {}
	local function check(m)
		if m and not seen[m] and isRareEntityModel(m) and getVisiblePart(m) ~= nil then
			seen[m] = true
			table.insert(out, m)
		end
	end

	for _, m in ipairs(collectNpcModels()) do
		check(m)
	end
	local curCam = Workspace.CurrentCamera
	for _, pool in ipairs(curCam and { Workspace, curCam } or { Workspace }) do
		for _, ch in ipairs(pool:GetChildren()) do
			if ch:IsA("Model") then check(ch) end
		end
	end
	return out
end

local function getNearestMonster(fromPos)
	if not fromPos then return nil, nil end
	local monsters = getCharacterTargets("Monster")
	local nearestModel, nearestDist = nil, nil
	for _, m in ipairs(monsters) do
		local pos = getModelPosition(m)
		if pos then
			local d = (pos - fromPos).Magnitude
			if not nearestDist or d < nearestDist then
				nearestDist = d
				nearestModel = m
			end
		end
	end
	return nearestModel, nearestDist
end

local mapLandmarksLoaded = false
local function loadMapLandmarksOnce()
	if mapLandmarksLoaded then return end
	mapLandmarksLoaded = true
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local lm = mods and mods:FindFirstChild("MapLandmarks")
		if not (lm and lm:IsA("ModuleScript")) then return end
		local okR, tbl = pcall(require, lm)
		if okR and type(tbl) == "table" then
			if typeof(tbl["Shop"]) == "Vector3" and not State.cachedShopPos then
				State.cachedShopPos = tbl["Shop"]
			end
			if typeof(tbl["Skill Tower"]) == "Vector3" and not State.cachedSkillTowerPos then
				State.cachedSkillTowerPos = tbl["Skill Tower"]
			end
		end
	end)
end

local function getShopTargets()
	loadMapLandmarksOnce()
	for _, name in ipairs({ "Shopkeeper", "Shop", "ShopTrigger", "ShopTP", "SHOP_Sign" }) do
		local obj = Workspace:FindFirstChild(name)
		if obj then
			local part = getAnyPart(obj)
			if part then
				State.cachedShopPos = part.Position
				if State.shopAnchorPart and State.shopAnchorPart.Parent then
					pcall(function() State.shopAnchorPart:Destroy() end)
					State.shopAnchorPart = nil
				end
				return { obj }
			end
		end
	end
	-- Если игрок убежал далеко и магазин выгрузился из памяти (StreamingEnabled), держим метку по запомненным координатам
	if State.cachedShopPos then
		if not (State.shopAnchorPart and State.shopAnchorPart.Parent) then
			local p = Instance.new("Part")
			p.Name = "CsShopAnchor"
			p.Size = Vector3.new(1, 1, 1)
			p.Transparency = 1
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CFrame = CFrame.new(State.cachedShopPos)
			p.Parent = Workspace.CurrentCamera or Workspace
			State.shopAnchorPart = p
		else
			State.shopAnchorPart.CFrame = CFrame.new(State.cachedShopPos)
		end
		return { State.shopAnchorPart }
	end
	return {}
end

local function getScrapFolder()
	local map = Workspace:FindFirstChild("Map")
	local inter = map and map:FindFirstChild("Interactable")
	return inter and inter:FindFirstChild("Scrap")
end

-- === SCREEN GUI & ОСНОВНОЕ ОКНО ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = GUI_NAME
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local attachedParent = attachGuiSafely(screenGui)

local showRareAlert = (function()
-- Баннер уведомления о редком существе (25%)
local alertBanner = Instance.new("Frame")
alertBanner.Name = "RareAlertBanner"
alertBanner.Size = UDim2.fromOffset(310, 48)
alertBanner.AnchorPoint = Vector2.new(0.5, 0)
alertBanner.Position = UDim2.new(0.5, 0, 0, -64)
alertBanner.BackgroundColor3 = Color3.fromRGB(28, 12, 22)
alertBanner.BorderSizePixel = 0
alertBanner.Visible = false
alertBanner.ZIndex = 120
alertBanner.Parent = screenGui

Instance.new("UICorner", alertBanner).CornerRadius = UDim.new(0, 8)
local alertStroke = Instance.new("UIStroke", alertBanner)
alertStroke.Color = Color3.fromRGB(255, 70, 140)
alertStroke.Thickness = 1.5

local alertTitle = Instance.new("TextLabel")
alertTitle.Size = UDim2.new(1, -16, 0, 20)
alertTitle.Position = UDim2.fromOffset(8, 4)
alertTitle.BackgroundTransparency = 1
alertTitle.Font = Enum.Font.GothamBold
alertTitle.TextSize = 12
alertTitle.TextColor3 = Color3.fromRGB(255, 100, 165)
alertTitle.Text = ""
alertTitle.Parent = alertBanner

local alertSub = Instance.new("TextLabel")
alertSub.Size = UDim2.new(1, -16, 0, 18)
alertSub.Position = UDim2.fromOffset(8, 24)
alertSub.BackgroundTransparency = 1
alertSub.Font = Enum.Font.Gotham
alertSub.TextSize = 11
alertSub.TextColor3 = Theme.White
alertSub.Text = ""
alertSub.Parent = alertBanner

local alertToken = 0
local function showRareAlert(entityName, isDelusion)
	if not Config.rareAlert then return end
	if isDelusion then
		local now = os.clock()
		if (now - State.lastRareAlertTime) < 25 then return end
		State.lastRareAlertTime = now
	end
	alertToken = alertToken + 1
	local myToken = alertToken
	alertTitle.Text = "⚠ " .. T("alert_rare_title")
	alertSub.Text = T("alert_rare_sub") .. tostring(entityName)
	alertBanner.Visible = true
	Tween:Create(alertBanner, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 18),
	}):Play()

	task.delay(5.5, function()
		if alertToken == myToken and alertBanner.Parent then
			local tw = Tween:Create(alertBanner, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, -64),
			})
			tw:Play()
			task.delay(0.26, function()
				if alertToken == myToken and alertBanner.Parent then
					alertBanner.Visible = false
				end
			end)
		end
	end)
end

	return showRareAlert
end)()
-- Мобильная кнопка CS
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ToggleSquare"
toggleButton.Size = UDim2.fromOffset(52, 52)
toggleButton.AnchorPoint = Vector2.new(0.5, 0.5)
toggleButton.Position = UDim2.fromScale(0.5, 0.5)
toggleButton.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
toggleButton.BorderSizePixel = 0
toggleButton.AutoButtonColor = false
toggleButton.Text = "CS"
toggleButton.TextColor3 = Theme.White
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 16
toggleButton.ZIndex = 100
toggleButton.Parent = screenGui

Instance.new("UICorner", toggleButton).CornerRadius = UDim.new(0, 8)
local toggleStroke = Instance.new("UIStroke", toggleButton)
toggleStroke.Color = Theme.White
toggleStroke.Thickness = 1.5
toggleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

local cam = Workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(960, 540)
local mainW = math.clamp(math.floor(vp.X - 36), 400, 660)
local mainH = math.clamp(math.floor(vp.Y - 36), 270, 440)

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(mainW, mainH)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.BackgroundColor3 = Theme.Main
main.BorderSizePixel = 0
main.Active = true
main.Visible = false
main.ClipsDescendants = false
main.Parent = screenGui

local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(35, 35, 35)
mainStroke.Thickness = 1

local modalUnlocker = Instance.new("TextButton")
modalUnlocker.Name = "ModalCursorUnlocker"
modalUnlocker.Size = UDim2.fromOffset(0, 0)
modalUnlocker.BackgroundTransparency = 1
modalUnlocker.Text = ""
modalUnlocker.Active = false
modalUnlocker.Modal = true
modalUnlocker.Parent = main

local function setMenuOpen(open)
	State.isOpen = open == true
	main.Visible = State.isOpen

	if State.isOpen then
		if State.savedMouseBehavior == nil then
			State.savedMouseBehavior = UIS.MouseBehavior
			State.savedMouseIcon = UIS.MouseIconEnabled
		end
		UIS.MouseIconEnabled = true
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		if not State.cursorConn then
			State.cursorConn = RunService.RenderStepped:Connect(function()
				if State.isOpen then
					UIS.MouseIconEnabled = true
					UIS.MouseBehavior = Enum.MouseBehavior.Default
				end
			end)
		end
	else
		if State.activePopupClose then pcall(State.activePopupClose) end
		if State.cursorConn then
			State.cursorConn:Disconnect()
			State.cursorConn = nil
		end
		if State.savedMouseBehavior ~= nil then
			pcall(function()
				UIS.MouseBehavior = State.savedMouseBehavior
				UIS.MouseIconEnabled = State.savedMouseIcon
			end)
			State.savedMouseBehavior = nil
			State.savedMouseIcon = nil
		end
	end
end

local Nav, content = (function()
-- === ЛЕВАЯ ПАНЕЛЬ (ВКЛАДКИ + ПЕРЕКЛЮЧАТЕЛЬ ЯЗЫКОВ) ===
local leftPanel = Instance.new("Frame")
leftPanel.Name = "Left"
leftPanel.Size = UDim2.new(0, 122, 1, -20)
leftPanel.Position = UDim2.new(0, 10, 0, 10)
leftPanel.BackgroundColor3 = Theme.Child
leftPanel.BorderSizePixel = 0
leftPanel.Parent = main

Instance.new("UICorner", leftPanel).CornerRadius = UDim.new(0, 4)
local leftStroke = Instance.new("UIStroke", leftPanel)
leftStroke.Color = Color3.fromRGB(30, 30, 30)
leftStroke.Thickness = 1

local tabContainer = Instance.new("Frame")
tabContainer.Name = "Tabs"
tabContainer.Size = UDim2.new(1, 0, 1, -46)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = leftPanel

local leftPad = Instance.new("UIPadding", tabContainer)
leftPad.PaddingTop = UDim.new(0, 8)
leftPad.PaddingLeft = UDim.new(0, 8)
leftPad.PaddingRight = UDim.new(0, 8)

local leftList = Instance.new("UIListLayout", tabContainer)
leftList.Padding = UDim.new(0, 5)
leftList.SortOrder = Enum.SortOrder.LayoutOrder

-- Блок выбора языка внизу левой панели (RU / EN / UA)
local langBar = Instance.new("Frame")
langBar.Name = "LangBar"
langBar.Size = UDim2.new(1, -12, 0, 30)
langBar.Position = UDim2.new(0, 6, 1, -36)
langBar.BackgroundColor3 = Theme.Control
langBar.BorderSizePixel = 0
langBar.Parent = leftPanel
Instance.new("UICorner", langBar).CornerRadius = UDim.new(0, 5)
Instance.new("UIStroke", langBar).Color = Color3.fromRGB(38, 38, 38)

local langLayout = Instance.new("UIListLayout", langBar)
langLayout.FillDirection = Enum.FillDirection.Horizontal
langLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
langLayout.VerticalAlignment = Enum.VerticalAlignment.Center
langLayout.Padding = UDim.new(0, 2)

local langButtons = {}
for i, entry in ipairs({
	{ code = "ru", label = "🇷🇺RU" },
	{ code = "en", label = "🇬🇧EN" },
	{ code = "uk", label = "🇺🇦UA" },
}) do
	local lb = Instance.new("TextButton")
	lb.Size = UDim2.new(1 / 3, -3, 1, -4)
	lb.BackgroundColor3 = Color3.fromRGB(38, 38, 42)
	lb.BackgroundTransparency = 1
	lb.BorderSizePixel = 0
	lb.AutoButtonColor = false
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 10
	lb.Text = entry.label
	lb.TextColor3 = Theme.Dim
	lb.LayoutOrder = i
	lb.Parent = langBar
	Instance.new("UICorner", lb).CornerRadius = UDim.new(0, 4)

	addConn(lb.MouseButton1Click:Connect(function()
		setLanguage(entry.code)
	end))
	langButtons[entry.code] = lb
end

onLangChange(function()
	for code, lb in pairs(langButtons) do
		local active = (code == CurrentLang)
		lb.BackgroundTransparency = active and 0 or 1
		lb.TextColor3 = active and Theme.White or Theme.Dim
	end
end)

local function MakeTabButton(tabId, langKey, order)
	local b = Instance.new("TextButton")
	b.Name = tabId
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.LayoutOrder = order
	b.Parent = tabContainer

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Center
	lbl.TextColor3 = Theme.Dim
	lbl.Parent = b

	onLangChange(function()
		lbl.Text = T(langKey)
	end)
	return b
end

local visualsBtn = MakeTabButton("Visuals", "tab_visuals", 1)
local combatBtn = MakeTabButton("Combat", "tab_combat", 2)
local miscBtn = MakeTabButton("Misc", "tab_misc", 3)
local guideBtn = MakeTabButton("Guide", "tab_guide", 4)
local creditsBtn = MakeTabButton("Credits", "tab_credits", 5)

local activeBar = Instance.new("Frame")
activeBar.Name = "ActiveBar"
activeBar.Size = UDim2.new(0, 2, 0, 22)
activeBar.Position = UDim2.new(0, 10, 0, 22)
activeBar.BackgroundColor3 = Theme.Accent
activeBar.BorderSizePixel = 0
activeBar.ZIndex = 5
activeBar.Parent = main

Instance.new("UICorner", activeBar).CornerRadius = UDim.new(0, 2)
local activeGrad = Instance.new("UIGradient", activeBar)
activeGrad.Rotation = 90
activeGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Theme.Accent),
	ColorSequenceKeypoint.new(1, Theme.Accent2),
})

local tabOrder = { Visuals = 1, Combat = 2, Misc = 3, Guide = 4, Credits = 5 }
local function BarTarget(order)
	return UDim2.new(0, 10, 0, 10 + 8 + (order - 1) * 35 + 4)
end

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -152, 1, -20)
content.Position = UDim2.new(0, 142, 0, 10)
content.BackgroundTransparency = 1
content.Parent = main

	return {
		visualsBtn = visualsBtn, combatBtn = combatBtn, miscBtn = miscBtn,
		guideBtn = guideBtn, creditsBtn = creditsBtn, activeBar = activeBar,
		tabOrder = tabOrder, BarTarget = BarTarget,
	}, content
end)()
-- === UI-КОНСТРУКТОРЫ С АВТОПЕРЕВОДОМ ===
local UI = {}

function UI.MakePage(pageName, leftRatio)
	leftRatio = leftRatio or 0.5
	local p = Instance.new("Frame")
	p.Name = pageName
	p.Size = UDim2.new(1, 0, 1, 0)
	p.BackgroundTransparency = 1
	p.Visible = false
	p.Parent = content

	local function makeCol(name, size, pos)
		local col = Instance.new("ScrollingFrame")
		col.Name = name
		col.Size = size
		col.Position = pos
		col.BackgroundTransparency = 1
		col.BorderSizePixel = 0
		col.ScrollBarThickness = 2
		col.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 65)
		col.ScrollingDirection = Enum.ScrollingDirection.Y
		col.CanvasSize = UDim2.new(0, 0, 0, 0)
		col.AutomaticCanvasSize = Enum.AutomaticSize.Y
		col.Parent = p

		local pad = Instance.new("UIPadding", col)
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 4)
		pad.PaddingLeft = UDim.new(0, 2)
		pad.PaddingRight = UDim.new(0, 4)

		local list = Instance.new("UIListLayout", col)
		list.Padding = UDim.new(0, 8)
		return col
	end

	local colL = makeCol("ColL", UDim2.new(leftRatio, -4, 1, 0), UDim2.new(0, 0, 0, 0))
	local colR = makeCol("ColR", UDim2.new(1 - leftRatio, -4, 1, 0), UDim2.new(leftRatio, 4, 0, 0))
	return p, colL, colR
end

function UI.MakeGroupbox(parentCol, langKey)
	local g = Instance.new("Frame")
	g.Name = "Group"
	g.Size = UDim2.new(1, 0, 0, 10)
	g.BackgroundTransparency = 1
	g.BorderSizePixel = 0
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.Parent = parentCol

	local titleBox = Instance.new("Frame")
	titleBox.Size = UDim2.new(0, 0, 0, 23)
	titleBox.Position = UDim2.new(0.5, 0, 0, 0)
	titleBox.AnchorPoint = Vector2.new(0.5, 0)
	titleBox.BackgroundColor3 = Theme.Child
	titleBox.BorderSizePixel = 0
	titleBox.AutomaticSize = Enum.AutomaticSize.X
	titleBox.Parent = g

	Instance.new("UICorner", titleBox).CornerRadius = UDim.new(0, 6)
	local titleStroke = Instance.new("UIStroke", titleBox)
	titleStroke.Color = Color3.fromRGB(30, 30, 30)
	titleStroke.Thickness = 1
	titleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local titlePad = Instance.new("UIPadding", titleBox)
	titlePad.PaddingLeft = UDim.new(0, 11)
	titlePad.PaddingRight = UDim.new(0, 11)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(0, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextSize = 11
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.AutomaticSize = Enum.AutomaticSize.X
	t.TextColor3 = Theme.White
	t.Parent = titleBox
	onLangChange(function() t.Text = string.upper(T(langKey)) end)

	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 0, 5)
	box.Position = UDim2.new(0, 0, 0, 29)
	box.BackgroundColor3 = Theme.Child
	box.BorderSizePixel = 0
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.Parent = g

	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
	local gs = Instance.new("UIStroke", box)
	gs.Color = Color3.fromRGB(30, 30, 30)
	gs.Thickness = 1
	gs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local body = Instance.new("Frame")
	body.Size = UDim2.new(1, 0, 0, 5)
	body.BackgroundTransparency = 1
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Parent = box

	local bl = Instance.new("UIListLayout", body)
	bl.Padding = UDim.new(0, 7)

	local bp = Instance.new("UIPadding", body)
	bp.PaddingTop = UDim.new(0, 10)
	bp.PaddingLeft = UDim.new(0, 10)
	bp.PaddingRight = UDim.new(0, 10)
	bp.PaddingBottom = UDim.new(0, 10)

	return body
end

function UI.MakeCheck(parentBody, langKey, defaultOn, callback)
	local state = defaultOn == true

	local b = Instance.new("TextButton")
	b.Name = "Check"
	b.Size = UDim2.new(1, 0, 0, 20)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.Parent = parentBody

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 13, 0, 13)
	box.Position = UDim2.new(0, 0, 0.5, -6)
	box.BackgroundColor3 = Theme.Control
	box.BorderSizePixel = 0
	box.Parent = b

	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 2)
	Instance.new("UIStroke", box).Color = Color3.fromRGB(45, 45, 45)

	local fill = Instance.new("Frame")
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.new(0.5, 0, 0.5, 0)
	fill.BackgroundColor3 = Theme.Accent
	fill.BorderSizePixel = 0
	fill.Parent = box
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 2)

	local fillG = Instance.new("UIGradient", fill)
	fillG.Rotation = 45
	fillG.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Accent),
		ColorSequenceKeypoint.new(1, Theme.Accent2),
	})

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -26, 1, 0)
	lbl.Position = UDim2.new(0, 20, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = b
	onLangChange(function() lbl.Text = T(langKey) end)

	local fullSize = UDim2.new(1, -4, 1, -4)
	local emptySize = UDim2.new(0, 0, 0, 0)

	local function Refresh(animated)
		lbl.TextColor3 = state and Theme.White or Theme.Dim
		if not animated then
			fill.Size = state and fullSize or emptySize
			fill.BackgroundTransparency = state and 0 or 1
			return
		end
		if state then
			fill.BackgroundTransparency = 0
			Tween:Create(fill, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = fullSize }):Play()
		else
			Tween:Create(fill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = emptySize }):Play()
			task.delay(0.12, function()
				if not state and fill.Parent then fill.BackgroundTransparency = 1 end
			end)
		end
	end

	Refresh(false)

	addConn(b.MouseButton1Click:Connect(function()
		state = not state
		Refresh(true)
		if callback then pcall(callback, state) end
	end))

	return {
		Set = function(v)
			state = v == true
			Refresh(false)
			if callback then pcall(callback, state) end
		end,
		Get = function() return state end,
		Frame = b,
	}
end

function UI.MakeSlider(parentBody, langKey, minVal, maxVal, defaultVal, suffix, callback, infAtMax)
	local val = math.clamp(defaultVal, minVal, maxVal)
	suffix = suffix or ""

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 32)
	f.BackgroundTransparency = 1
	f.Parent = parentBody

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(0.65, 0, 0, 14)
	nameL.BackgroundTransparency = 1
	nameL.Font = Enum.Font.Gotham
	nameL.TextSize = 11
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.TextColor3 = Theme.Dim
	nameL.Parent = f

	local valL = Instance.new("TextLabel")
	valL.Size = UDim2.new(0.35, 0, 0, 14)
	valL.Position = UDim2.new(0.65, 0, 0, 0)
	valL.BackgroundTransparency = 1
	valL.Font = Enum.Font.GothamBold
	valL.TextSize = 11
	valL.TextXAlignment = Enum.TextXAlignment.Right
	valL.TextColor3 = Theme.White
	valL.Parent = f

	local bar = Instance.new("TextButton")
	bar.Size = UDim2.new(1, 0, 0, 12)
	bar.Position = UDim2.new(0, 0, 0, 18)
	bar.BackgroundColor3 = Theme.Control
	bar.BorderSizePixel = 0
	bar.AutoButtonColor = false
	bar.Text = ""
	bar.Parent = f
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", bar).Color = Color3.fromRGB(45, 45, 45)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Theme.Accent
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)

	local function updateVisual()
		local pct = (val - minVal) / math.max(maxVal - minVal, 1)
		fill.Size = UDim2.new(math.clamp(pct, 0, 1), 0, 1, 0)
		valL.Text = (infAtMax and val >= maxVal) and T("lbl_inf") or (tostring(val) .. suffix)
	end

	onLangChange(function()
		nameL.Text = T(langKey)
		updateVisual()
	end)

	local function setFromX(absX)
		local width = math.max(bar.AbsoluteSize.X, 1)
		local pct = math.clamp((absX - bar.AbsolutePosition.X) / width, 0, 1)
		local newVal = math.floor(minVal + (maxVal - minVal) * pct + 0.5)
		if newVal ~= val then
			val = newVal
			updateVisual()
			if callback then pcall(callback, val) end
		end
	end

	local dragging = false
	addConn(bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			State.sliderDragging = true
			setFromX(input.Position.X)
		end
	end))
	addConn(UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			setFromX(input.Position.X)
		end
	end))
	addConn(UIS.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			State.sliderDragging = false
		end
	end))

	return {
		Frame = f,
		Get = function() return val end,
		Set = function(v)
			if type(v) ~= "number" then return end
			val = math.clamp(math.floor(v + 0.5), minVal, maxVal)
			updateVisual()
			if callback then pcall(callback, val) end
		end,
	}
end

function UI.MakeModeCycle(parentBody, langKey, options, defaultIdx, callback)
	local idx = defaultIdx or 1

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 22)
	f.BackgroundTransparency = 1
	f.Parent = parentBody

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.48, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Theme.Dim
	lbl.Parent = f
	onLangChange(function() lbl.Text = T(langKey) end)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.52, 0, 1, 0)
	btn.Position = UDim2.new(0.48, 0, 0, 0)
	btn.BackgroundColor3 = Theme.Control
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = Theme.White
	btn.Text = options[idx]
	btn.Parent = f
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", btn).Color = Color3.fromRGB(45, 45, 45)

	addConn(btn.MouseButton1Click:Connect(function()
		idx = (idx % #options) + 1
		btn.Text = options[idx]
		if callback then pcall(callback, idx, options[idx]) end
	end))
	return {
		Frame = f,
		Get = function() return idx end,
		Set = function(v)
			if type(v) ~= "number" then return end
			idx = math.clamp(math.floor(v), 1, #options)
			btn.Text = options[idx]
			if callback then pcall(callback, idx, options[idx]) end
		end,
	}
end

function UI.MakeColorCycle(parentBody, langKey, palette, defaultIdx, callback)
	local idx = defaultIdx or 1

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 22)
	f.BackgroundTransparency = 1
	f.Parent = parentBody

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.42, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Theme.Dim
	lbl.Parent = f

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.58, 0, 1, 0)
	btn.Position = UDim2.new(0.42, 0, 0, 0)
	btn.BackgroundColor3 = Theme.Control
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.Parent = f
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", btn).Color = Color3.fromRGB(45, 45, 45)

	local swatch = Instance.new("Frame")
	swatch.Size = UDim2.fromOffset(10, 10)
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 6, 0.5, 0)
	swatch.BorderSizePixel = 0
	swatch.Parent = btn
	Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(1, -22, 1, 0)
	valLbl.Position = UDim2.fromOffset(20, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 11
	valLbl.TextXAlignment = Enum.TextXAlignment.Left
	valLbl.TextColor3 = Theme.White
	valLbl.Parent = btn

	local function refresh()
		local entry = palette[idx]
		swatch.BackgroundColor3 = entry.Fill
		valLbl.Text = T(entry.Key)
	end

	onLangChange(function()
		lbl.Text = T(langKey)
		refresh()
	end)

	addConn(btn.MouseButton1Click:Connect(function()
		idx = (idx % #palette) + 1
		refresh()
		if callback then pcall(callback, idx, palette[idx]) end
	end))
	return {
		Frame = f,
		Get = function() return idx end,
		Set = function(v)
			if type(v) ~= "number" then return end
			idx = math.clamp(math.floor(v), 1, #palette)
			refresh()
			if callback then pcall(callback, idx, palette[idx]) end
		end,
	}
end

function UI.MakeKeybind(parentBody, langKey, defaultKey, callback)
	local currentKey = defaultKey
	local listening = false

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 24)
	f.BackgroundTransparency = 1
	f.Parent = parentBody

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.55, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Theme.Dim
	lbl.Parent = f

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.45, 0, 1, 0)
	btn.Position = UDim2.new(0.55, 0, 0, 0)
	btn.BackgroundColor3 = Theme.Control
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = Theme.White
	btn.Parent = f
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", btn).Color = Color3.fromRGB(45, 45, 45)

	local function refreshBtn()
		if listening then
			btn.Text = T("lbl_presskey")
			btn.TextColor3 = Theme.Accent
		else
			btn.Text = currentKey and currentKey.Name or T("lbl_none")
			btn.TextColor3 = currentKey and Theme.White or Theme.Dim
		end
	end

	onLangChange(function()
		lbl.Text = T(langKey)
		refreshBtn()
	end)

	addConn(btn.MouseButton1Click:Connect(function()
		listening = true
		State.waitingKeybind = true
		refreshBtn()
	end))

	addConn(UIS.InputBegan:Connect(function(input)
		if not listening then return end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			task.defer(function() State.waitingKeybind = false end)
			if input.KeyCode == Enum.KeyCode.Escape then
				refreshBtn()
				return
			elseif input.KeyCode == Enum.KeyCode.Backspace then
				currentKey = nil
				refreshBtn()
				if callback then pcall(callback, nil) end
				return
			elseif input.KeyCode ~= Enum.KeyCode.Unknown then
				currentKey = input.KeyCode
				refreshBtn()
				if callback then pcall(callback, currentKey) end
			end
		end
	end))
	return {
		Frame = f,
		Get = function() return currentKey end,
		Set = function(v)
			if v == nil or v == "" or v == "None" then
				currentKey = nil
			elseif typeof(v) == "EnumItem" then
				currentKey = v
			elseif type(v) == "string" then
				local ok, kc = pcall(function() return Enum.KeyCode[v] end)
				currentKey = ok and kc or nil
			end
			refreshBtn()
			if callback then pcall(callback, currentKey) end
		end,
	}
end

function UI.MakeActionButton(parentBody, langKey, color, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 26)
	btn.BackgroundColor3 = color or Theme.Control
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextColor3 = Theme.White
	btn.Parent = parentBody
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", btn).Color = Color3.fromRGB(50, 50, 50)

	onLangChange(function() btn.Text = T(langKey) end)

	addConn(btn.MouseButton1Click:Connect(function()
		if callback then pcall(callback) end
	end))
	return btn
end

function UI.MakeMultiSelect(parentBody, langKey, options, callback)
	local sel = {}
	local open = false

	local function SelArray()
		local out = {}
		for _, opt in ipairs(options) do
			if sel[opt] then table.insert(out, opt) end
		end
		return out
	end

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 40)
	f.BackgroundTransparency = 1
	f.Parent = parentBody

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(1, 0, 0, 14)
	nameL.BackgroundTransparency = 1
	nameL.Font = Enum.Font.Gotham
	nameL.TextSize = 11
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.TextColor3 = Theme.Dim
	nameL.Parent = f

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 22)
	btn.Position = UDim2.new(0, 0, 0, 18)
	btn.BackgroundColor3 = Theme.Control
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.Gotham
	btn.TextSize = 12
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.TextColor3 = Theme.Dim
	btn.Parent = f
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", btn).Color = Color3.fromRGB(45, 45, 45)

	local catcher = Instance.new("TextButton")
	catcher.Size = UDim2.new(1, 0, 1, 0)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Visible = false
	catcher.ZIndex = 90
	catcher.Parent = main

	local drop = Instance.new("ScrollingFrame")
	drop.BackgroundColor3 = Theme.Child
	drop.BorderSizePixel = 0
	drop.ScrollBarThickness = 3
	drop.ScrollBarImageColor3 = Theme.Accent
	drop.CanvasSize = UDim2.new(0, 0, 0, 0)
	drop.AutomaticCanvasSize = Enum.AutomaticSize.Y
	drop.Visible = false
	drop.ZIndex = 95
	drop.Parent = main
	Instance.new("UICorner", drop).CornerRadius = UDim.new(0, 4)
	Instance.new("UIStroke", drop).Color = Color3.fromRGB(45, 45, 45)

	local dropPad = Instance.new("UIPadding", drop)
	dropPad.PaddingTop = UDim.new(0, 4)
	dropPad.PaddingBottom = UDim.new(0, 4)

	local dropList = Instance.new("UIListLayout", drop)
	dropList.Padding = UDim.new(0, 2)
	dropList.SortOrder = Enum.SortOrder.LayoutOrder

	local function Refresh()
		local names = SelArray()
		if #names == 0 then
			btn.Text = "  " .. T("lbl_none")
			btn.TextColor3 = Theme.Dim
		elseif #names <= 2 then
			btn.Text = "  " .. table.concat(names, ", ")
			btn.TextColor3 = Theme.White
		else
			btn.Text = "  " .. tostring(#names) .. " " .. T("lbl_selected")
			btn.TextColor3 = Theme.White
		end
	end

	onLangChange(function()
		nameL.Text = T(langKey)
		Refresh()
	end)

	local function CloseDrop()
		open = false
		drop.Visible = false
		catcher.Visible = false
	end

	local function BuildItems()
		for _, child in ipairs(drop:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		for i, item in ipairs(options) do
			local checked = sel[item] == true
			local it = Instance.new("TextButton")
			it.Size = UDim2.new(1, -6, 0, 20)
			it.BackgroundTransparency = 1
			it.BorderSizePixel = 0
			it.AutoButtonColor = false
			it.Font = Enum.Font.Gotham
			it.TextSize = 12
			it.TextXAlignment = Enum.TextXAlignment.Left
			it.Text = (checked and "  ✓ " or "  ") .. item
			it.TextColor3 = checked and Theme.White or Theme.Dim
			it.LayoutOrder = i
			it.ZIndex = 96
			it.Parent = drop

			it.MouseButton1Click:Connect(function()
				sel[item] = not sel[item] and true or nil
				Refresh()
				BuildItems()
				if callback then pcall(callback, SelArray(), sel) end
			end)
		end
	end

	local function OpenDrop()
		BuildItems()
		local bp = btn.AbsolutePosition
		local mp = main.AbsolutePosition
		local mSize = main.AbsoluteSize
		local width = btn.AbsoluteSize.X
		local height = math.min(#options * 22 + 10, 150)

		local x = math.clamp(bp.X - mp.X, 6, math.max(6, mSize.X - width - 6))
		local y = bp.Y - mp.Y + btn.AbsoluteSize.Y + 2
		if y + height > mSize.Y - 6 then
			y = math.max(6, bp.Y - mp.Y - height - 2)
		end

		drop.Position = UDim2.fromOffset(x, y)
		drop.Size = UDim2.fromOffset(width, height)
		drop.Visible = true
		catcher.Visible = true
		open = true
	end

	addConn(catcher.MouseButton1Click:Connect(CloseDrop))
	addConn(btn.MouseButton1Click:Connect(function()
		if open then CloseDrop() else OpenDrop() end
	end))
	return {
		Frame = f,
		Get = function() return sel end,
		Set = function(mapVal)
			table.clear(sel)
			if type(mapVal) == "table" then
				for k, v in pairs(mapVal) do
					if v == true then sel[k] = true
					elseif type(v) == "string" then sel[v] = true end
				end
			end
			Refresh()
			if open then BuildItems() end
			if callback then pcall(callback, SelArray(), sel) end
		end,
	}
end

function UI.MakeBooleanSettings(anchorRow)
	local open = false

	local gearBtn = Instance.new("TextButton")
	gearBtn.Size = UDim2.fromOffset(22, 18)
	gearBtn.AnchorPoint = Vector2.new(1, 0.5)
	gearBtn.Position = UDim2.new(1, 0, 0.5, 0)
	gearBtn.BackgroundTransparency = 1
	gearBtn.BorderSizePixel = 0
	gearBtn.AutoButtonColor = false
	gearBtn.Text = ""
	gearBtn.ZIndex = 2
	gearBtn.Parent = anchorRow

	local dotsLayout = Instance.new("UIListLayout", gearBtn)
	dotsLayout.FillDirection = Enum.FillDirection.Horizontal
	dotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	dotsLayout.Padding = UDim.new(0, 2)

	local dots = {}
	for i = 1, 3 do
		local d = Instance.new("Frame")
		d.Size = UDim2.fromOffset(3, 3)
		d.BackgroundColor3 = Theme.Dim
		d.BorderSizePixel = 0
		d.Parent = gearBtn
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		table.insert(dots, d)
	end

	local function setGearVisual(active, hovered)
		local col = (active or hovered) and Theme.White or Theme.Dim
		for _, d in ipairs(dots) do d.BackgroundColor3 = col end
	end

	local catcher = Instance.new("TextButton")
	catcher.Size = UDim2.new(1, 0, 1, 0)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Visible = false
	catcher.ZIndex = 65
	catcher.Parent = main

	local popupW = 215
	local popup = Instance.new("Frame")
	popup.Size = UDim2.fromOffset(popupW, 0)
	popup.AutomaticSize = Enum.AutomaticSize.Y
	popup.BackgroundColor3 = Theme.Child
	popup.BorderSizePixel = 0
	popup.Visible = false
	popup.ZIndex = 70
	popup.Parent = main

	Instance.new("UICorner", popup).CornerRadius = UDim.new(0, 6)
	Instance.new("UIStroke", popup).Color = Color3.fromRGB(50, 50, 50)

	local popupPad = Instance.new("UIPadding", popup)
	popupPad.PaddingTop = UDim.new(0, 10)
	popupPad.PaddingBottom = UDim.new(0, 10)
	popupPad.PaddingLeft = UDim.new(0, 10)
	popupPad.PaddingRight = UDim.new(0, 10)

	local popupList = Instance.new("UIListLayout", popup)
	popupList.Padding = UDim.new(0, 7)
	popupList.SortOrder = Enum.SortOrder.LayoutOrder

	local function closePopup()
		open = false
		popup.Visible = false
		catcher.Visible = false
		setGearVisual(false, false)
		if State.activePopupClose == closePopup then State.activePopupClose = nil end
	end

	local function positionPopup()
		local ap = anchorRow.AbsolutePosition
		local mp = main.AbsolutePosition
		local mSize = main.AbsoluteSize
		local pSize = popup.AbsoluteSize
		local pw = pSize.X > 10 and pSize.X or popupW
		local ph = pSize.Y > 10 and pSize.Y or 120

		local targetX = ap.X - mp.X + anchorRow.AbsoluteSize.X + 8
		if targetX + pw > mSize.X - 6 then
			targetX = ap.X - mp.X - pw - 8
		end
		targetX = math.clamp(targetX, 6, math.max(6, mSize.X - pw - 6))

		local targetY = ap.Y - mp.Y - 4
		if targetY + ph > mSize.Y - 6 then
			targetY = mSize.Y - ph - 6
		end
		targetY = math.max(6, targetY)

		popup.Position = UDim2.fromOffset(targetX, targetY)
	end

	local function openPopup()
		if State.activePopupClose and State.activePopupClose ~= closePopup then
			State.activePopupClose()
		end
		popup.Visible = true
		catcher.Visible = true
		open = true
		State.activePopupClose = closePopup
		setGearVisual(true, false)
		positionPopup()
		task.defer(positionPopup)
	end

	addConn(gearBtn.MouseEnter:Connect(function() setGearVisual(open, true) end))
	addConn(gearBtn.MouseLeave:Connect(function() setGearVisual(open, false) end))
	addConn(catcher.MouseButton1Click:Connect(closePopup))
	addConn(gearBtn.MouseButton1Click:Connect(function()
		if open then closePopup() else openPopup() end
	end))
	return popup
end

-- === СТРАНИЦЫ ===
local visualsPage, visL, visR = UI.MakePage("VisualsPage", 0.52)
local combatPage, combL, combR = UI.MakePage("CombatPage", 0.5)
local miscPage, miscL, miscR = UI.MakePage("MiscPage", 0.5)
local guidePage, guideL, guideR = UI.MakePage("GuidePage", 0.4)

local creditsPage = Instance.new("ScrollingFrame")
creditsPage.Name = "CreditsPage"
creditsPage.Size = UDim2.new(1, 0, 1, 0)
creditsPage.BackgroundTransparency = 1
creditsPage.BorderSizePixel = 0
creditsPage.ScrollBarThickness = 3
creditsPage.CanvasSize = UDim2.new(0, 0, 0, 0)
creditsPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
creditsPage.Visible = false
creditsPage.Parent = content

-- === СИСТЕМА ESP ===
local ESP = {}

local function createLootEsp(opts)
	local entries = {}
	local folderConns = {}
	local isActive = false
	local token = 0

	local function remove(item)
		local entry = entries[item]
		if not entry then return end
		if entry.ancConn then pcall(function() entry.ancConn:Disconnect() end) end
		if entry.bb then pcall(function() entry.bb:Destroy() end) end
		entries[item] = nil
	end

	local function clear()
		token = token + 1
		for _, c in ipairs(folderConns) do pcall(function() c:Disconnect() end) end
		table.clear(folderConns)
		for item in pairs(entries) do remove(item) end
	end

	local function attach(item, folder)
		if not isActive or entries[item] then return end
		if not (item:IsA("Model") or item:IsA("BasePart")) then return end
		if opts.shouldIgnore and opts.shouldIgnore(item) then return end

		local adornee = getVisiblePart(item)
		if not adornee then return end

		local bb = Instance.new("BillboardGui")
		bb.Name = "LootEsp"
		bb.Adornee = adornee
		bb.Size = UDim2.fromOffset(150, 30)
		bb.MaxDistance = 0
		bb.AlwaysOnTop = true
		bb.Parent = screenGui

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(8, 8)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.BackgroundColor3 = opts.color
		dot.BorderSizePixel = 0
		dot.Visible = opts.showDot()
		dot.Parent = bb
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		local stroke = Instance.new("UIStroke", dot)
		stroke.Color = Color3.fromRGB(0, 0, 0)
		stroke.Thickness = 1

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 13)
		lbl.Position = UDim2.new(0, 0, 0.5, -17)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11
		lbl.TextColor3 = opts.color
		lbl.TextStrokeTransparency = 0.35
		lbl.Text = item.Name
		lbl.Parent = bb

		local ancConn = item.AncestryChanged:Connect(function(_, newParent)
			if not newParent or (folder and not item:IsDescendantOf(folder)) then remove(item) end
		end)

		entries[item] = { bb = bb, dot = dot, stroke = stroke, lbl = lbl, adornee = adornee, ancConn = ancConn }
	end

	local function refreshVisuals()
		local pPos = getPlayerPos()
		local showDot = opts.showDot()
		local showName = opts.showName and opts.showName() or false
		local showDist = opts.showDist and opts.showDist() or false
		local maxDist = opts.maxDist and opts.maxDist() or 1000
		local unlimited = maxDist >= 1000
		local fadeFar = opts.fadeFar and opts.fadeFar() or false

		for item, entry in pairs(entries) do
			local part = getVisiblePart(item)
			if not part or (opts.shouldIgnore and opts.shouldIgnore(item)) then
				remove(item)
			else
				if entry.adornee ~= part then
					entry.adornee = part
					entry.bb.Adornee = part
				end

				local dist = pPos and (part.Position - pPos).Magnitude or 0
				if (not unlimited) and dist > maxDist then
					entry.bb.Enabled = false
				else
					entry.bb.Enabled = true
					entry.dot.Visible = showDot

					if fadeFar then
						local t = math.clamp(dist / math.max(unlimited and 400 or maxDist, 60), 0, 1)
						local px = math.floor(9 - t * 4 + 0.5)
						entry.dot.Size = UDim2.fromOffset(px, px)
						entry.dot.BackgroundTransparency = t * 0.6
						entry.stroke.Transparency = t * 0.65
						entry.lbl.TextTransparency = t * 0.55
					else
						entry.dot.Size = UDim2.fromOffset(8, 8)
						entry.dot.BackgroundTransparency = 0
						entry.stroke.Transparency = 0
						entry.lbl.TextTransparency = 0
					end

					if showName and showDist then
						entry.lbl.Visible = true
						entry.lbl.Text = string.format("%s [%dm]", item.Name, math.floor(dist + 0.5))
					elseif showName then
						entry.lbl.Visible = true
						entry.lbl.Text = item.Name
					elseif showDist then
						entry.lbl.Visible = true
						entry.lbl.Text = string.format("%dm", math.floor(dist + 0.5))
					else
						entry.lbl.Visible = false
					end
				end
			end
		end
	end

	local function scanLootFolder(folder, valid)
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Folder") then
				scanLootFolder(child, valid)
			elseif (child:IsA("Model") or child:IsA("BasePart")) and not (opts.shouldIgnore and opts.shouldIgnore(child)) then
				if getVisiblePart(child) then
					valid[child] = folder
					if not entries[child] then attach(child, folder) end
				end
			end
		end
	end

	local function sync()
		if not isActive then return end
		local valid = {}
		for _, folder in ipairs(opts.getFolders()) do
			if folder and folder.Parent then
				scanLootFolder(folder, valid)
			end
		end
		for item in pairs(entries) do
			if not valid[item] then remove(item) end
		end
		refreshVisuals()
	end

	local function update(active)
		isActive = active == true
		clear()
		if not isActive then return end
		for _, folder in ipairs(opts.getFolders()) do
			if folder then
				table.insert(folderConns, folder.ChildAdded:Connect(function(child)
					task.defer(function() if isActive then attach(child, folder) end end)
				end))
				table.insert(folderConns, folder.ChildRemoved:Connect(function(child) remove(child) end))
			end
		end
		sync()
		local myToken = token
		task.spawn(function()
			while isActive and token == myToken and not State.unloaded do
				task.wait(opts.interval or 0.35)
				if not (isActive and token == myToken and not State.unloaded) then break end
				sync()
			end
		end)
	end

	return { update = update, clear = clear, refreshVisuals = refreshVisuals }
end

local function createEntityEsp(opts)
	local entries = {}
	local isActive = false
	local token = 0

	local function remove(target)
		local entry = entries[target]
		if not entry then return end
		if entry.bb then pcall(function() entry.bb:Destroy() end) end
		if entry.chams then pcall(function() entry.chams:Destroy() end) end
		if entry.anchor then pcall(function() entry.anchor:Destroy() end) end
		entries[target] = nil
	end

	local function ensureAnchorAt(entry, pos)
		if not (entry.anchor and entry.anchor.Parent) then
			local a = Instance.new("Part")
			a.Name = "CsEspAnchor"
			a.Size = Vector3.new(1, 1, 1)
			a.Transparency = 1
			a.Anchored = true
			a.CanCollide = false
			a.CanQuery = false
			a.CanTouch = false
			a.CFrame = CFrame.new(pos)
			a.Parent = Workspace.CurrentCamera or Workspace
			entry.anchor = a
		else
			entry.anchor.CFrame = CFrame.new(pos)
		end
		return entry.anchor
	end

	local function clear()
		token = token + 1
		for target in pairs(entries) do remove(target) end
	end

	local function applyStyle(entry, target, pPos)
		local fillCol, outlineCol = opts.getColors()
		local showDot = opts.showDot()
		local showName = opts.showName()
		local showDist = opts.showDist()
		local wantChams = opts.showChams()

		entry.dot.BackgroundColor3 = fillCol
		entry.dot.Visible = showDot
		entry.lbl.TextColor3 = fillCol

		local part = getAnyPart(target)
		local pos = part and part.Position or getModelPosition(target)
		if part then
			if entry.bb.Adornee ~= part then entry.bb.Adornee = part end
			if entry.anchor then
				pcall(function() entry.anchor:Destroy() end)
				entry.anchor = nil
			end
		elseif pos then
			local anc = ensureAnchorAt(entry, pos)
			if entry.bb.Adornee ~= anc then entry.bb.Adornee = anc end
		end

		local dist = (pPos and pos) and math.floor((pos - pPos).Magnitude + 0.5) or nil
		local title = opts.getLabel and opts.getLabel(target) or target.Name
		if showName and showDist and dist then
			entry.lbl.Visible = true
			entry.lbl.Text = string.format("%s [%dm]", title, dist)
		elseif showName then
			entry.lbl.Visible = true
			entry.lbl.Text = title
		elseif showDist and dist then
			entry.lbl.Visible = true
			entry.lbl.Text = string.format("%dm", dist)
		else
			entry.lbl.Visible = false
		end

		if wantChams and not entry.chams then
			if target:IsA("BasePart") then
				local box = Instance.new("BoxHandleAdornment")
				box.Adornee = target
				box.Size = target.Size
				box.Color3 = fillCol
				box.Transparency = 0.45
				box.AlwaysOnTop = true
				box.ZIndex = 5
				box.Parent = screenGui
				entry.chams = box
			else
				local hl = Instance.new("Highlight")
				hl.Adornee = target
				hl.FillColor = fillCol
				hl.FillTransparency = 0.5
				hl.OutlineColor = outlineCol
				hl.OutlineTransparency = 0
				hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				hl.Parent = screenGui
				entry.chams = hl
			end
		elseif (not wantChams) and entry.chams then
			pcall(function() entry.chams:Destroy() end)
			entry.chams = nil
		elseif entry.chams then
			if entry.chams:IsA("Highlight") then
				entry.chams.FillColor = fillCol
				entry.chams.OutlineColor = outlineCol
			elseif entry.chams:IsA("BoxHandleAdornment") then
				entry.chams.Color3 = fillCol
			end
		end
	end

	local function sync()
		if not isActive then return end
		local targets = opts.getTargets()
		local valid = {}
		local pPos = getPlayerPos()

		for _, target in ipairs(targets) do
			if target and target.Parent then
				valid[target] = true
				if not entries[target] then
					local part = getAnyPart(target)
					local pos = part and part.Position or getModelPosition(target)
					if pos then
						local fillCol = opts.getColors()
						local tempEntry = { anchor = nil }
						local adornee = part or ensureAnchorAt(tempEntry, pos)
						local bb = Instance.new("BillboardGui")
						bb.Adornee = adornee
						bb.Size = UDim2.fromOffset(170, 32)
						bb.MaxDistance = 0
						bb.AlwaysOnTop = true
						bb.Parent = screenGui

						local dot = Instance.new("Frame")
						dot.Size = UDim2.fromOffset(10, 10)
						dot.AnchorPoint = Vector2.new(0.5, 0.5)
						dot.Position = UDim2.fromScale(0.5, 0.5)
						dot.BackgroundColor3 = fillCol
						dot.BorderSizePixel = 0
						dot.Parent = bb
						Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
						local st = Instance.new("UIStroke", dot)
						st.Color = Color3.fromRGB(0, 0, 0)
						st.Thickness = 1.2

						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1, 0, 0, 14)
						lbl.Position = UDim2.new(0, 0, 0.5, -19)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 12
						lbl.TextColor3 = fillCol
						lbl.TextStrokeTransparency = 0.25
						lbl.Parent = bb

						entries[target] = { bb = bb, dot = dot, lbl = lbl, chams = nil, anchor = tempEntry.anchor }
						if opts.onNewTarget then pcall(opts.onNewTarget, target) end
					end
				end
				if entries[target] then
					applyStyle(entries[target], target, pPos)
				end
			end
		end

		for target in pairs(entries) do
			if not valid[target] then remove(target) end
		end
	end

	local function update(active)
		isActive = active == true
		clear()
		if not isActive then return end
		sync()
		local myToken = token
		task.spawn(function()
			while isActive and token == myToken and not State.unloaded do
				task.wait(opts.interval or 0.35)
				if not (isActive and token == myToken and not State.unloaded) then break end
				sync()
			end
		end)
	end

	return { update = update, clear = clear, sync = sync }
end

ESP.scrap = createLootEsp({
	color = Color3.fromRGB(255, 210, 80),
	getFolders = function()
		local scrap = getScrapFolder()
		return scrap and { scrap } or {}
	end,
	showDot = function() return Config.scrapDot end,
	showDist = function() return Config.scrapDist end,
	maxDist = function() return Config.scrapMaxDist end,
	fadeFar = function() return Config.scrapFade end,
})

ESP.items = createLootEsp({
	color = Color3.fromRGB(90, 200, 255),
	getFolders = function()
		local map = Workspace:FindFirstChild("Map")
		if not map then return {} end
		local folders = {}
		local drops = map:FindFirstChild("Drops")
		if drops then table.insert(folders, drops) end
		if Config.itemsSpawners then
			local inter = map:FindFirstChild("Interactable")
			local spawners = inter and inter:FindFirstChild("Spawners")
			if spawners then table.insert(folders, spawners) end
		end
		return folders
	end,
	showDot = function() return Config.itemsDot end,
	showName = function() return Config.itemsNames end,
	showDist = function() return Config.itemsDist end,
	maxDist = function() return Config.itemsMaxDist end,
	fadeFar = function() return Config.itemsFade end,
	shouldIgnore = function(item) return Config.itemBlacklist[item.Name] == true end,
})

local function makeVirtualAnchor(name, pos, existingPart)
	if existingPart and existingPart.Parent then
		existingPart.CFrame = CFrame.new(pos)
		return existingPart
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(1, 1, 1)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(pos)
	p.Parent = Workspace.CurrentCamera or Workspace
	return p
end

local cachedTraderPos = nil
local cachedKillerPos = nil
local cachedKillerAt = 0

ESP.skillTower = createEntityEsp({
	getLabel = function() return T("esp_skilltower") end,
	getColors = function() return Color3.fromRGB(170, 120, 255), Color3.fromRGB(220, 190, 255) end,
	getTargets = function()
		loadMapLandmarksOnce()
		local st = Workspace:FindFirstChild("Skill Tower")
		if st then
			local pos = getModelPosition(st)
			if pos then
				State.cachedSkillTowerPos = pos
				if State.skillTowerAnchor and State.skillTowerAnchor.Parent then
					pcall(function() State.skillTowerAnchor:Destroy() end)
					State.skillTowerAnchor = nil
				end
				return { st }
			end
		end
		if State.cachedSkillTowerPos then
			State.skillTowerAnchor = makeVirtualAnchor("CsSkillTowerAnchor", State.cachedSkillTowerPos, State.skillTowerAnchor)
			return { State.skillTowerAnchor }
		end
		return {}
	end,
	showDot = function() return Config.skillTowerDot end,
	showName = function() return Config.skillTowerNames end,
	showDist = function() return Config.skillTowerDist end,
	showChams = function() return Config.skillTowerChams end,
})

ESP.killer = createEntityEsp({
	interval = 0.2,
	getLabel = function(target)
		if target == State.killerAnchor then return T("esp_killer") .. " (?)" end
		return T("esp_killer")
	end,
	getColors = function() return Color3.fromRGB(255, 65, 65), Color3.fromRGB(255, 160, 160) end,
	getTargets = function()
		local list = getCharacterTargets("Monster")
		if #list > 0 then
			local pos = getModelPosition(list[1])
			if pos then
				cachedKillerPos = pos
				cachedKillerAt = os.clock()
			end
			if State.killerAnchor and State.killerAnchor.Parent then
				pcall(function() State.killerAnchor:Destroy() end)
				State.killerAnchor = nil
			end
			return list
		end
		-- Если сейчас ночь и киллер только что выгрузился из стриминга (>350м), держим его последнюю точку до возвращения
		local cfg = ReplicatedStorage:FindFirstChild("Configuration")
		local cyc = cfg and cfg:FindFirstChild("Cycle")
		local isNight = (cyc and cyc:IsA("BoolValue") and cyc.Value == false)
		if isNight and cachedKillerPos and (os.clock() - cachedKillerAt) < 25 then
			State.killerAnchor = makeVirtualAnchor("CsKillerAnchor", cachedKillerPos, State.killerAnchor)
			return { State.killerAnchor }
		else
			if not isNight then cachedKillerPos = nil end
			if State.killerAnchor and State.killerAnchor.Parent then
				pcall(function() State.killerAnchor:Destroy() end)
				State.killerAnchor = nil
			end
		end
		return {}
	end,
	showDot = function() return Config.killerDot end,
	showName = function() return Config.killerNames end,
	showDist = function() return Config.killerDist end,
	showChams = function() return Config.killerChams end,
})

ESP.trader = createEntityEsp({
	getLabel = function(target)
		if target == State.traderAnchor then return T("esp_trader") .. " (~)" end
		return T("esp_trader")
	end,
	getColors = function()
		local c = TraderColors[Config.traderColorIdx] or TraderColors[1]
		return c.Fill, c.Outline
	end,
	getTargets = function()
		local list = getCharacterTargets("Dealer")
		if #list > 0 then
			local pos = getModelPosition(list[1])
			if pos then cachedTraderPos = pos end
			if State.traderAnchor and State.traderAnchor.Parent then
				pcall(function() State.traderAnchor:Destroy() end)
				State.traderAnchor = nil
			end
			return list
		end
		-- Днём: если Dealer выгрузился по StreamingEnabled, держим его последнюю точку или DealerPos
		local cfg = ReplicatedStorage:FindFirstChild("Configuration")
		local cyc = cfg and cfg:FindFirstChild("Cycle")
		local isDay = (cyc and cyc:IsA("BoolValue") and cyc.Value == true)
		if isDay then
			local fallbackPos = cachedTraderPos
			if not fallbackPos then
				local dp = Workspace:FindFirstChild("DealerPos")
				if dp and dp:IsA("BasePart") then fallbackPos = dp.Position end
			end
			if fallbackPos then
				State.traderAnchor = makeVirtualAnchor("CsTraderAnchor", fallbackPos, State.traderAnchor)
				return { State.traderAnchor }
			end
		else
			cachedTraderPos = nil
			if State.traderAnchor and State.traderAnchor.Parent then
				pcall(function() State.traderAnchor:Destroy() end)
				State.traderAnchor = nil
			end
		end
		return {}
	end,
	showDot = function() return Config.traderDot end,
	showName = function() return Config.traderNames end,
	showDist = function() return Config.traderDist end,
	showChams = function() return Config.traderChams end,
})

ESP.shop = createEntityEsp({
	getLabel = function() return T("esp_shop") end,
	getColors = function()
		local c = TraderColors[Config.shopColorIdx] or TraderColors[6]
		return c.Fill, c.Outline
	end,
	getTargets = getShopTargets,
	showDot = function() return Config.shopDot end,
	showName = function() return Config.shopNames end,
	showDist = function() return Config.shopDist end,
	showChams = function() return Config.shopChams end,
})

ESP.bandits = createEntityEsp({
	getLabel = function() return T("esp_bandit") end,
	getColors = function() return Color3.fromRGB(255, 165, 55), Color3.fromRGB(255, 220, 145) end,
	getTargets = getBanditTargets,
	showDot = function() return Config.banditsDot end,
	showName = function() return Config.banditsNames end,
	showDist = function() return Config.banditsDist end,
	showChams = function() return Config.banditsChams end,
})

ESP.mimics = createEntityEsp({
	getLabel = function(target) return T("esp_mimic") .. " (" .. target.Name .. ")" end,
	getColors = function() return Color3.fromRGB(255, 55, 145), Color3.fromRGB(255, 175, 210) end,
	getTargets = getMimicTargets,
	showDot = function() return Config.mimicsDot end,
	showName = function() return Config.mimicsNames end,
	showDist = function() return Config.mimicsDist end,
	showChams = function() return Config.mimicsChams end,
})

local alertedRare = setmetatable({}, { __mode = "k" })

local function checkRareGuiText(txt)
	if not (Config.espEnabled and Config.rareEnabled and Config.rareAlert) then return end
	if type(txt) ~= "string" or txt == "" then return end
	local low = string.lower(txt)
	if low:find("close your eyes", 1, true) or low:find("do not look", 1, true)
		or low:find("turn away", 1, true) or low:find("don't stare", 1, true) or low:find("dont stare", 1, true) then
		State.delusionUntil = os.clock() + 12
		showRareAlert("Delusion (25%)", true)
	end
end

if localPlayer then
	task.spawn(function()
		local pg = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 5)
		if not pg then return end
		local function watchRareLbl(d)
			if not d:IsA("TextLabel") then return end
			if d:IsDescendantOf(screenGui) then return end
			local ancGui = d:FindFirstAncestorOfClass("ScreenGui")
			if ancGui and (ancGui.Name == "WindUI" or ancGui.Name == GUI_NAME) then return end
			checkRareGuiText(d.Text)
			addConn(d:GetPropertyChangedSignal("Text"):Connect(function()
				if Config.espEnabled and Config.rareEnabled and Config.rareAlert then
					checkRareGuiText(d.Text)
				end
			end))
		end
		for _, d in ipairs(pg:GetDescendants()) do watchRareLbl(d) end
		addConn(pg.DescendantAdded:Connect(function(d)
			if d:IsA("TextLabel") then
				task.defer(function()
					if d and d.Parent then watchRareLbl(d) end
				end)
			end
		end))
	end)
end

ESP.rare = createEntityEsp({
	getLabel = function(target) return T("esp_rare") .. ": " .. target.Name end,
	getColors = function() return Color3.fromRGB(255, 235, 70), Color3.fromRGB(255, 120, 220) end,
	getTargets = getRareTargets,
	showDot = function() return Config.rareDot end,
	showName = function() return Config.rareNames end,
	showDist = function() return Config.rareDist end,
	showChams = function() return Config.rareChams end,
	onNewTarget = function(target)
		if not alertedRare[target] then
			alertedRare[target] = true
			showRareAlert(target.Name, true)
		end
	end,
})

local function refreshAllEsp()
	ESP.scrap.update(Config.espEnabled and Config.scrapEnabled)
	ESP.items.update(Config.espEnabled and Config.itemsEnabled)
	ESP.skillTower.update(Config.espEnabled and Config.skillTowerEnabled)
	ESP.killer.update(Config.espEnabled and Config.killerEnabled)
	ESP.trader.update(Config.espEnabled and Config.traderEnabled)
	ESP.shop.update(Config.espEnabled and Config.shopEnabled)
	ESP.bandits.update(Config.espEnabled and Config.banditsEnabled)
	ESP.mimics.update(Config.espEnabled and Config.mimicsEnabled)
	ESP.rare.update(Config.espEnabled and Config.rareEnabled)
end

local tabletFrame = (function()
-- === TABLET HUD (ТАЙМЕР + КИЛЛЕР + РЕДКИЙ 25%) ===
local tabletFrame = Instance.new("Frame")
tabletFrame.Name = "TabletHud"
tabletFrame.Size = UDim2.fromOffset(228, 0)
tabletFrame.AutomaticSize = Enum.AutomaticSize.Y
tabletFrame.Position = UDim2.new(1, -240, 0, 56)
tabletFrame.BackgroundColor3 = Color3.fromRGB(14, 15, 19)
tabletFrame.BackgroundTransparency = 0.12
tabletFrame.BorderSizePixel = 0
tabletFrame.Active = true
tabletFrame.Visible = false
tabletFrame.ZIndex = 50
tabletFrame.Parent = screenGui

Instance.new("UICorner", tabletFrame).CornerRadius = UDim.new(0, 7)
local tabletStroke = Instance.new("UIStroke", tabletFrame)
tabletStroke.Color = Color3.fromRGB(50, 54, 65)
tabletStroke.Thickness = 1.4

local tabletPad = Instance.new("UIPadding", tabletFrame)
tabletPad.PaddingTop = UDim.new(0, 7)
tabletPad.PaddingBottom = UDim.new(0, 8)
tabletPad.PaddingLeft = UDim.new(0, 10)
tabletPad.PaddingRight = UDim.new(0, 10)

local tabletList = Instance.new("UIListLayout", tabletFrame)
tabletList.Padding = UDim.new(0, 3)
tabletList.SortOrder = Enum.SortOrder.LayoutOrder

local rowTop = Instance.new("Frame")
rowTop.Size = UDim2.new(1, 0, 0, 19)
rowTop.BackgroundTransparency = 1
rowTop.LayoutOrder = 1
rowTop.Parent = tabletFrame

local timeLbl = Instance.new("TextLabel")
timeLbl.Size = UDim2.new(0.58, 0, 1, 0)
timeLbl.BackgroundTransparency = 1
timeLbl.Font = Enum.Font.GothamBold
timeLbl.TextSize = 12
timeLbl.TextXAlignment = Enum.TextXAlignment.Left
timeLbl.TextColor3 = Theme.White
timeLbl.Parent = rowTop

local phaseLbl = Instance.new("TextLabel")
phaseLbl.Size = UDim2.new(0.42, 0, 1, 0)
phaseLbl.Position = UDim2.new(0.58, 0, 0, 0)
phaseLbl.BackgroundTransparency = 1
phaseLbl.Font = Enum.Font.GothamBold
phaseLbl.TextSize = 10
phaseLbl.TextXAlignment = Enum.TextXAlignment.Right
phaseLbl.TextColor3 = Theme.Dim
phaseLbl.Parent = rowTop

local killerLbl = Instance.new("TextLabel")
killerLbl.Size = UDim2.new(1, 0, 0, 19)
killerLbl.BackgroundTransparency = 1
killerLbl.Font = Enum.Font.GothamBold
killerLbl.TextSize = 12
killerLbl.TextXAlignment = Enum.TextXAlignment.Left
killerLbl.TextColor3 = Theme.Dim
killerLbl.LayoutOrder = 2
killerLbl.Parent = tabletFrame

local rareHudLbl = Instance.new("TextLabel")
rareHudLbl.Size = UDim2.new(1, 0, 0, 0)
rareHudLbl.AutomaticSize = Enum.AutomaticSize.Y
rareHudLbl.BackgroundTransparency = 1
rareHudLbl.Font = Enum.Font.GothamBold
rareHudLbl.TextSize = 11
rareHudLbl.LineHeight = 1.15
rareHudLbl.TextWrapped = true
rareHudLbl.TextXAlignment = Enum.TextXAlignment.Left
rareHudLbl.TextYAlignment = Enum.TextYAlignment.Top
rareHudLbl.TextColor3 = Theme.Dim
rareHudLbl.LayoutOrder = 3
rareHudLbl.Parent = tabletFrame

-- Прямой хук на DelusionEncounter (25% редкий моб) и ночные ивенты
do
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local delRem = remotes and remotes:FindFirstChild("DelusionEncounter")
	if delRem and delRem:IsA("RemoteEvent") then
		addConn(delRem.OnClientEvent:Connect(function()
			State.delusionUntil = os.clock() + 12
			if Config.espEnabled and Config.rareEnabled and Config.rareAlert then
				showRareAlert("Delusion (25%)", true)
			end
		end))
	end

	local cfg = ReplicatedStorage:FindFirstChild("Configuration")
	local events = cfg and cfg:FindFirstChild("Events")
	if events then
		for _, ev in ipairs(events:GetChildren()) do
			if ev:IsA("BoolValue") then
				addConn(ev:GetPropertyChangedSignal("Value"):Connect(function()
					if ev.Value == true and Config.espEnabled and Config.rareEnabled and Config.rareAlert then
						if ev.Name == "Mimic" or ev.Name == "RageHour" or ev.Name == "Blackout" then
							showRareAlert("Event: " .. ev.Name)
						end
					end
				end))
			end
		end
	end
end

local function detectRareStatus()
	local cfgCheck = ReplicatedStorage:FindFirstChild("Configuration")
	local cycleVal = cfgCheck and cfgCheck:FindFirstChild("Cycle")
	-- Днём (Cycle == true) Делюзион не активен — сбрасываем таймер сразу
	if cycleVal and cycleVal:IsA("BoolValue") and cycleVal.Value == true then
		State.delusionUntil = 0
	end
	if os.clock() < State.delusionUntil then
		return "live", "Delusion"
	end
	local rareList = getRareTargets()
	if #rareList > 0 then
		return "live", rareList[1].Name
	end
	local activeEvents = {}
	local cfg = ReplicatedStorage:FindFirstChild("Configuration")
	if cfg then
		local enraged = cfg:FindFirstChild("Enraged")
		if enraged and enraged:IsA("BoolValue") and enraged.Value == true then
			table.insert(activeEvents, "ENRAGED")
		end
		local events = cfg:FindFirstChild("Events")
		if events then
			for _, ev in ipairs(events:GetChildren()) do
				if ev:IsA("BoolValue") and ev.Value == true then
					table.insert(activeEvents, ev.Name)
				end
			end
		end
	end
	if #activeEvents > 0 then
		return "soon", table.concat(activeEvents, ", ")
	end
	return "wait", nil
end

do
	local lastKillerDist = nil
	task.spawn(function()
		while not State.unloaded do
			task.wait(0.2)
			if not Config.tabletHud then
				tabletFrame.Visible = false
				lastKillerDist = nil
			else
				tabletFrame.Visible = true
				local cfgFolder = ReplicatedStorage:FindFirstChild("Configuration")
				local timeVal = cfgFolder and cfgFolder:FindFirstChild("Time")
				local infDay = cfgFolder and cfgFolder:FindFirstChild("InfDay")
				local timeText = (timeVal and tostring(timeVal.Value)) or "--:--"
				if infDay and infDay.Value == true then timeText = timeText .. " ∞" end
				timeLbl.Text = T("hud_time") .. "  " .. timeText

				local _, nearestDist = getNearestMonster(getPlayerPos())
				if nearestDist then
					phaseLbl.Text = T("hud_hunt")
					phaseLbl.TextColor3 = Theme.Red

					local arrow = "•"
					local arrowCol = Theme.White
					if lastKillerDist then
						if nearestDist < lastKillerDist - 1.2 then
							arrow = "▲"
							arrowCol = Theme.Red
						elseif nearestDist > lastKillerDist + 1.2 then
							arrow = "▼"
							arrowCol = Theme.Green
						end
					end
					lastKillerDist = nearestDist

					local rounded = math.floor(nearestDist + 0.5)
					killerLbl.Text = string.format("%s  %dm  %s", T("hud_killer"), rounded, arrow)
					if rounded <= Config.killerAlertDist then
						killerLbl.TextColor3 = Theme.Red
						tabletStroke.Color = Theme.Red
					else
						killerLbl.TextColor3 = arrowCol
						tabletStroke.Color = Color3.fromRGB(50, 54, 65)
					end
				else
					lastKillerDist = nil
					phaseLbl.Text = T("hud_calm")
					phaseLbl.TextColor3 = Color3.fromRGB(110, 200, 255)
					killerLbl.Text = T("hud_killer") .. "  " .. T("hud_none")
					killerLbl.TextColor3 = Theme.Dim
					tabletStroke.Color = Color3.fromRGB(50, 54, 65)
				end

				local rState, rInfo = detectRareStatus()
				if rState == "live" then
					rareHudLbl.Text = T("hud_rare") .. "  " .. T("hud_rare_live")
					rareHudLbl.TextColor3 = Color3.fromRGB(255, 100, 175)
				elseif rState == "soon" then
					rareHudLbl.Text = T("hud_rare") .. "  " .. T("hud_rare_soon") .. (rInfo and (" (" .. rInfo .. ")") or "")
					rareHudLbl.TextColor3 = Theme.Amber
				else
					rareHudLbl.Text = T("hud_rare") .. "  " .. T("hud_rare_wait")
					rareHudLbl.TextColor3 = Theme.Dim
				end
			end
		end
	end)
end

	return tabletFrame
end)()
local limbFrame = (function()
-- === LIMB HEALTH ALERT HUD (ПРЯМОЕ ЧТЕНИЕ Character.LimbStats: HD/TR/LA/RA/LL/RL — БЕЗ БИНТА И БЕЗ ЛАГОВ) ===
local limbFrame = Instance.new("Frame")
limbFrame.Name = "LimbAlertHud"
limbFrame.Size = UDim2.fromOffset(338, 56)
limbFrame.AnchorPoint = Vector2.new(0.5, 0)
limbFrame.Position = UDim2.new(0.5, 0, 0, 62)
limbFrame.BackgroundColor3 = Color3.fromRGB(22, 12, 15)
limbFrame.BackgroundTransparency = 0.12
limbFrame.BorderSizePixel = 0
limbFrame.Active = true
limbFrame.Visible = false
limbFrame.ZIndex = 55
limbFrame.Parent = screenGui

Instance.new("UICorner", limbFrame).CornerRadius = UDim.new(0, 7)
local limbStroke = Instance.new("UIStroke", limbFrame)
limbStroke.Color = Theme.Red
limbStroke.Thickness = 1.6

local limbPad = Instance.new("UIPadding", limbFrame)
limbPad.PaddingTop = UDim.new(0, 6)
limbPad.PaddingBottom = UDim.new(0, 6)
limbPad.PaddingLeft = UDim.new(0, 8)
limbPad.PaddingRight = UDim.new(0, 8)

local limbTitleLbl = Instance.new("TextLabel")
limbTitleLbl.Size = UDim2.new(1, 0, 0, 18)
limbTitleLbl.BackgroundTransparency = 1
limbTitleLbl.Font = Enum.Font.GothamBold
limbTitleLbl.TextSize = 12
limbTitleLbl.TextXAlignment = Enum.TextXAlignment.Center
limbTitleLbl.TextColor3 = Theme.Red
limbTitleLbl.Text = ""
limbTitleLbl.Parent = limbFrame

local limbDetailLbl = Instance.new("TextLabel")
limbDetailLbl.Size = UDim2.new(1, 0, 0, 22)
limbDetailLbl.Position = UDim2.new(0, 0, 0, 21)
limbDetailLbl.BackgroundTransparency = 1
limbDetailLbl.Font = Enum.Font.GothamBold
limbDetailLbl.TextSize = 11
limbDetailLbl.RichText = true
limbDetailLbl.TextXAlignment = Enum.TextXAlignment.Center
limbDetailLbl.TextColor3 = Theme.White
limbDetailLbl.Text = ""
limbDetailLbl.Parent = limbFrame

local LimbDefs = {
	{ code = "HD", lang = "limb_head", short = "HD", part = "Head" },
	{ code = "TR", lang = "limb_torso", short = "TR", part = "Torso" },
	{ code = "LA", lang = "limb_larm", short = "LA", part = "Left Arm" },
	{ code = "RA", lang = "limb_rarm", short = "RA", part = "Right Arm" },
	{ code = "LL", lang = "limb_lleg", short = "LL", part = "Left Leg" },
	{ code = "RL", lang = "limb_rleg", short = "RL", part = "Right Leg" },
}

local function formatLimbRichTag(shortName, pct, alertPct, blinkOn, isSevered)
	if isSevered or pct <= 0 then
		-- Оторванная конечность (0%): спокойный приглушённый бордово-сиреневый цвет, НИКОГДА не мигает!
		return string.format('<font color="#B85C7E">%s:0%%</font>', shortName)
	end
	local hex = "#E8E8EE"
	if pct <= alertPct then
		hex = blinkOn and "#FF4A4A" or "#FF9233"
		return string.format('<font color="%s"><b>%s:%d%%</b></font>', hex, shortName, pct)
	elseif pct <= 60 then
		hex = "#FFA940"
	elseif pct < 100 then
		hex = "#FFE066"
	end
	return string.format('<font color="%s">%s:%d%%</font>', hex, shortName, pct)
end

local function readAllLimbsHealth()
	local char, _, hum = getPlayerRoot()
	if not char or not hum or hum.Health <= 0 then return nil, false end

	local limbStats = char:FindFirstChild("LimbStats")
	local mult = (localPlayer and localPlayer:GetAttribute("LimbHealthMultiplier")) or 1
	local defaultMax = 100 * ((type(mult) == "number" and mult > 0) and mult or 1)

	local results = {}
	local foundAnyData = false

	for _, def in ipairs(LimbDefs) do
		local pct = nil
		local rawVal = nil
		if limbStats then
			local vObj = limbStats:FindFirstChild(def.code)
			if vObj and (vObj:IsA("NumberValue") or vObj:IsA("IntValue")) then
				local maxHp = vObj:GetAttribute("MaxHealth")
				if type(maxHp) ~= "number" or maxHp <= 0 then
					maxHp = defaultMax
				end
				rawVal = vObj.Value
				pct = math.clamp(math.floor((vObj.Value / maxHp) * 100 + 0.5), 0, 100)
				foundAnyData = true
			end
		end
		local part = char:FindFirstChild(def.part)
		-- Запасной вариант по Status-биллборду, если LimbStats ещё не создалась
		if pct == nil and part then
			local stBB = part:FindFirstChild("Status")
			if stBB then
				local lbl = stBB:FindFirstChildWhichIsA("TextLabel", true)
				if lbl and lbl.Text ~= "" then
					local num = tonumber(lbl.Text:match("(%d+%.?%d*)%%"))
					if num then
						pct = math.clamp(math.floor(num + 0.5), 0, 100)
						foundAnyData = true
					end
				end
			end
		end
		local isSevered = (rawVal ~= nil and rawVal <= 0) or (pct ~= nil and pct <= 0) or (foundAnyData and part == nil)
		if isSevered then pct = 0 end
		table.insert(results, { def = def, pct = pct, severed = isSevered })
	end

	return results, foundAnyData
end

do
	local blinkTick = false
	task.spawn(function()
		while not State.unloaded do
			task.wait(0.25)
			if not Config.limbAlert then
				limbFrame.Visible = false
			else
				local results, hasData = readAllLimbsHealth()
				if not results then
					limbFrame.Visible = false
				else
					local hasLow = false
					local hasDamaged = false
					for _, item in ipairs(results) do
						if item.pct ~= nil and not item.severed then
							-- Тревога и мигание ТОЛЬКО по живым конечностям (> 0%), которые ещё можно защитить или перевязать!
							if item.pct > 0 and item.pct <= Config.limbAlertPct then hasLow = true end
							if item.pct < 100 then hasDamaged = true end
						end
					end

					if hasLow then
						blinkTick = not blinkTick
						local richList = {}
						for _, item in ipairs(results) do
							if item.pct ~= nil then
								table.insert(richList, formatLimbRichTag(item.def.short, item.pct, Config.limbAlertPct, blinkTick, item.severed))
							end
						end
						limbFrame.Visible = true
						limbFrame.BackgroundColor3 = blinkTick and Color3.fromRGB(62, 14, 18) or Color3.fromRGB(20, 12, 15)
						limbStroke.Color = blinkTick and Color3.fromRGB(255, 65, 65) or Color3.fromRGB(255, 185, 65)
						limbTitleLbl.Text = "⚠ " .. T("limb_warn")
						limbTitleLbl.TextColor3 = blinkTick and Theme.White or Theme.Red
						limbDetailLbl.Text = table.concat(richList, " ")
					elseif Config.limbAlwaysShow then
						local richList = {}
						for _, item in ipairs(results) do
							if item.pct ~= nil then
								table.insert(richList, formatLimbRichTag(item.def.short, item.pct, Config.limbAlertPct, false, item.severed))
							end
						end
						limbFrame.Visible = true
						limbFrame.BackgroundColor3 = Color3.fromRGB(14, 15, 19)
						limbStroke.Color = hasDamaged and Color3.fromRGB(185, 130, 45) or Color3.fromRGB(50, 54, 65)
						if hasData and #richList > 0 then
							limbTitleLbl.Text = T("limb_ok")
							limbTitleLbl.TextColor3 = hasDamaged and Theme.Amber or Theme.Green
							limbDetailLbl.Text = table.concat(richList, " ")
						else
							limbTitleLbl.Text = T("limb_nodata")
							limbTitleLbl.TextColor3 = Theme.Amber
							limbDetailLbl.Text = "<= " .. tostring(Config.limbAlertPct) .. "%"
						end
					else
						limbFrame.Visible = false
					end
				end
			end
		end
	end)
end

	return limbFrame
end)()
local pressMiddleMouseBurst = (function()
-- === COMBAT: AUTO PARRY & AUTO SUPER (MMB BURST) ===
local function pressMiddleMouseBurst()
	local now = os.clock()
	if (now - State.lastSuperTime) < 0.4 then return end
	State.lastSuperTime = now
	State.inSuperUntil = now + 3.2

	task.spawn(function()
		local curCam = Workspace.CurrentCamera
		local cx = curCam and math.floor(curCam.ViewportSize.X * 0.5) or 500
		local cy = curCam and math.floor(curCam.ViewportSize.Y * 0.5) or 300
		local delaySec = math.max(0.025, Config.superIntervalMs / 1000)

		for _ = 1, Config.superClicks do
			if State.unloaded then break end
			if VIM then
				pcall(function() VIM:SendMouseButtonEvent(cx, cy, 2, true, game, 1) end)
				task.wait(0.025)
				pcall(function() VIM:SendMouseButtonEvent(cx, cy, 2, false, game, 1) end)
			end
			task.wait(delaySec)
		end
	end)
end

local function clearParryBlockers()
	local st = getPlayerStatsFolder()
	if not st then return nil end
	local att = st:FindFirstChild("Attacking")
	if att and att:IsA("BoolValue") and att.Value == true then
		pcall(function() att.Value = false end)
	end
	local using = st:FindFirstChild("Using")
	if using and using:IsA("BoolValue") and using.Value == true then
		pcall(function() using.Value = false end)
	end
	local kd = st:FindFirstChild("ParryingKD")
	if kd and kd:IsA("NumberValue") and kd.Value > 0 then
		pcall(function() kd.Value = 0 end)
	end
	return st
end

local function triggerParryInput()
	local keyName = ParryKeys[Config.parryKeyIdx] or "F"
	local holdSec = math.clamp((Config.parryHoldMs or 220) / 1000, 0.04, 0.55)
	local curCam = Workspace.CurrentCamera
	local cx = curCam and math.floor(curCam.ViewportSize.X * 0.5) or 500
	local cy = curCam and math.floor(curCam.ViewportSize.Y * 0.5) or 300

	-- Снимаем флаги Attacking/Using/ParryingKD в RS.Statistics, чтобы блок срабатывал даже во время твоего удара
	local st = clearParryBlockers()

	if VIM then
		pcall(function() VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1) end)
	end

	if keyName == "RMB" then
		if VIM then
			pcall(function() VIM:SendMouseButtonEvent(cx, cy, 1, false, game, 1) end)
			task.wait()
			clearParryBlockers()
			pcall(function() VIM:SendMouseButtonEvent(cx, cy, 1, true, game, 1) end)
			task.wait(holdSec)
			pcall(function() VIM:SendMouseButtonEvent(cx, cy, 1, false, game, 1) end)
		elseif mouse2press and mouse2release then
			pcall(mouse2release)
			task.wait()
			pcall(mouse2press)
			task.wait(holdSec)
			pcall(mouse2release)
		end
	else
		local kc = Enum.KeyCode[keyName]
		if kc and VIM then
			-- Отпускаем только если клавиша реально зажата (без лишнего кадра задержки и без сбивающего ретрая через 30мс!)
			if UIS:IsKeyDown(kc) then
				pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
				task.wait()
			end
			clearParryBlockers()
			pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
			task.wait(holdSec)
			pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
		end
	end
end

-- Точные AnimationId атак киллера из live-лога
local KnownMonsterAttackIds = {
	["88527200624767"] = true,
	["99648074841807"] = true,
	["135558160381817"] = true,
	["123494839557987"] = true,
}

local function extractAssetNum(idStr)
	if type(idStr) ~= "string" then return "" end
	return idStr:match("(%d+)") or ""
end

local function isAttackSwingTrack(track)
	if not track then return false end
	if track.Looped then return false end

	local animObj = track.Animation
	local numId = extractAssetNum(animObj and animObj.AnimationId or "")
	if numId ~= "" and KnownMonsterAttackIds[numId] then
		return true
	end

	-- Игнорируем анимации движения и базовые приоритеты
	local pr = track.Priority
	if pr == Enum.AnimationPriority.Core or pr == Enum.AnimationPriority.Idle or pr == Enum.AnimationPriority.Movement then
		return false
	end

	local name = string.lower((track.Name or "") .. " " .. (animObj and animObj.Name or ""))
	if name:find("walk", 1, true) or name:find("run", 1, true) or name:find("idle", 1, true)
		or name:find("chase", 1, true) or name:find("sprint", 1, true) or name:find("move", 1, true)
		or name:find("step", 1, true) or name:find("stun", 1, true) or name:find("parr", 1, true)
		or name:find("death", 1, true) or name:find("die", 1, true) or name:find("roar", 1, true)
		or name:find("scream", 1, true) or name:find("spawn", 1, true) then
		return false
	end

	if pr == Enum.AnimationPriority.Action or pr == Enum.AnimationPriority.Action2
		or pr == Enum.AnimationPriority.Action3 or pr == Enum.AnimationPriority.Action4 then
		return true
	end
	return false
end

-- === АВТОВЫБОР ОРУЖИЯ (КОГДА АКТИВЕН АВТОБЛОК ИЛИ АВТО-СУПЕР) ===
local UtilityToolNames = {
	bandage = true, soda = true, flashlight = true, tablet = true,
	bag = true, medkit = true, adrenaline = true, pills = true, key = true, map = true,
}

local WeaponPriority = {
	katana = 100,
	dualaxe = 95,
	sword = 90,
	spear = 85,
	shovel = 75,
	bat = 70,
}

local function isFistsTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local low = string.lower(tool.Name)
	return low:find("fist", 1, true) ~= nil or low:find("hand", 1, true) ~= nil or low:find("punch", 1, true) ~= nil
end

local function isUtilityTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local low = string.lower(tool.Name)
	if UtilityToolNames[low] then return true end
	for uName in pairs(UtilityToolNames) do
		if low:find(uName, 1, true) then return true end
	end
	return false
end

local function getToolDurability(tool)
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("NumberValue") or d:IsA("IntValue") then
			if string.lower(d.Name) == "durability" then
				return d.Value
			end
		end
	end
	local attrDur = tool:GetAttribute("Durability")
	if type(attrDur) == "number" then return attrDur end
	return nil
end

local function getWeaponScore(tool)
	if not tool or not tool:IsA("Tool") then return 0 end
	if isFistsTool(tool) or isUtilityTool(tool) then return 0 end
	local dur = getToolDurability(tool)
	if dur ~= nil and dur <= 0.05 then return 0 end

	local low = string.lower(tool.Name)
	local base = 0
	for k, sc in pairs(WeaponPriority) do
		if low:find(k, 1, true) then
			base = math.max(base, sc)
		end
	end
	if base == 0 then
		for _, d in ipairs(tool:GetDescendants()) do
			if (d:IsA("NumberValue") or d:IsA("IntValue")) and string.lower(d.Name) == "strength" then
				base = 60
				break
			end
		end
	end
	if base == 0 then return 0 end
	-- Предпочитаем более целое оружие при равном типе
	return base + (dur and math.clamp(dur, 0, 100) * 0.05 or 2)
end

local lastAutoEquipTime = 0
local function ensureCombatWeaponEquipped(reason)
	-- reason: "broken" | "killer_near" | "parry_empty"
	if not Config.autoEquipWeapon then return end
	if not (Config.autoParry or Config.autoSuper) then return end
	local now = os.clock()
	if reason ~= "broken" and reason ~= "parry_empty" and (now - lastAutoEquipTime) < 0.35 then
		return
	end

	if State.isOpen then return end
	local char, _, hum = getPlayerRoot()
	if not char or not hum or hum.Health <= 0 then return end
	if isPlayerIncapacitated(hum) then return end
	local st = getPlayerStatsFolder()
	local usingVal = st and st:FindFirstChild("Using")
	if usingVal and usingVal:IsA("BoolValue") and usingVal.Value == true then return end
	local backpack = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	local equipped = char:FindFirstChildOfClass("Tool")
	if equipped then
		-- Если уже в руках целое оружие, кулаки или бинт/сода — НИКОГДА не отменяем выбор игрока!
		if getWeaponScore(equipped) > 0 or isFistsTool(equipped) or isUtilityTool(equipped) then
			return
		end
	end

	-- Ищем лучшее целое оружие в инвентаре
	local bestWeapon, bestScore = nil, 0
	local fistsTool = nil
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			if isFistsTool(item) then
				fistsTool = item
			else
				local sc = getWeaponScore(item)
				if sc > bestScore then
					bestScore = sc
					bestWeapon = item
				end
			end
		end
	end

	if bestWeapon then
		lastAutoEquipTime = now
		pcall(function() hum:EquipTool(bestWeapon) end)
		return
	end

	-- Оружия нет — берём кулаки (только если руки пусты)
	if not equipped then
		if fistsTool then
			lastAutoEquipTime = now
			pcall(function() hum:EquipTool(fistsTool) end)
		else
			lastAutoEquipTime = now
			if VIM then
				pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.One, false, game) end)
				task.delay(0.03, function()
					pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.One, false, game) end)
				end)
			end
		end
	end
end

do
	local lastHeldWeapon = nil
	task.spawn(function()
		while not State.unloaded do
			task.wait(0.18)
			if Config.autoEquipWeapon and (Config.autoParry or Config.autoSuper) and not State.isOpen then
				local char, _, hum = getPlayerRoot()
				local st = getPlayerStatsFolder()
				local usingVal = st and st:FindFirstChild("Using")
				local isUsing = usingVal and usingVal:IsA("BoolValue") and usingVal.Value == true
				if not char or not hum or hum.Health <= 0 or isUsing or isPlayerIncapacitated(hum) then
					-- Пока персонаж лежит / в рэгдолле / хилится — НИКОГДА не достаём оружие и сбрасываем lastHeldWeapon!
					lastHeldWeapon = nil
				else
				local backpack = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
				local eq = char and char:FindFirstChildOfClass("Tool")

				if eq and getWeaponScore(eq) > 0 then
					lastHeldWeapon = eq
				else
					-- 1. Проверяем, СЛОМАЛОСЬ ли прошлое оружие (удалено из игры или прочность 0), а не просто убрано в рюкзак
					if lastHeldWeapon then
						local dur = getToolDurability(lastHeldWeapon)
						local inBackpack = backpack and (lastHeldWeapon.Parent == backpack)
						local broke = (not lastHeldWeapon.Parent) or (dur ~= nil and dur <= 0.05)
						lastHeldWeapon = nil
						if broke and not inBackpack and not eq then
							ensureCombatWeaponEquipped("broken")
						end
					end

					-- 2. Если руки полностью пустые (ни кулаков, ни бинта, ни оружия), достаём ТОЛЬКО когда киллер ближе autoEquipRange (по умолчанию 100м)
					if not eq then
						local pPos = getPlayerPos()
						local _, mDist = getNearestMonster(pPos)
						if mDist and mDist <= (Config.autoEquipRange or 100) then
							ensureCombatWeaponEquipped("killer_near")
						end
					end
				end
				end
			else
				lastHeldWeapon = nil
			end
		end
	end)
end

-- Событийное авто-парирование (точный тайминг Перфект-блока без гонки с резервным трекером!)
do
	local hookedAnimators = setmetatable({}, { __mode = "k" })
	local handledTracks = setmetatable({}, { __mode = "k" })
	local parryInProgress = false

	local function executeParryFor(monster)
		if State.isOpen then return false end
		local _, _, myHum = getPlayerRoot()
		if not myHum or isPlayerIncapacitated(myHum) then return false end
		local now = os.clock()
		if parryInProgress or (now - State.lastParryTime) < (Config.parryCooldownMs / 1000) then
			return false
		end
		State.lastParryTime = now
		parryInProgress = true

		task.spawn(function()
			local char = localPlayer and localPlayer.Character
			if char and not char:FindFirstChildOfClass("Tool") then
				ensureCombatWeaponEquipped("parry_empty")
			end
			triggerParryInput()
			parryInProgress = false
			if Config.autoSuper and SuperTriggerModes[Config.superModeIdx] == "AfterParry" then
				task.wait(0.06)
				pressMiddleMouseBurst()
			end
		end)
		return true
	end

	local function hookMonsterParry(monster)
		local hum = monster and monster:FindFirstChildOfClass("Humanoid")
		local anim = hum and hum:FindFirstChildOfClass("Animator")
		if not anim or hookedAnimators[anim] then return end
		hookedAnimators[anim] = true

		addConn(anim.AnimationPlayed:Connect(function(track)
			if not Config.autoParry or State.unloaded then return end
			if not isAttackSwingTrack(track) then return end

			-- Сразу помечаем трек обработанным, чтобы резервный цикл НЕ срабатывал раньше времени и не сбивал Перфект-блок!
			handledTracks[track] = true

			local pPos = getPlayerPos()
			local mPart = getAnyPart(monster)
			if not pPos or not mPart then return end

			local startDist = (mPart.Position - pPos).Magnitude
			if startDist > (Config.parryRange + 14) then return end

			task.spawn(function()
				local startedAt = os.clock()
				local reactDelay = math.max(0, (Config.parryDelayMs or 100) / 1000)
				local maxTrackWindow = math.max(0.5, reactDelay + 0.35)

				while Config.autoParry and not State.unloaded do
					local elapsed = os.clock() - startedAt
					if elapsed > maxTrackWindow or not track.IsPlaying then
						break
					end
					local pNow = getPlayerPos()
					local mNow = getAnyPart(monster)
					if not pNow or not mNow then break end

					local dNow = (mNow.Position - pNow).Magnitude
					-- Чётко соблюдаем reactDelay даже вплотную, чтобы попадать ровно в окно Perfect Parry!
					if dNow <= Config.parryRange and elapsed >= reactDelay then
						executeParryFor(monster)
						break
					end
					RunService.Heartbeat:Wait()
				end
			end)
		end))
	end

	-- Резервный трекер: подхватывает ТОЛЬКО пропущенный трек и ТОЛЬКО после reactDelay
	task.spawn(function()
		local lastHookScan = 0
		while not State.unloaded do
			local now = os.clock()
			if (now - lastHookScan) >= 0.5 then
				lastHookScan = now
				for _, m in ipairs(getCharacterTargets("Monster")) do
					hookMonsterParry(m)
				end
			end

			if Config.autoParry and not parryInProgress and (now - State.lastParryTime) >= (Config.parryCooldownMs / 1000) then
				local pPos = getPlayerPos()
				if pPos then
					local monster, dist = getNearestMonster(pPos)
					if monster and dist and dist <= Config.parryRange then
						local hum = monster:FindFirstChildOfClass("Humanoid")
						local anim = hum and hum:FindFirstChildOfClass("Animator")
						if anim then
							local reactDelay = math.max(0, (Config.parryDelayMs or 100) / 1000)
							local okT, tracks = pcall(function() return anim:GetPlayingAnimationTracks() end)
							if okT and tracks then
								for _, tr in ipairs(tracks) do
									if not handledTracks[tr] and isAttackSwingTrack(tr) and tr.TimePosition >= reactDelay and tr.TimePosition < 0.45 then
										handledTracks[tr] = true
										executeParryFor(monster)
										break
									end
								end
							end
						end
					end
				end
			end
			task.wait(0.03)
		end
	end)
end

-- Точный перехват PerfectParry (RemoteEvent + PlayerGui.HUD.PerfectParry) для авто супер-анимации (КМ)
do
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local ppRemote = remotes and remotes:FindFirstChild("PerfectParry")
	if ppRemote and ppRemote:IsA("RemoteEvent") then
		addConn(ppRemote.OnClientEvent:Connect(function()
			State.inSuperUntil = math.max(State.inSuperUntil, os.clock() + 3.5)
			if Config.autoSuper and SuperTriggerModes[Config.superModeIdx] == "Auto" then
				pressMiddleMouseBurst()
			end
		end))
	end
end

if localPlayer then
	task.spawn(function()
		local pg = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 5)
		if not pg then return end

		local function hookPerfectParryFrame(frame)
			if not (frame and frame:IsA("GuiObject")) then return end
			if frame.Visible and Config.autoSuper and SuperTriggerModes[Config.superModeIdx] == "Auto" then
				pressMiddleMouseBurst()
			end
			addConn(frame:GetPropertyChangedSignal("Visible"):Connect(function()
				if frame.Visible and Config.autoSuper and SuperTriggerModes[Config.superModeIdx] == "Auto" then
					pressMiddleMouseBurst()
				end
			end))
		end

		local hud = pg:FindFirstChild("HUD")
		local ppFrame = hud and hud:FindFirstChild("PerfectParry")
		if ppFrame then
			hookPerfectParryFrame(ppFrame)
		end

		addConn(pg.DescendantAdded:Connect(function(desc)
			if desc.Name == "PerfectParry" and desc:IsA("GuiObject") then
				hookPerfectParryFrame(desc)
			end
		end))
	end)
end

	return pressMiddleMouseBurst
end)()
local setFullbright, setNoFog = (function()
-- === ОСВЕЩЕНИЕ (FULLBRIGHT / NO FOG — ЛЁГКИЙ РЕЖИМ БЕЗ ЛАГОВ ПРОГРУЗКИ) ===
local origFB = nil
local origFog = nil
local origAtmospheres = {}
local cachedAtmospheres = {}
local FB_AMBIENT = Color3.fromRGB(165, 165, 165)
local lightingRenderConn = nil

local function registerAtmosphere(atm)
	if not (atm and atm:IsA("Atmosphere")) then return end
	cachedAtmospheres[atm] = true
	if Config.noFog then
		if not origAtmospheres[atm] then
			origAtmospheres[atm] = { Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare }
		end
		atm.Density = 0
		atm.Haze = 0
		atm.Glare = 0
	end
end

for _, ch in ipairs(Lighting:GetChildren()) do
	if ch:IsA("Atmosphere") then cachedAtmospheres[ch] = true end
end
addConn(Lighting.ChildAdded:Connect(function(ch)
	if ch:IsA("Atmosphere") then registerAtmosphere(ch) end
end))
addConn(Lighting.ChildRemoved:Connect(function(ch)
	cachedAtmospheres[ch] = nil
	origAtmospheres[ch] = nil
end))

local function stopLightingLoopIfIdle()
	if not Config.fullbright and not Config.noFog then
		if lightingRenderConn then
			lightingRenderConn:Disconnect()
			lightingRenderConn = nil
		end
	end
end

local function ensureLightingLoop()
	if lightingRenderConn or State.unloaded then return end
	-- Переписываем только дешёвые uniform-параметры перед рендером, не трогая GlobalShadows / ClockTime / EnvironmentDiffuseScale
	lightingRenderConn = RunService.RenderStepped:Connect(function()
		if State.unloaded then return end
		if Config.fullbright then
			if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end
			if Lighting.Ambient ~= FB_AMBIENT then Lighting.Ambient = FB_AMBIENT end
			if Lighting.OutdoorAmbient ~= FB_AMBIENT then Lighting.OutdoorAmbient = FB_AMBIENT end
			if Lighting.ExposureCompensation ~= 0.35 then Lighting.ExposureCompensation = 0.35 end
		end
		if Config.noFog then
			if Lighting.FogStart ~= 2000 then Lighting.FogStart = 2000 end
			if Lighting.FogEnd ~= 2600 then Lighting.FogEnd = 2600 end
			for atm in pairs(cachedAtmospheres) do
				if atm and atm.Parent then
					if atm.Density > 0.005 then atm.Density = 0 end
					if atm.Haze > 0.005 then atm.Haze = 0 end
					if atm.Glare > 0.005 then atm.Glare = 0 end
				else
					cachedAtmospheres[atm] = nil
				end
			end
		end
	end)
end

local function setFullbright(enabled)
	Config.fullbright = enabled == true
	if Config.fullbright then
		if not origFB then
			origFB = {
				Brightness = Lighting.Brightness,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				ExposureCompensation = Lighting.ExposureCompensation,
			}
		end
		ensureLightingLoop()
	else
		stopLightingLoopIfIdle()
		if origFB then
			pcall(function()
				Lighting.Brightness = origFB.Brightness
				Lighting.Ambient = origFB.Ambient
				Lighting.OutdoorAmbient = origFB.OutdoorAmbient
				Lighting.ExposureCompensation = origFB.ExposureCompensation
			end)
			origFB = nil
		end
	end
end

local function setNoFog(enabled)
	Config.noFog = enabled == true
	if Config.noFog then
		if not origFog then
			origFog = {
				FogStart = Lighting.FogStart,
				FogEnd = Lighting.FogEnd,
			}
		end
		for atm in pairs(cachedAtmospheres) do
			if atm and atm.Parent and not origAtmospheres[atm] then
				origAtmospheres[atm] = { Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare }
			end
		end
		ensureLightingLoop()
	else
		stopLightingLoopIfIdle()
		if origFog then
			pcall(function()
				Lighting.FogStart = origFog.FogStart
				Lighting.FogEnd = origFog.FogEnd
			end)
			origFog = nil
		end
		for atm, data in pairs(origAtmospheres) do
			if atm and atm.Parent then
				pcall(function()
					atm.Density = data.Density
					atm.Haze = data.Haze
					atm.Glare = data.Glare
				end)
			end
		end
		table.clear(origAtmospheres)
	end
end

	return setFullbright, setNoFog
end)()
local Zoom = (function()
-- === NO KILLER CAM ZOOM v20 (0% FPS: FOV + ANTI-YANK 3-STAGE + NO SHAKE + MUTE SCARE SOUND) ===
local cameraConfigTables = {}
local cameraTablesScanned = false
local disabledZoomConns = {}
local disabledShakeConns = {}
local origFearless = nil
local fearlessConn = nil
local disabledAlignScript = nil
local disabledShakingScript = nil

local FovCtrlMod = nil
local FovCtrlOrig = {}
local ShakerOrig = {}
local SoundModOrig = {}
local LiveFovLogFn = nil
local zoomSuppressUntil = 0

local function getDynamicBaseFov()
	local st = getPlayerStatsFolder()
	local fm = st and st:FindFirstChild("FovMultiplier")
	if fm and fm:IsA("NumberValue") and fm.Value >= 55 and fm.Value <= 105 then
		return fm.Value
	end
	if FovCtrlMod and type(FovCtrlMod.getBase) == "function" then
		local okB, b = pcall(FovCtrlMod.getBase)
		if okB and type(b) == "number" and b >= 55 and b <= 105 then
			return b
		end
	end
	return 70
end

local function isMapModeCamera(c)
	if not c then return false end
	return c.CFrame.Position.Y > 75 and c.CFrame.LookVector.Y < -0.72
end

local function getCallerSummary()
	local parts = {}
	if debug and debug.info then
		local ok2, s2, l2 = pcall(debug.info, 3, "sl")
		if ok2 and s2 then table.insert(parts, tostring(s2) .. ":" .. tostring(l2 or "?")) end
		local ok3, s3, l3 = pcall(debug.info, 4, "sl")
		if ok3 and s3 then table.insert(parts, tostring(s3) .. ":" .. tostring(l3 or "?")) end
	end
	if #parts == 0 and getfenv then
		local okE, env = pcall(getfenv, 3)
		local scr = okE and type(env) == "table" and rawget(env, "script") or nil
		if scr and typeof(scr) == "Instance" then
			table.insert(parts, scr:GetFullName())
		end
	end
	return #parts > 0 and table.concat(parts, " <- ") or "?"
end

local RecentSoundLog = {}
local function recordRecentSound(snd)
	if not (snd and snd:IsA("Sound")) then return end
	local low = string.lower(snd.Name)
	if low:find("step", 1, true) or low:find("foot", 1, true) or low:find("walk", 1, true)
		or low:find("run", 1, true) or low:find("rain", 1, true) or low:find("fire", 1, true)
		or low:find("wind", 1, true) or low == "click" or low == "ui" then
		return
	end
	local entry = string.format("[%.1f] %s (id=%s loop=%s len=%.1f v=%.2f)",
		os.clock() % 1000, snd:GetFullName(), tostring(snd.SoundId), tostring(snd.Looped), snd.TimeLength, snd.Volume)
	table.insert(RecentSoundLog, entry)
	if #RecentSoundLog > 20 then table.remove(RecentSoundLog, 1) end
end
State.getRecentSounds = function() return RecentSoundLog end

local function isScareSoundName(name)
	if type(name) ~= "string" or name == "" then return false end
	local low = string.lower(name)
	-- Никогда не трогаем боевые, интерфейсные и фоновые звуки
	if low == "ui" or low == "click" or low == "hit_heavy" or low == "deathsound" or low == "cut"
		or low:find("music", 1, true) or low:find("ambien", 1, true) or low:find("rain", 1, true)
		or low:find("step", 1, true) or low:find("walk", 1, true) or low:find("run", 1, true)
		or low:find("parry", 1, true) or low:find("swing", 1, true) or low:find("hit", 1, true)
		or low:find("slash", 1, true) or low:find("scrap", 1, true) or low:find("door", 1, true) then
		return false
	end
	return low:find("seen", 1, true) ~= nil
		or low:find("spot", 1, true) ~= nil
		or low:find("scare", 1, true) ~= nil
		or low:find("scream", 1, true) ~= nil
		or low:find("focus", 1, true) ~= nil
		or low:find("sting", 1, true) ~= nil
		or low:find("prechase", 1, true) ~= nil
		or low:find("jumpsc", 1, true) ~= nil
		or low:find("zoom", 1, true) ~= nil
		or low:find("alert", 1, true) ~= nil
		or low:find("horror", 1, true) ~= nil
end

-- Точные ID звуков обнаружения/скримера киллера (включая Character.Head.Spotted и Character.Client.seen!)
local CharacterSpotIds = {
	["117324768225014"] = true, -- Character.Head.Spotted (тот самый повторяющийся звук при виде киллера!)
	["9042536620"] = true, -- Character.Client.seen (второй звук обнаружения!)
}
local ZoomScareIds = {
	["117324768225014"] = true, -- Character.Head.Spotted
	["9042536620"] = true, -- Character.Client.seen
	["13211485703"] = true, -- Effects.Focus
	["135397545029947"] = true, -- PartForSounds.Out
	["91303498400503"] = true, -- PartForSounds.In
	["137261052408321"] = true, -- Effects.SFX
	["836142578"] = true, -- Effects.sfx / Play
	["71159461717880"] = true, -- Effects.C
	["7776060264"] = true, -- Effects.up
	["176554627"] = true, -- Effects.Sound
	["176651233"] = true, -- Effects.Sound
}

local EffectsScareOnlyNames = {
	focus = true, sfx = true, play = true, sound = true, c = true, up = true,
}

local function extractSoundNum(idStr)
	if type(idStr) ~= "string" then return "" end
	return idStr:match("(%d+)") or ""
end

local function isProtectedGameplaySound(snd)
	if not (snd and snd:IsA("Sound")) then return true end
	local low = string.lower(snd.Name)
	if low == "ui" or low == "click" or low == "hit_heavy" or low == "deathsound" or low == "cut"
		or low:find("step", 1, true) or low:find("foot", 1, true) or low:find("walk", 1, true)
		or low:find("parry", 1, true) or low:find("swing", 1, true) or low:find("hit", 1, true)
		or low:find("slash", 1, true) or low:find("scrap", 1, true) or low:find("rain", 1, true)
		or low:find("wind", 1, true) or low:find("bg", 1, true) or low:find("music", 1, true)
		or low:find("theme", 1, true) then
		return true
	end
	local bg = Workspace:FindFirstChild("BackgroundMusic")
	if bg and snd:IsDescendantOf(bg) then return true end
	-- На персонаже защищаем оружие/шаги/боёвку, НО НЕ Head.Spotted и Client.seen!
	if localPlayer and localPlayer.Character and snd:IsDescendantOf(localPlayer.Character) then
		local num = extractSoundNum(snd.SoundId)
		if (num ~= "" and CharacterSpotIds[num]) or low == "spotted" or low == "seen" then
			return false
		end
		return true
	end
	local chars = Workspace:FindFirstChild("Characters")
	local mon = chars and chars:FindFirstChild("Monster")
	if mon and snd:IsDescendantOf(mon) then return true end
	return false
end

local mutedSoundOrigVol = setmetatable({}, { __mode = "k" })
local watchedSounds = setmetatable({}, { __mode = "k" })
local watchedContainers = setmetatable({}, { __mode = "k" })
local soundWatchConns = {}
local soundHooksInstalled = false
local refreshRemotesFn = nil

local function silenceSoundInstance(snd)
	if not (snd and snd:IsA("Sound")) then return end
	if mutedSoundOrigVol[snd] == nil and snd.Volume > 0 then
		mutedSoundOrigVol[snd] = snd.Volume
	end
	pcall(function()
		if snd.IsPlaying then snd:Stop() end
		if snd.Volume ~= 0 then snd.Volume = 0 end
	end)
end

local function restoreMutedSounds()
	for snd, vol in pairs(mutedSoundOrigVol) do
		if snd and snd.Parent then
			pcall(function() snd.Volume = vol end)
		end
	end
	table.clear(mutedSoundOrigVol)
end

local function shouldMuteSoundNow(snd)
	if not (Config.noKillerZoom and Config.noZoomMuteSound) then return false end
	local low = string.lower(snd.Name)
	local num = extractSoundNum(snd.SoundId)

	-- 0. Главные виновники повторяющегося звука обнаружения (Character.Head.Spotted + Character.Client.seen) — глушим ВСЕГДА!
	if (num ~= "" and CharacterSpotIds[num]) or (localPlayer and localPlayer.Character and snd:IsDescendantOf(localPlayer.Character) and (low == "spotted" or low == "seen")) then
		return true
	end

	if isPlayerInFinisher() then return false end
	if isProtectedGameplaySound(snd) then return false end

	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	local eff = pg and pg:FindFirstChild("Effects")
	local pfs = Workspace:FindFirstChild("PartForSounds")
	local inEffects = eff and snd:IsDescendantOf(eff)
	local inPfs = pfs and snd:IsDescendantOf(pfs)
	local inSndSvc = snd:IsDescendantOf(SoundService)

	-- 1. Точные ID звуков зума/обнаружения внутри Effects / PartForSounds / SoundService / Camera
	if num ~= "" and ZoomScareIds[num] and (inEffects or inPfs or inSndSvc or (Workspace.CurrentCamera and snd:IsDescendantOf(Workspace.CurrentCamera))) then
		return true
	end

	-- 2. Явные звуки скримера внутри Effects / PartForSounds / SoundService
	if inEffects and EffectsScareOnlyNames[low] then
		return true
	end
	if (inEffects or inPfs or inSndSvc) and isScareSoundName(snd.Name) then
		return true
	end
	return false
end

local function stopActiveSpotSoundsBurst()
	if not (Config.noKillerZoom and Config.noZoomMuteSound) then return end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	local pools = {
		localPlayer and localPlayer.Character or nil,
		Workspace:FindFirstChild("PartForSounds"),
		SoundService,
		Workspace.CurrentCamera,
		pg and pg:FindFirstChild("Effects") or nil,
	}
	for _, root in ipairs(pools) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Sound") and shouldMuteSoundNow(d) then
					silenceSoundInstance(d)
				end
			end
		end
	end
end

local function watchSingleSound(snd)
	if not (snd and snd:IsA("Sound")) or watchedSounds[snd] then return end
	watchedSounds[snd] = true

	local function onSoundCheck(isStart)
		if State.unloaded then return end
		if isStart then
			recordRecentSound(snd)
			if LiveFovLogFn and not isProtectedGameplaySound(snd) then
				pcall(LiveFovLogFn, "PLAY_SND:" .. snd:GetFullName(), "id=" .. tostring(snd.SoundId) .. " vol=" .. string.format("%.2f", snd.Volume))
			end
		end
		if shouldMuteSoundNow(snd) then
			silenceSoundInstance(snd)
		end
	end

	table.insert(soundWatchConns, snd.Played:Connect(function() onSoundCheck(true) end))
	table.insert(soundWatchConns, snd:GetPropertyChangedSignal("IsPlaying"):Connect(function()
		if snd.IsPlaying then onSoundCheck(true) end
	end))
	table.insert(soundWatchConns, snd:GetPropertyChangedSignal("Volume"):Connect(function()
		if snd.Volume > 0 and shouldMuteSoundNow(snd) then
			silenceSoundInstance(snd)
		end
	end))
	if shouldMuteSoundNow(snd) then
		silenceSoundInstance(snd)
	end
end

local function watchSoundContainer(root)
	if not root or watchedContainers[root] then return end
	watchedContainers[root] = true
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Sound") then watchSingleSound(d) end
	end
	table.insert(soundWatchConns, root.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then watchSingleSound(d) end
	end))
end

local function ensureSoundHooksInstalled()
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	watchSoundContainer(Workspace:FindFirstChild("PartForSounds"))
	watchSoundContainer(SoundService)
	watchSoundContainer(Workspace.CurrentCamera)
	watchSoundContainer(Workspace:FindFirstChild("BackgroundMusic"))
	if localPlayer and localPlayer.Character then
		watchSoundContainer(localPlayer.Character)
	end
	if pg then
		local eff = pg:FindFirstChild("Effects")
		if eff then watchSoundContainer(eff) end
	end

	if soundHooksInstalled then return end
	soundHooksInstalled = true

	if pg then
		table.insert(soundWatchConns, pg.ChildAdded:Connect(function(ch)
			if ch.Name == "Effects" then
				watchSoundContainer(ch)
				if Config.noKillerZoom and refreshRemotesFn then
					task.delay(0.25, refreshRemotesFn)
					task.delay(1.2, refreshRemotesFn)
				end
			end
		end))
	end

	-- Оборачиваем ReliableSoundPlayback / StaticAudioPlayback ТОЛЬКО для звуков зума (удары и супер-атаки не трогаем!)
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		if not mods then return end
		for _, modName in ipairs({ "ReliableSoundPlayback", "StaticAudioPlayback" }) do
			local ms = mods:FindFirstChild(modName)
			if ms and ms:IsA("ModuleScript") then
				local okR, tbl = pcall(require, ms)
				if okR and type(tbl) == "table" then
					SoundModOrig[tbl] = {}
					for k, fn in pairs(tbl) do
						if type(fn) == "function" then
							SoundModOrig[tbl][k] = fn
							tbl[k] = function(...)
								local args = { ... }
								if LiveFovLogFn and k ~= "CleanupOwners" then
									local a1 = args[1] == tbl and args[2] or args[1]
									local a1Str = typeof(a1) == "Instance" and a1:GetFullName() or tostring(a1)
									pcall(LiveFovLogFn, modName .. "." .. tostring(k), a1Str .. " from=" .. getCallerSummary())
								end
								if Config.noKillerZoom and Config.noZoomMuteSound and not isPlayerInFinisher() then
									for _, a in ipairs(args) do
										if typeof(a) == "Instance" and a:IsA("Sound") then
											if shouldMuteSoundNow(a) then
												silenceSoundInstance(a)
												return
											end
										elseif type(a) == "string" and (isScareSoundName(a) or ZoomScareIds[extractSoundNum(a)]) then
											return
										end
									end
								end
								return fn(...)
							end
						end
					end
				end
			end
		end
	end)
end

local function restoreSoundHooks()
	for tbl, origs in pairs(SoundModOrig) do
		for k, fn in pairs(origs) do
			pcall(function() tbl[k] = fn end)
		end
	end
	table.clear(SoundModOrig)
	for _, c in ipairs(soundWatchConns) do pcall(function() c:Disconnect() end) end
	table.clear(soundWatchConns)
	table.clear(watchedContainers)
	restoreMutedSounds()
	soundHooksInstalled = false
end

-- Прямой перехват Shaker и CameraShaker (убивает тряску камеры у источника с 0% нагрузки на FPS)
local shakerHooked = false

local function hookShakerModulesOnce()
	if shakerHooked then return end
	shakerHooked = true
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		if not mods then return end
		for _, modName in ipairs({ "CameraShaker", "Shaker" }) do
			local ms = mods:FindFirstChild(modName)
			if ms and ms:IsA("ModuleScript") then
				local okR, tbl = pcall(require, ms)
				if okR and type(tbl) == "table" then
					ShakerOrig[tbl] = {}
					for k, fn in pairs(tbl) do
						if type(fn) == "function" then
							local lk = string.lower(tostring(k))
							if lk:find("shake", 1, true) or lk == "trigger" or lk == "emit" or lk == "add" or lk == "update" then
								ShakerOrig[tbl][k] = fn
								tbl[k] = function(...)
									if Config.noKillerZoom and Config.noZoomNoShake and not isPlayerInFinisher() then
										if lk == "update" then
											return CFrame.new()
										end
										return nil
									end
									return fn(...)
								end
							end
						end
					end
				end
			end
		end
	end)
end

local function restoreShakerModules()
	for tbl, origs in pairs(ShakerOrig) do
		for k, fn in pairs(origs) do
			pcall(function() tbl[k] = fn end)
		end
	end
	table.clear(ShakerOrig)
	shakerHooked = false
end

local function toggleCameraShakerConns(disable)
	if not getconnections then return end
	if disable then
		pcall(function()
			for _, conn in ipairs(getconnections(RunService.RenderStepped)) do
				if conn and conn.Enabled and conn.Disable and type(conn.Function) == "function" then
					local okE, env = pcall(_getfenv, conn.Function)
					local scr = okE and type(env) == "table" and rawget(env, "script") or nil
					if scr and typeof(scr) == "Instance" then
						local sn = scr.Name
						if sn == "CameraShaker" or sn == "Shaker" or sn == "Shaking" then
							pcall(function() conn:Disable() end)
							table.insert(disabledShakeConns, conn)
						end
					end
				end
			end
		end)
	else
		for _, conn in ipairs(disabledShakeConns) do
			pcall(function()
				if conn and conn.Enable then conn:Enable() end
			end)
		end
		table.clear(disabledShakeConns)
	end
end

local function setCameraShakingScriptDisabled(disable)
	local char = localPlayer and localPlayer.Character
	local cm = char and char:FindFirstChild("CameraModule")
	local sh = cm and cm:FindFirstChild("Shaking")
	if disable then
		if sh and sh:IsA("LocalScript") and not sh.Disabled then
			pcall(function() sh.Disabled = true end)
			disabledShakingScript = sh
		end
	else
		if disabledShakingScript and disabledShakingScript.Parent then
			pcall(function() disabledShakingScript.Disabled = false end)
		elseif sh and sh:IsA("LocalScript") and sh.Disabled then
			pcall(function() sh.Disabled = false end)
		end
		disabledShakingScript = nil
	end
end

-- Прямой перехват модуля ReplicatedStorage.Modules.FovController (без hookmetamethod, 0% нагрузки на FPS)
local function hookFovControllerOnce()
	if FovCtrlMod then return end
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local fcScript = mods and mods:FindFirstChild("FovController")
		if not fcScript then return end
		local fc = require(fcScript)
		if type(fc) ~= "table" then return end
		FovCtrlMod = fc

		if type(fc.setOverride) == "function" then
			FovCtrlOrig.setOverride = fc.setOverride
			fc.setOverride = function(...)
				local args = { ... }
				local off = (args[1] == fc) and 1 or 0
				if LiveFovLogFn then
					local argStrs = {}
					for idx = 1 + off, #args do table.insert(argStrs, tostring(args[idx])) end
					pcall(LiveFovLogFn, "setOverride(" .. table.concat(argStrs, ",") .. ")", "from=" .. getCallerSummary())
				end
				if Config.noKillerZoom and not isPlayerInFinisher() then
					-- ЛЮБОЙ setOverride вне Glory Kill (и 76.25, и 35) — это старт сцены обнаружения киллера!
					zoomSuppressUntil = os.clock() + 3.8
					task.defer(stopActiveSpotSoundsBurst)
					if Config.noZoomLockFov then
						if type(FovCtrlOrig.clearOverride) == "function" then
							pcall(FovCtrlOrig.clearOverride)
						elseif type(fc.clearOverride) == "function" then
							pcall(fc.clearOverride)
						end
						return
					end
				end
				return FovCtrlOrig.setOverride(...)
			end
		end

		if type(fc.clearOverride) == "function" then
			FovCtrlOrig.clearOverride = fc.clearOverride
			fc.clearOverride = function(...)
				if LiveFovLogFn then
					pcall(LiveFovLogFn, "clearOverride", "from=" .. getCallerSummary())
				end
				return FovCtrlOrig.clearOverride(...)
			end
		end

		if type(fc.setLayer) == "function" then
			FovCtrlOrig.setLayer = fc.setLayer
			fc.setLayer = function(...)
				local args = { ... }
				local off = (args[1] == fc) and 1 or 0
				local layerName = args[1 + off]
				local layerVal = args[2 + off]
				if LiveFovLogFn and not (layerName == "Run" and layerVal == 0) then
					pcall(LiveFovLogFn, "setLayer:" .. tostring(layerName), layerVal)
				end
				if Config.antiDelusion and type(layerName) == "string" and string.lower(layerName):find("delusion", 1, true) then
					args[2 + off] = 0
					return FovCtrlOrig.setLayer(table.unpack(args))
				end
				if Config.noKillerZoom and Config.noZoomLockFov and not isPlayerInFinisher() then
					local ln = type(layerName) == "string" and string.lower(layerName) or ""
					local isNegZoom = (type(layerVal) == "number" and layerVal < -2)
					local isScareLayer = ln:find("seen", 1, true) or ln:find("chase", 1, true)
						or ln:find("monster", 1, true) or ln:find("spot", 1, true)
						or ln:find("scream", 1, true) or ln:find("zoom", 1, true) or ln:find("cutscene", 1, true)
					if isNegZoom or isScareLayer then
						zoomSuppressUntil = math.max(zoomSuppressUntil, os.clock() + 3.0)
						task.defer(stopActiveSpotSoundsBurst)
						args[2 + off] = 0
						return FovCtrlOrig.setLayer(table.unpack(args))
					end
				end
				return FovCtrlOrig.setLayer(...)
			end
		end

		if type(fc.acquire) == "function" then
			FovCtrlOrig.acquire = fc.acquire
			fc.acquire = function(...)
				local args = { ... }
				local off = (args[1] == fc) and 1 or 0
				if LiveFovLogFn then
					local argStrs = {}
					for idx = 1 + off, #args do table.insert(argStrs, tostring(args[idx])) end
					pcall(LiveFovLogFn, "acquire(" .. table.concat(argStrs, ",") .. ")", "from=" .. getCallerSummary())
				end
				if Config.noKillerZoom and Config.noZoomLockFov and not isPlayerInFinisher() then
					local minFov = getDynamicBaseFov()
					for idx = 1 + off, #args do
						local v = args[idx]
						if type(v) == "number" and v < (minFov - 1) and v ~= 0 then
							zoomSuppressUntil = os.clock() + 3.8
							task.defer(stopActiveSpotSoundsBurst)
							return
						end
					end
				end
				return FovCtrlOrig.acquire(...)
			end
		end

		if type(fc.apply) == "function" then
			FovCtrlOrig.apply = fc.apply
			fc.apply = function(...)
				local res = FovCtrlOrig.apply(...)
				if Config.noKillerZoom and Config.noZoomLockFov and not isPlayerInFinisher() then
					local c = Workspace.CurrentCamera
					local minFov = getDynamicBaseFov()
					if c and c.FieldOfView < (minFov - 1) then
						c.FieldOfView = minFov
					end
				end
				return res
			end
		end
	end)
end

local function restoreFovController()
	if not FovCtrlMod then return end
	for k, fn in pairs(FovCtrlOrig) do
		pcall(function() FovCtrlMod[k] = fn end)
	end
	table.clear(FovCtrlOrig)
	FovCtrlMod = nil
end

local function setCameraAlignDisabled(disable)
	local char = localPlayer and localPlayer.Character
	local cm = char and char:FindFirstChild("CameraModule")
	local align = cm and cm:FindFirstChild("Align")
	if disable then
		if align and align:IsA("LocalScript") and not align.Disabled then
			pcall(function() align.Disabled = true end)
			disabledAlignScript = align
		end
	else
		if disabledAlignScript and disabledAlignScript.Parent then
			pcall(function() disabledAlignScript.Disabled = false end)
		elseif align and align:IsA("LocalScript") and align.Disabled then
			pcall(function() align.Disabled = false end)
		end
		disabledAlignScript = nil
	end
end

-- Трёхступенчатый Anti-Yank + Anti-Shake + FOV Guard (ловит и TweenService/Heartbeat, и RenderStepped с 1-го кадра!):
-- 1) 195 (Camera - 5): ДО PlayerModule — отменяет любой поворот камеры к монстру от TweenService/Heartbeat!
-- 2) 201 (Camera + 1): СРАЗУ ПОСЛЕ PlayerModule — фиксирует чистый угол взгляда игрока с учётом мышки/клавиатуры!
-- 3) 2050 (Last + 50): ПОСЛЕ всех RenderStepped-скриптов — убирает рывок к монстру, тряску (roll/jitter) и зум FOV!
local CAM_PRE_BIND = "CsNoZoomPreMouse"
local CAM_MID_BIND = "CsNoZoomPostMouse"
local FOV_BIND_NAME = "CsNoZoomPostGuard"
local camGuardsBound = false

local function updateFovLockLoop()
	local wantGuard = Config.noKillerZoom and (Config.noZoomLockFov or Config.noZoomAntiYank or Config.noZoomNoShake) and not State.unloaded
	if wantGuard then
		hookFovControllerOnce()
		if not camGuardsBound then
			camGuardsBound = true
			local endOfPrevLook = nil
			local endOfPrevPos = nil
			local afterMouseLook = nil
			local afterMousePos = nil
			local cachedMonsterPart = nil
			local lastMonRefresh = 0

			local function refreshMonsterPart(fromPos)
				local now = os.clock()
				if (now - lastMonRefresh) > 0.2 then
					lastMonRefresh = now
					local m = getNearestMonster(fromPos)
					cachedMonsterPart = m and getAnyPart(m) or nil
				end
				return (cachedMonsterPart and cachedMonsterPart.Parent) and cachedMonsterPart or nil
			end

			local function isPulledTowardMonster(oldLook, newLook, camPos)
				local mp = refreshMonsterPart(camPos)
				if not mp then return false, 0 end
				local toMon = mp.Position - camPos
				local dist = toMon.Magnitude
				if dist < 2 or dist > 320 then return false, 0 end
				local dir = toMon / dist
				local oldDot = oldLook:Dot(dir)
				local newDot = newLook:Dot(dir)
				return (newDot - oldDot) > 0.0008, newDot
			end

			-- Этап 1 (195): ДО PlayerModule (200) — блокируем любые TweenService / Heartbeat рывки камеры!
			pcall(function()
				RunService:BindToRenderStep(CAM_PRE_BIND, Enum.RenderPriority.Camera.Value - 5, function()
					if State.unloaded or not (Config.noKillerZoom and Config.noZoomAntiYank) then return end
					local c = Workspace.CurrentCamera
					if not c or isPlayerInFinisher() or isMapModeCamera(c) or State.farmAimActive then
						endOfPrevLook = nil
						endOfPrevPos = nil
						return
					end
					local char, _, hum = getPlayerRoot()
					if not hum or hum.Health <= 0 then
						endOfPrevLook = nil
						return
					end

					local inZoom = os.clock() < zoomSuppressUntil
					if inZoom then
						if c.CameraSubject ~= hum then c.CameraSubject = hum end
						if c.CameraType == Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Custom end
					end

					if endOfPrevLook then
						local curLook = c.CFrame.LookVector
						local curPos = c.CFrame.Position
						local dotPrev = math.clamp(endOfPrevLook:Dot(curLook), -1, 1)
						local ang = math.deg(math.acos(dotPrev))
						if ang > 0.08 then
							local pulled, newDot = isPulledTowardMonster(endOfPrevLook, curLook, curPos)
							if pulled or inZoom or (c.CameraType == Enum.CameraType.Scriptable and newDot > 0.88) then
								if c.CameraType == Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Custom end
								local rPos = curPos
								local head = char and char:FindFirstChild("Head")
								if head and endOfPrevPos and (curPos - head.Position).Magnitude > 22 and (endOfPrevPos - head.Position).Magnitude < 18 then
									rPos = head.Position
								end
								c.CFrame = CFrame.lookAt(rPos, rPos + endOfPrevLook)
							end
						end
					end
				end)
			end)

			-- Этап 2 (201): СРАЗУ ПОСЛЕ PlayerModule (200) — запоминаем чистый угол игрока (с его мышкой)
			pcall(function()
				RunService:BindToRenderStep(CAM_MID_BIND, Enum.RenderPriority.Camera.Value + 1, function()
					local c = Workspace.CurrentCamera
					if not c or isPlayerInFinisher() or isMapModeCamera(c) or State.farmAimActive then
						afterMouseLook = nil
						afterMousePos = nil
						return
					end
					-- Если игра втиснулась на приоритете 200 (вместе с PlayerModule) без движения мышки
					if Config.noKillerZoom and Config.noZoomAntiYank and endOfPrevLook then
						local delta = UIS:GetMouseDelta()
						local curLook = c.CFrame.LookVector
						local ang = math.deg(math.acos(math.clamp(endOfPrevLook:Dot(curLook), -1, 1)))
						if delta.Magnitude < 0.35 and ang > 0.45 then
							local pulled = isPulledTowardMonster(endOfPrevLook, curLook, c.CFrame.Position)
							if pulled then
								c.CFrame = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + endOfPrevLook)
							end
						end
					end
					afterMouseLook = c.CFrame.LookVector
					afterMousePos = c.CFrame.Position
				end)
			end)

			-- Этап 3 (2050): ПОСЛЕ всех RenderStepped-скриптов — режем FOV, тряску (CameraShaker) и RenderStepped-наводку на киллера!
			pcall(function()
				RunService:BindToRenderStep(FOV_BIND_NAME, Enum.RenderPriority.Last.Value + 50, function()
					if State.unloaded or not Config.noKillerZoom then return end
					local c = Workspace.CurrentCamera
					if not c or isPlayerInFinisher() or isMapModeCamera(c) or State.farmAimActive then
						endOfPrevLook = c and c.CFrame.LookVector or nil
						endOfPrevPos = c and c.CFrame.Position or nil
						return
					end

					if Config.noZoomLockFov then
						local minFov = getDynamicBaseFov()
						if c.FieldOfView < (minFov - 1) then
							c.FieldOfView = minFov
						end
					end

					local char, _, hum = getPlayerRoot()
					local inZoom = os.clock() < zoomSuppressUntil
					if Config.noZoomAntiYank and inZoom and hum then
						if c.CameraSubject ~= hum then c.CameraSubject = hum end
						if c.CameraType == Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Custom end
					end

					if afterMouseLook then
						local curPos = c.CFrame.Position
						local curLook = c.CFrame.LookVector
						local dotMid = math.clamp(afterMouseLook:Dot(curLook), -1, 1)
						local angMid = math.deg(math.acos(dotMid))
						local _, _, rz = c.CFrame:ToOrientation()

						local needReset = false
						local rPos = curPos

						if Config.noZoomAntiYank then
							local head = char and char:FindFirstChild("Head")
							if inZoom and head and afterMousePos and (curPos - head.Position).Magnitude > 22 and (afterMousePos - head.Position).Magnitude < 18 then
								rPos = head.Position
								needReset = true
							end
							if angMid > 0.08 then
								local pulled, newDot = isPulledTowardMonster(afterMouseLook, curLook, curPos)
								if pulled or inZoom or (c.CameraType == Enum.CameraType.Scriptable and newDot > 0.88) then
									if c.CameraType == Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Custom end
									needReset = true
								end
							end
						end

						-- Аккуратно выравниваем только заметный крен камеры (roll), НЕ откатывая позицию головы при беге в 1-м лице!
						if Config.noZoomNoShake and math.abs(rz) > 0.025 then
							needReset = true
						end

						if needReset then
							c.CFrame = CFrame.lookAt(rPos, rPos + afterMouseLook)
						end
					end

					endOfPrevLook = c.CFrame.LookVector
					endOfPrevPos = c.CFrame.Position
				end)
			end)
		end
	else
		if camGuardsBound then
			camGuardsBound = false
			pcall(function() RunService:UnbindFromRenderStep(CAM_PRE_BIND) end)
			pcall(function() RunService:UnbindFromRenderStep(CAM_MID_BIND) end)
			pcall(function() RunService:UnbindFromRenderStep(FOV_BIND_NAME) end)
		end
	end
end

local function applyFearlessState(enabled)
	if fearlessConn then pcall(function() fearlessConn:Disconnect() end) fearlessConn = nil end
	local st = getPlayerStatsFolder()
	local fl = st and st:FindFirstChild("Fearless")
	if not (fl and fl:IsA("BoolValue")) then return end
	if enabled then
		if origFearless == nil then origFearless = fl.Value end
		if fl.Value ~= true then pcall(function() fl.Value = true end) end
		fearlessConn = fl:GetPropertyChangedSignal("Value"):Connect(function()
			if Config.noKillerZoom and not State.unloaded and fl.Value ~= true then
				pcall(function() fl.Value = true end)
			end
		end)
		addConn(fearlessConn)
	else
		if origFearless ~= nil then
			pcall(function() fl.Value = origFearless end)
			origFearless = nil
		end
	end
end

local function scanCameraDebTablesOnce()
	if cameraTablesScanned then return end
	cameraTablesScanned = true
	table.clear(cameraConfigTables)
	if not getgc then return end
	pcall(function()
		for _, v in ipairs(getgc(true)) do
			if type(v) == "table" and rawget(v, "CameraDeb") ~= nil and rawget(v, "RunSpeed") ~= nil then
				table.insert(cameraConfigTables, v)
			end
		end
	end)
end

local function toggleSeenRemoteConns(disable)
	if not getconnections then return end
	if disable then
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then return end
		-- НЕ глушим UnSeen (чтобы погоня/музыка корректно заканчивались) и Cutscene (чтобы не ломать супер-удар и Glory Kill!)
		local list = { "Seen", "PreChase", "Peak" }
		if Config.noZoomMuteEffects then
			table.insert(list, "Scream")
		end
		for _, rName in ipairs(list) do
			local rem = remotes:FindFirstChild(rName)
			if rem and rem:IsA("RemoteEvent") then
				pcall(function()
					for _, conn in ipairs(getconnections(rem.OnClientEvent)) do
						if conn and conn.Enabled and conn.Disable then
							-- Глушим Scream и в Effects, и в Character.Client (именно Client крутит скример/крик киллера!), Cutscene и UnSeen не трогаем
							pcall(function() conn:Disable() end)
							table.insert(disabledZoomConns, conn)
						end
					end
				end)
			end
		end
	else
		for _, conn in ipairs(disabledZoomConns) do
			pcall(function()
				if conn and conn.Enable then conn:Enable() end
			end)
		end
		table.clear(disabledZoomConns)
	end
end

local function applyNoShakeState()
	local active = Config.noKillerZoom and Config.noZoomNoShake and not State.unloaded
	if active then
		hookShakerModulesOnce()
		setCameraShakingScriptDisabled(true)
		toggleCameraShakerConns(true)
	else
		setCameraShakingScriptDisabled(false)
		toggleCameraShakerConns(false)
	end
end

refreshRemotesFn = function()
	if not (Config.noKillerZoom and not State.unloaded) then return end
	toggleSeenRemoteConns(false)
	toggleSeenRemoteConns(true)
	stopActiveSpotSoundsBurst()
end

local function applyMuteSoundState()
	local active = Config.noKillerZoom and Config.noZoomMuteSound and not State.unloaded
	if active then
		ensureSoundHooksInstalled()
		stopActiveSpotSoundsBurst()
	else
		restoreMutedSounds()
	end
end

local function setNoKillerZoom(enabled)
	Config.noKillerZoom = enabled == true
	toggleSeenRemoteConns(false)
	if Config.noKillerZoom then
		toggleSeenRemoteConns(true)
	end
	applyFearlessState(Config.noKillerZoom)
	setCameraAlignDisabled(Config.noKillerZoom and Config.noZoomDisableAlign)
	applyNoShakeState()
	applyMuteSoundState()
	updateFovLockLoop()

	if Config.noKillerZoom then
		task.spawn(function()
			scanCameraDebTablesOnce()
			for _, t in ipairs(cameraConfigTables) do
				pcall(function() t.CameraDeb = true end)
			end
		end)
	else
		for _, t in ipairs(cameraConfigTables) do
			pcall(function() t.CameraDeb = false end)
		end
	end
end

	-- Сторож респавна (1 раз в 1.5 сек, 0% нагрузки на FPS): глушит заново созданные подписки Effects после смерти
	task.spawn(function()
		while not State.unloaded do
			task.wait(2.0)
			if Config.noKillerZoom and not State.unloaded then
				toggleSeenRemoteConns(true)
				if Config.noZoomMuteSound then
					ensureSoundHooksInstalled()
					stopActiveSpotSoundsBurst()
				end
			end
		end
	end)

	return {
		set = setNoKillerZoom,
		setAlign = setCameraAlignDisabled,
		updateLoop = updateFovLockLoop,
		toggleRemotes = toggleSeenRemoteConns,
		applyNoShake = applyNoShakeState,
		applyMuteSound = applyMuteSoundState,
		hookFov = hookFovControllerOnce,
		ensureSoundHooks = ensureSoundHooksInstalled,
		setLiveLog = function(fn) LiveFovLogFn = fn end,
		onRespawn = function()
			if not Config.noKillerZoom then return end
			cameraTablesScanned = false
			applyFearlessState(true)
			setCameraAlignDisabled(Config.noZoomDisableAlign)
			applyNoShakeState()
			applyMuteSoundState()
			toggleSeenRemoteConns(false)
			toggleSeenRemoteConns(true)
			task.delay(1.5, function()
				if Config.noKillerZoom and not State.unloaded then
					ensureSoundHooksInstalled()
					stopActiveSpotSoundsBurst()
					toggleSeenRemoteConns(false)
					toggleSeenRemoteConns(true)
				end
			end)
			scanCameraDebTablesOnce()
			for _, t in ipairs(cameraConfigTables) do
				pcall(function() t.CameraDeb = true end)
			end
		end,
		cleanup = function()
			LiveFovLogFn = nil
			setNoKillerZoom(false)
			restoreFovController()
			restoreShakerModules()
			restoreSoundHooks()
		end,
	}
end)()
local Extras = (function()
	-- === 1) ANTI-DELUSION (25% RED DEMON PROTECTION) ===
	local disabledDelusionScript = nil
	local disabledDelusionConns = {}
	local delusionWatchConns = {}

	local function isOurScriptFn(fn)
		if type(fn) ~= "function" then return false end
		local okE, env = pcall(_getfenv, fn)
		local scr = okE and type(env) == "table" and rawget(env, "script") or nil
		-- Игровые скрипты всегда имеют Instance в env.script (DelusionClient и т.д.); наш скрипт — нет
		return scr == nil
	end

	local function purgeDelusionVisuals()
		if not Config.antiDelusion then return end
		State.delusionUntil = 0
		local curCam = Workspace.CurrentCamera
		for _, pool in ipairs(curCam and { Workspace, curCam } or { Workspace }) do
			for _, ch in ipairs(pool:GetChildren()) do
				if ch:IsA("Model") and not isRealPlayerCharacter(ch) then
					local low = string.lower(ch.Name)
					if low:find("delusion", 1, true) then
						pcall(function() ch:Destroy() end)
					end
				end
			end
		end
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, ch in ipairs(pg:GetChildren()) do
				if string.lower(ch.Name):find("delusion", 1, true) then
					if ch:IsA("ScreenGui") then pcall(function() ch.Enabled = false end) end
				end
			end
		end
	end

	local function toggleDelusionRemoteConns(disable)
		if not getconnections then return end
		if disable then
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local delRem = remotes and remotes:FindFirstChild("DelusionEncounter")
			if delRem and delRem:IsA("RemoteEvent") then
				pcall(function()
					for _, conn in ipairs(getconnections(delRem.OnClientEvent)) do
						if conn and conn.Enabled and conn.Disable and not isOurScriptFn(conn.Function) then
							pcall(function() conn:Disable() end)
							table.insert(disabledDelusionConns, conn)
						end
					end
				end)
			end
		else
			for _, conn in ipairs(disabledDelusionConns) do
				pcall(function() if conn and conn.Enable then conn:Enable() end end)
			end
			table.clear(disabledDelusionConns)
		end
	end

	local function setAntiDelusion(enabled)
		Config.antiDelusion = enabled == true
		toggleDelusionRemoteConns(false)
		for _, c in ipairs(delusionWatchConns) do pcall(function() c:Disconnect() end) end
		table.clear(delusionWatchConns)

		local ps = localPlayer and localPlayer:FindFirstChild("PlayerScripts")
		local dc = ps and ps:FindFirstChild("DelusionClient")

		if Config.antiDelusion then
			Zoom.hookFov()
			if dc and dc:IsA("LocalScript") and not dc.Disabled then
				pcall(function() dc.Disabled = true end)
				disabledDelusionScript = dc
			end
			toggleDelusionRemoteConns(true)
			purgeDelusionVisuals()

			if ps then
				table.insert(delusionWatchConns, ps.ChildAdded:Connect(function(ch)
					if Config.antiDelusion and ch.Name == "DelusionClient" and ch:IsA("LocalScript") then
						pcall(function() ch.Disabled = true end)
						disabledDelusionScript = ch
						task.delay(0.2, function() toggleDelusionRemoteConns(true) end)
					end
				end))
			end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if pg then
				table.insert(delusionWatchConns, pg.ChildAdded:Connect(function(ch)
					if Config.antiDelusion and string.lower(ch.Name):find("delusion", 1, true) then
						if ch:IsA("ScreenGui") then pcall(function() ch.Enabled = false end) end
					end
				end))
			end
			table.insert(delusionWatchConns, Workspace.ChildAdded:Connect(function(ch)
				if Config.antiDelusion and ch:IsA("Model") and string.lower(ch.Name):find("delusion", 1, true) then
					task.defer(function() pcall(function() ch:Destroy() end) end)
				end
			end))
		else
			if disabledDelusionScript and disabledDelusionScript.Parent then
				pcall(function() disabledDelusionScript.Disabled = false end)
			elseif dc and dc:IsA("LocalScript") and dc.Disabled then
				pcall(function() dc.Disabled = false end)
			end
			disabledDelusionScript = nil
		end
	end

	-- === 2) FASTER BANDAGE (+30% — УСКОРЕНИЕ АНИМАЦИИ ПЕРЕВЯЗКИ: VIEWMODEL + CHARACTER + ToolAnimationCompletion) ===
	local tacModOrig = {}
	local tacHooked = false
	local bandageToolConns = setmetatable({}, { __mode = "k" })
	local bandageAnimatorHooked = setmetatable({}, { __mode = "k" })
	local bandageUsingConn = nil
	local bandageLastFire = 0

	local function isBandageTool(t)
		return t and t:IsA("Tool") and string.lower(t.Name):find("bandage", 1, true) ~= nil
	end

	local function isHoldingBandage()
		local char = localPlayer and localPlayer.Character
		local eq = char and char:FindFirstChildOfClass("Tool")
		return isBandageTool(eq), eq
	end

	local function isLocomotionAnim(tr)
		local nm = string.lower((tr.Name or "") .. " " .. (tr.Animation and tr.Animation.Name or ""))
		return nm:find("idle", 1, true) ~= nil or nm:find("walk", 1, true) ~= nil
			or nm:find("run", 1, true) ~= nil or nm:find("jump", 1, true) ~= nil
			or nm:find("fall", 1, true) ~= nil or nm:find("climb", 1, true) ~= nil
			or nm:find("sit", 1, true) ~= nil
	end

	local function speedUpTrackIfBandage(tr)
		if not Config.instantBandage then return end
		if not tr or tr.Looped or isLocomotionAnim(tr) then return end
		if not isHoldingBandage() then return end
		pcall(function()
			tr:AdjustSpeed(25)
		end)
	end

	local function hookAnyAnimatorForBandage(anim)
		if not anim or bandageAnimatorHooked[anim] then return end
		if not (anim:IsA("Animator") or anim:IsA("AnimationController")) then return end
		bandageAnimatorHooked[anim] = true
		if anim:IsA("Animator") then
			addConn(anim.AnimationPlayed:Connect(function(tr)
				if State.unloaded then return end
				speedUpTrackIfBandage(tr)
			end))
		end
	end

	local function speedUpAllBandageAnims()
		if not Config.instantBandage then return end
		local pools = {}
		local char = localPlayer and localPlayer.Character
		if char then table.insert(pools, char) end
		local curCam = Workspace.CurrentCamera
		if curCam then table.insert(pools, curCam) end

		for _, root in ipairs(pools) do
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("Animator") then
					hookAnyAnimatorForBandage(d)
					local okT, tracks = pcall(function() return d:GetPlayingAnimationTracks() end)
					if okT and tracks then
						for _, tr in ipairs(tracks) do
							speedUpTrackIfBandage(tr)
						end
					end
				end
			end
		end
	end

	local function fireBandageBoost()
		if State.unloaded or not Config.instantBandage then return end
		local now = os.clock()
		if (now - bandageLastFire) < 0.3 then return end
		bandageLastFire = now

		speedUpAllBandageAnims()
		task.spawn(function()
			local t0 = os.clock()
			while Config.instantBandage and not State.unloaded and (os.clock() - t0) < 1.2 do
				speedUpAllBandageAnims()
				RunService.Heartbeat:Wait()
			end
		end)
	end

	local function hookToolAnimCompletionOnce()
		if tacHooked then return end
		tacHooked = true
		pcall(function()
			local mods = ReplicatedStorage:FindFirstChild("Modules")
			local ms = mods and mods:FindFirstChild("ToolAnimationCompletion")
			if not (ms and ms:IsA("ModuleScript")) then return end
			local okR, tbl = pcall(require, ms)
			if not (okR and type(tbl) == "table") then return end
			tacModOrig[tbl] = {}
			for k, fn in pairs(tbl) do
				if type(fn) == "function" then
					tacModOrig[tbl][k] = fn
					tbl[k] = function(...)
						local args = { ... }
						if Config.instantBandage and isHoldingBandage() then
							for _, a in ipairs(args) do
								if typeof(a) == "Instance" and a:IsA("AnimationTrack") then
									pcall(function() a:AdjustSpeed(25) end)
								elseif type(a) == "function" then
									task.defer(a)
								end
							end
							return true
						end
						return fn(...)
					end
				end
			end
		end)
	end

	local function restoreToolAnimCompletion()
		for tbl, origs in pairs(tacModOrig) do
			for k, fn in pairs(origs) do
				pcall(function() tbl[k] = fn end)
			end
		end
		table.clear(tacModOrig)
		tacHooked = false
	end

	local function boostBandageTool(tool)
		if not isBandageTool(tool) then return end
		local ht = tool:FindFirstChild("HoldTime", true)
		if ht and ht:IsA("NumberValue") and Config.instantBandage and ht.Value > 0 then
			pcall(function() ht.Value = 0 end)
		end
		if bandageToolConns[tool] then return end
		bandageToolConns[tool] = true
		addConn(tool.Activated:Connect(function()
			fireBandageBoost()
		end))
	end

	local function bindBandageUsingSignal()
		if bandageUsingConn then pcall(function() bandageUsingConn:Disconnect() end) bandageUsingConn = nil end
		local st = getPlayerStatsFolder()
		local usingVal = st and st:FindFirstChild("Using")
		if usingVal and usingVal:IsA("BoolValue") then
			bandageUsingConn = usingVal:GetPropertyChangedSignal("Value"):Connect(function()
				if usingVal.Value == true and Config.instantBandage and not State.unloaded then
					if isHoldingBandage() then
						fireBandageBoost()
					end
				end
			end)
			addConn(bandageUsingConn)
		end
	end

	local function hookCharacterBandageSpeed(char)
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
		local anim = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 4))
		if anim then hookAnyAnimatorForBandage(anim) end

		local curCam = Workspace.CurrentCamera
		if curCam then
			for _, d in ipairs(curCam:GetDescendants()) do
				if d:IsA("Animator") then hookAnyAnimatorForBandage(d) end
			end
		end

		for _, ch in ipairs(char:GetChildren()) do
			if isBandageTool(ch) then boostBandageTool(ch) end
		end
		addConn(char.ChildAdded:Connect(function(ch)
			if isBandageTool(ch) then boostBandageTool(ch) end
		end))
		local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
		if bp then
			for _, ch in ipairs(bp:GetChildren()) do
				if isBandageTool(ch) then boostBandageTool(ch) end
			end
		end
		bindBandageUsingSignal()
	end

	local function setInstantBandage(enabled)
		Config.instantBandage = enabled == true
		if Config.instantBandage then
			hookToolAnimCompletionOnce()
			bindBandageUsingSignal()
			if localPlayer and localPlayer.Character then
				hookCharacterBandageSpeed(localPlayer.Character)
			end
		end
	end

	if Workspace.CurrentCamera then
		addConn(Workspace.CurrentCamera.DescendantAdded:Connect(function(d)
			if d:IsA("Animator") then hookAnyAnimatorForBandage(d) end
		end))
	end

	addConn(UIS.InputBegan:Connect(function(input, gp)
		if gp or State.unloaded or not Config.instantBandage then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if isHoldingBandage() then
				fireBandageBoost()
			end
		end
	end))

	if localPlayer then
		local bp = localPlayer:FindFirstChildOfClass("Backpack")
		if bp then
			addConn(bp.ChildAdded:Connect(function(ch)
				if isBandageTool(ch) then boostBandageTool(ch) end
			end))
		end
		if localPlayer.Character then
			task.spawn(hookCharacterBandageSpeed, localPlayer.Character)
		end
	end

	-- === 3) ALLOW ITEM DUPLICATES (СНИМАЕТ КЛИЕНТСКИЙ ЗАПРЕТ НА ОДИНАКОВЫЕ ПРЕДМЕТЫ В РАМКАХ ТВОИХ СЛОТОВ) ===
	local invModOrig = {}
	local invHooked = false
	local disabledInvFullConns = {}

	local function boostCapTable(res)
		if type(res) == "number" then return 99 end
		if type(res) ~= "table" then return res end
		local copy = {}
		for k, v in pairs(res) do
			local lk = string.lower(tostring(k))
			if type(v) == "number" and (lk:find("max", 1, true) or lk:find("cap", 1, true) or lk:find("slot", 1, true) or lk:find("limit", 1, true) or lk:find("total", 1, true)) then
				copy[k] = 99
			elseif type(v) == "boolean" and (lk:find("full", 1, true) or lk:find("lock", 1, true) or lk:find("dup", 1, true)) then
				copy[k] = false
			else
				copy[k] = v
			end
		end
		return copy
	end

	local function hookInventoryModulesOnce()
		if invHooked then return end
		invHooked = true
		pcall(function()
			local mods = ReplicatedStorage:FindFirstChild("Modules")
			if not mods then return end

			local capMs = mods:FindFirstChild("InventoryCapacity")
			if capMs and capMs:IsA("ModuleScript") then
				local okR, tbl = pcall(require, capMs)
				if okR and type(tbl) == "table" then
					invModOrig[tbl] = {}
					for k, v in pairs(tbl) do
						if type(v) == "function" then
							invModOrig[tbl][k] = v
							tbl[k] = function(...)
								if Config.infInventory and not State.unloaded then
									local okC, r1, r2, r3 = pcall(v, ...)
									if okC then
										return boostCapTable(r1), r2, r3
									end
									return 99
								end
								return v(...)
							end
						end
					end
				end
			end

			local notMs = mods:FindFirstChild("InventoryNotice")
			if notMs and notMs:IsA("ModuleScript") then
				local okR, tbl = pcall(require, notMs)
				if okR and type(tbl) == "table" then
					invModOrig[tbl] = {}
					for k, fn in pairs(tbl) do
						if type(fn) == "function" then
							invModOrig[tbl][k] = fn
							tbl[k] = function(...)
								if Config.infInventory and not State.unloaded then return end
								return fn(...)
							end
						end
					end
				end
			end
		end)
	end

	local function restoreInventoryModules()
		for tbl, origs in pairs(invModOrig) do
			for k, origV in pairs(origs) do
				pcall(function() tbl[k] = origV end)
			end
		end
		table.clear(invModOrig)
		invHooked = false
	end

	local function toggleInvFullRemotes(disable)
		if not getconnections then return end
		if disable then
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local rem = remotes and remotes:FindFirstChild("InventoryFull")
			if rem and rem:IsA("RemoteEvent") then
				pcall(function()
					for _, conn in ipairs(getconnections(rem.OnClientEvent)) do
						if conn and conn.Enabled and conn.Disable then
							pcall(function() conn:Disable() end)
							table.insert(disabledInvFullConns, conn)
						end
					end
				end)
			end
		else
			for _, conn in ipairs(disabledInvFullConns) do
				pcall(function() if conn and conn.Enable then conn:Enable() end end)
			end
			table.clear(disabledInvFullConns)
		end
	end

	local function tryForcePickupNearestLockedPrompt()
		local pPos = getPlayerPos()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local ap = pg and pg:FindFirstChild("ActivePrompts")
		if not (pPos and ap) then return end

		local bestRem, bestDist = nil, 10
		for _, bb in ipairs(ap:GetChildren()) do
			if bb:IsA("BillboardGui") and bb.Adornee and bb.Adornee.Parent then
				local ad = bb.Adornee
				local part = ad:IsA("BasePart") and ad or getAnyPart(ad)
				if part then
					local d = (part.Position - pPos).Magnitude
					if d < bestDist then
						local rem = ad:FindFirstChild("PromptEvent")
							or (ad.Parent and ad.Parent:FindFirstChild("PromptEvent", true))
						if rem and rem:IsA("RemoteEvent") then
							local lockedUI = bb:FindFirstChild("Locked", true)
							if lockedUI and lockedUI:IsA("GuiObject") and lockedUI.Visible then
								bestDist = d
								bestRem = rem
							end
						end
					end
				end
			end
		end
		if not bestRem then
			local map = Workspace:FindFirstChild("Map")
			local inter = map and map:FindFirstChild("Interactable")
			for _, folder in ipairs({ map and map:FindFirstChild("Drops"), inter and inter:FindFirstChild("Spawners") }) do
				if folder then
					for _, ch in ipairs(folder:GetChildren()) do
						local part = getAnyPart(ch)
						if part then
							local d = (part.Position - pPos).Magnitude
							if d < bestDist then
								local rem = ch:FindFirstChild("PromptEvent", true)
								if rem and rem:IsA("RemoteEvent") then
									bestDist = d
									bestRem = rem
								end
							end
						end
					end
				end
			end
		end
		if bestRem then
			pcall(function() bestRem:FireServer() end)
		end
	end

	addConn(UIS.InputBegan:Connect(function(input, gp)
		if gp or State.unloaded or not Config.infInventory then return end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.E then
			tryForcePickupNearestLockedPrompt()
		end
	end))

	local function setInfInventory(enabled)
		Config.infInventory = enabled == true
		toggleInvFullRemotes(false)
		if Config.infInventory then
			hookInventoryModulesOnce()
			toggleInvFullRemotes(true)
		end
	end

	-- Снимаем визуальный замок .Locked с промптов дубликатов, пока включён обход
	task.spawn(function()
		while not State.unloaded do
			task.wait(0.35)
			if Config.infInventory then
				local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
				local ap = pg and pg:FindFirstChild("ActivePrompts")
				if ap then
					for _, bb in ipairs(ap:GetChildren()) do
						if bb:IsA("BillboardGui") then
							local lk = bb:FindFirstChild("Locked", true)
							if lk and lk:IsA("GuiObject") and lk.Visible then
								lk.Visible = false
							end
						end
					end
				end
			end
		end
	end)

	-- === 4) SMART CHASE MUSIC (RS.Modules.Music UPVALUES + REALTIME VOLUME LOCK + ГЛУШЕНИЕ НОЧНОЙ/ПОГОННОЙ МУЗЫКИ ВДАЛИ) ===
	local chaseOrigVol = setmetatable({}, { __mode = "k" })
	local chaseMutedNow = setmetatable({}, { __mode = "k" })
	local chaseWatched = setmetatable({}, { __mode = "k" })
	local chaseConns = {}
	local musicOwnedSounds = setmetatable({}, { __mode = "k" })
	local musicMod = nil
	local musicModOrig = {}
	local musicHooked = false
	local lastFightState = nil

	local CHASE_MUSIC_IDS = {
		["107583993647065"] = true, -- Effects.Music
	}

	local function isPlayerFightingKiller()
		if not Config.chaseMusicKeepInFight then return false end
		if isPlayerInFinisher() then return true end
		local pPos = getPlayerPos()
		local _, mDist = getNearestMonster(pPos)
		if mDist and mDist <= (Config.chaseMusicFightDist or 45) then
			return true
		end
		return false
	end

	local function collectSoundsFromValue(val, depth, visited)
		if depth > 3 or val == nil then return end
		if typeof(val) == "Instance" then
			if val:IsA("Sound") then
				musicOwnedSounds[val] = true
			elseif val:IsA("Folder") or val:IsA("SoundGroup") or val:IsA("Model") then
				for _, d in ipairs(val:GetDescendants()) do
					if d:IsA("Sound") then musicOwnedSounds[d] = true end
				end
			end
		elseif type(val) == "table" and not visited[val] then
			visited[val] = true
			for k, v in pairs(val) do
				collectSoundsFromValue(k, depth + 1, visited)
				collectSoundsFromValue(v, depth + 1, visited)
			end
		end
	end

	local function scanMusicUpvalues()
		if not (musicMod and _getupvalues) then return end
		local visited = {}
		for _, fn in pairs(musicModOrig) do
			if type(fn) == "function" then
				local okU, ups = pcall(_getupvalues, fn)
				if okU and type(ups) == "table" then
					collectSoundsFromValue(ups, 0, visited)
				end
			end
		end
	end

	local function isNightOrHuntNow()
		local cfg = ReplicatedStorage:FindFirstChild("Configuration")
		local cyc = cfg and cfg:FindFirstChild("Cycle")
		if cyc and cyc:IsA("BoolValue") and cyc.Value == false then return true end
		return #getCharacterTargets("Monster") > 0
	end

	local function isChaseMusicSound(snd)
		if not (snd and snd:IsA("Sound")) then return false end
		local low = string.lower(snd.Name)
		if low:find("rain", 1, true) or low:find("wind", 1, true) or low:find("fire", 1, true)
			or low:find("step", 1, true) or low:find("hit", 1, true) or low:find("parry", 1, true)
			or low:find("swing", 1, true) or low:find("click", 1, true) or low == "ui"
			or low == "deathsound" or low == "cut" then
			return false
		end

		local num = (type(snd.SoundId) == "string") and (snd.SoundId:match("(%d+)") or "") or ""
		if num ~= "" and CHASE_MUSIC_IDS[num] then return true end

		-- 1. Любой Sound, которым управляет сам модуль RS.Modules.Music во время ночи/охоты
		if musicOwnedSounds[snd] and isNightOrHuntNow() then return true end

		-- 2. Любой Sound в BackgroundMusic во время ночи/охоты (имена там часто просто "1", "2", "4"!)
		local bg = Workspace:FindFirstChild("BackgroundMusic")
		if bg and snd:IsDescendantOf(bg) then
			if isNightOrHuntNow() or low:find("chase", 1, true) or low:find("terror", 1, true)
				or low:find("hunt", 1, true) or low:find("monster", 1, true) or low:find("rage", 1, true) then
				return true
			end
		end

		-- 3. PlayerGui.Effects.Music
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local eff = pg and pg:FindFirstChild("Effects")
		if eff and snd:IsDescendantOf(eff) and (low:find("music", 1, true) or low:find("chase", 1, true) or low:find("theme", 1, true)) then
			return true
		end

		-- 4. В SoundService / CurrentCamera: любой зацикленный или длинный трек (>= 4с) во время ночи/охоты!
		if snd:IsDescendantOf(SoundService) or (Workspace.CurrentCamera and snd:IsDescendantOf(Workspace.CurrentCamera)) then
			if isNightOrHuntNow() and (snd.Looped or snd.TimeLength >= 4) then
				return true
			end
			if low:find("chase", 1, true) or low:find("terror", 1, true) or low:find("monster", 1, true)
				or low:find("rage", 1, true) or low:find("music", 1, true) or low:find("theme", 1, true) then
				return true
			end
		end
		return false
	end

	local function enforceChaseSound(snd, fighting)
		if not (snd and snd.Parent and snd:IsA("Sound")) then return end
		if not isChaseMusicSound(snd) then return end
		if fighting then
			if chaseMutedNow[snd] and chaseOrigVol[snd] ~= nil then
				pcall(function() snd.Volume = chaseOrigVol[snd] end)
				chaseMutedNow[snd] = nil
			end
		else
			if snd.Volume > 0.001 then
				if not chaseMutedNow[snd] or chaseOrigVol[snd] == nil then
					chaseOrigVol[snd] = snd.Volume
				end
				pcall(function() snd.Volume = 0 end)
				chaseMutedNow[snd] = true
			end
		end
	end

	local function watchChaseSound(snd)
		if not (snd and snd:IsA("Sound")) or chaseWatched[snd] then return end
		chaseWatched[snd] = true
		-- Мгновенно перехватываем даже TweenService, пытающийся вернуть громкость музыки погони!
		table.insert(chaseConns, snd:GetPropertyChangedSignal("Volume"):Connect(function()
			if Config.muteChaseMusic and not State.unloaded and snd.Volume > 0.001 and not isPlayerFightingKiller() then
				enforceChaseSound(snd, false)
			end
		end))
		table.insert(chaseConns, snd.Played:Connect(function()
			if Config.muteChaseMusic and not State.unloaded and not isPlayerFightingKiller() then
				enforceChaseSound(snd, false)
			end
		end))
	end

	local function hookMusicModuleOnce()
		if musicHooked then return end
		musicHooked = true
		pcall(function()
			local mods = ReplicatedStorage:FindFirstChild("Modules")
			local ms = mods and mods:FindFirstChild("Music")
			if not (ms and ms:IsA("ModuleScript")) then return end
			local okR, tbl = pcall(require, ms)
			if not (okR and type(tbl) == "table") then return end
			musicMod = tbl

			for k, fn in pairs(tbl) do
				if type(fn) == "function" then musicModOrig[k] = fn end
			end
			scanMusicUpvalues()

			if type(musicModOrig.Chase) == "function" then
				tbl.Chase = function(...)
					if Config.muteChaseMusic and not State.unloaded and not isPlayerFightingKiller() then
						if type(musicModOrig.Stop) == "function" then pcall(musicModOrig.Stop) end
						return
					end
					return musicModOrig.Chase(...)
				end
			end

			if type(musicModOrig.Start) == "function" then
				tbl.Start = function(...)
					if Config.muteChaseMusic and not State.unloaded and not isPlayerFightingKiller() and isNightOrHuntNow() then
						return
					end
					return musicModOrig.Start(...)
				end
			end
		end)
	end

	local function restoreMusicModule()
		for _, c in ipairs(chaseConns) do pcall(function() c:Disconnect() end) end
		table.clear(chaseConns)
		if not musicMod then return end
		for k, fn in pairs(musicModOrig) do
			pcall(function() musicMod[k] = fn end)
		end
		table.clear(musicModOrig)
		musicMod = nil
		musicHooked = false
	end

	local function restoreAllChaseMusic()
		for snd, vol in pairs(chaseOrigVol) do
			if snd and snd.Parent and chaseMutedNow[snd] then
				pcall(function() snd.Volume = vol end)
				chaseMutedNow[snd] = nil
			end
		end
	end

	local chasePoolsWatched = setmetatable({}, { __mode = "k" })
	local lastFullChaseScan = 0

	local function ensureChasePoolsWatched()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local pools = {
			Workspace:FindFirstChild("BackgroundMusic"),
			pg and pg:FindFirstChild("Effects") or nil,
			SoundService,
			Workspace.CurrentCamera,
		}
		for _, root in ipairs(pools) do
			if root and not chasePoolsWatched[root] then
				chasePoolsWatched[root] = true
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("Sound") and isChaseMusicSound(d) then
						watchChaseSound(d)
					end
				end
				table.insert(chaseConns, root.DescendantAdded:Connect(function(d)
					if Config.muteChaseMusic and not State.unloaded and d:IsA("Sound") and isChaseMusicSound(d) then
						watchChaseSound(d)
						enforceChaseSound(d, isPlayerFightingKiller())
					end
				end))
			end
		end
	end

	local function syncChaseMusicNow(forceRescan)
		if State.unloaded or not Config.muteChaseMusic then
			restoreAllChaseMusic()
			lastFightState = nil
			return
		end

		hookMusicModuleOnce()
		ensureChasePoolsWatched()
		local now = os.clock()
		if forceRescan or (now - lastFullChaseScan) > 3.0 then
			lastFullChaseScan = now
			scanMusicUpvalues()
		end
		local fighting = isPlayerFightingKiller()

		if not fighting and lastFightState ~= false then
			if musicModOrig.Stop then pcall(musicModOrig.Stop) end
		end
		lastFightState = fighting

		for snd in pairs(musicOwnedSounds) do
			if snd and snd.Parent then
				watchChaseSound(snd)
				enforceChaseSound(snd, fighting)
			end
		end
		for snd in pairs(chaseWatched) do
			if snd and snd.Parent then
				enforceChaseSound(snd, fighting)
			end
		end
	end

	local function setMuteChaseMusic(enabled)
		Config.muteChaseMusic = enabled == true
		if Config.muteChaseMusic then
			hookMusicModuleOnce()
			if not isPlayerFightingKiller() and musicModOrig.Stop then
				pcall(musicModOrig.Stop)
			end
		end
		syncChaseMusicNow(true)
	end

	task.spawn(function()
		while not State.unloaded do
			task.wait(0.4)
			if Config.muteChaseMusic then
				syncChaseMusicNow(false)
			end
		end
	end)

	return {
		setAntiDelusion = setAntiDelusion,
		setMuteChaseMusic = setMuteChaseMusic,
		syncChaseMusic = syncChaseMusicNow,
		setInstantBandage = setInstantBandage,
		setInfInventory = setInfInventory,
		onRespawn = function(char)
			if Config.instantBandage then
				hookCharacterBandageSpeed(char)
			end
			if Config.antiDelusion then
				toggleDelusionRemoteConns(false)
				toggleDelusionRemoteConns(true)
				purgeDelusionVisuals()
			end
			if Config.infInventory then
				setInfInventory(true)
			end
		end,
		cleanup = function()
			setAntiDelusion(false)
			setMuteChaseMusic(false)
			restoreMusicModule()
			setInstantBandage(false)
			restoreToolAnimCompletion()
			setInfInventory(false)
			restoreInventoryModules()
		end,
	}
end)()

local restoreHoldTime, stopAutoFarmFn = (function()
-- === GAMEPLAY: INSTANT PICKUP, AUTO COLLECT & AFK AUTO FARM ===
local CollectionHoldTime = nil
local origGetHoldTime = nil

pcall(function()
	local modules = ReplicatedStorage:FindFirstChild("Modules")
	local mod = modules and modules:FindFirstChild("CollectionHoldTime")
	if mod then
		CollectionHoldTime = require(mod)
		if CollectionHoldTime and type(CollectionHoldTime.GetHoldTime) == "function" then
			origGetHoldTime = CollectionHoldTime.GetHoldTime
			CollectionHoldTime.GetHoldTime = function(...)
				if Config.instantPickup or Config.autoCollectScrap or Config.autoFarmScrap then
					return 0
				end
				return origGetHoldTime(...)
			end
		end
	end
end)

local function zeroScrapHoldTime(scrap)
	if not scrap or not scrap.Parent then return end
	local mainPart = scrap:IsA("BasePart") and scrap or scrap:FindFirstChild("Main")
	local settings = mainPart and mainPart:FindFirstChild("Settings")
	local ht = settings and settings:FindFirstChild("HoldTime")
	if ht and ht:IsA("NumberValue") and ht.Value > 0 then
		pcall(function() ht.Value = 0 end)
	end
end

local function triggerScrapInteraction(scrap, customHoldSec)
	if not scrap or not scrap.Parent then return false end
	zeroScrapHoldTime(scrap)
	local fired = false
	for _, d in ipairs(scrap:GetDescendants()) do
		if d:IsA("ProximityPrompt") and fireproximityprompt then
			pcall(fireproximityprompt, d)
			fired = true
		elseif d:IsA("ClickDetector") and fireclickdetector then
			pcall(fireclickdetector, d)
			fired = true
		end
	end
	if fired then return true end

	local hold = customHoldSec or 0.05
	if VIM then
		pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game) end)
		task.wait(hold)
		pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game) end)
		return true
	elseif keypress and keyrelease then
		pcall(keypress, 0x45)
		task.wait(hold)
		pcall(keyrelease, 0x45)
		return true
	end
	return false
end

local function findActiveScrapPromptTarget(pPos, scrapFolder, maxRange)
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	local prompts = pg and pg:FindFirstChild("ActivePrompts")
	if not prompts then return nil end

	local bestScrap, bestDist = nil, maxRange
	for _, bb in ipairs(prompts:GetChildren()) do
		if bb:IsA("BillboardGui") and bb.Enabled and bb.Adornee and bb.Adornee:IsDescendantOf(scrapFolder) then
			local ad = bb.Adornee
			local part = ad:IsA("BasePart") and ad or getVisiblePart(ad)
			if part then
				local dist = (part.Position - pPos).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestScrap = part
				end
			end
		end
	end
	return bestScrap
end

do
	local lastPressTime = 0
	local busy = false
	addConn(RunService.Heartbeat:Connect(function()
		if State.unloaded or busy or not Config.autoCollectScrap or Config.autoFarmScrap then return end
		local now = os.clock()
		local delaySec = math.max(0.02, (Config.autoCollectDelayMs or 50) / 1000)
		if (now - lastPressTime) < delaySec then return end

		local pPos = getPlayerPos()
		local scrapFolder = getScrapFolder()
		if not pPos or not scrapFolder then return end

		local target = nil
		if Config.autoCollectUsePrompts then
			target = findActiveScrapPromptTarget(pPos, scrapFolder, Config.autoCollectRange)
		end

		if not target then
			local curCam = Workspace.CurrentCamera
			local bestDist = Config.autoCollectRange
			for _, item in ipairs(scrapFolder:GetChildren()) do
				local part = getVisiblePart(item)
				if part then
					local dist = (part.Position - pPos).Magnitude
					if dist <= bestDist then
						local okScreen = true
						if Config.autoCollectOnScreen and curCam then
							local _, onScreen = curCam:WorldToViewportPoint(part.Position)
							okScreen = onScreen
						end
						if okScreen then
							target = item
							bestDist = dist
						end
					end
				end
			end
		end

		if target then
			lastPressTime = now
			busy = true
			local holdSec = math.clamp((Config.autoCollectHoldMs or 25) / 1000, 0.01, 0.12)
			task.spawn(function()
				triggerScrapInteraction(target, holdSec)
				busy = false
			end)
		end
	end))
end

local stopAutoFarm = nil
do
	local failedUntil = {}
	local FARM_CAM_BIND = "CsAfkFarmAimCam"
	local farmCamBound = false
	local farmAimTarget = nil
	local farmPhysicsActive = false
	local safeZonePos = nil
	local safeZoneBaseY = nil
	local safePadPart = nil
	local farmZeroVel = nil
	local antiFallActiveHum = nil
	local savedCollide = setmetatable({}, { __mode = "k" })

	local BANDIT_SAFE_DIST = 40
	local MIMIC_SAFE_DIST = 60

	local function getFeetOffset(hrp, hum)
		if hum and hum.RigType == Enum.HumanoidRigType.R15 then
			return math.max(1.5, hum.HipHeight + (hrp and hrp.Size.Y * 0.5 or 1.0))
		end
		return 3.0
	end

	local function destroySafePad()
		if safePadPart and safePadPart.Parent then
			pcall(function() safePadPart:Destroy() end)
		end
		safePadPart = nil
	end

	-- Стабилизатор полёта без Anchored = true!
	-- ВАЖНО: при hrp.Anchored = true Roblox перестаёт реплицировать CFrame на сервер (на сервере персонаж остаётся стоять на старом месте!).
	-- BodyVelocity(0,0,0) при hrp.Anchored = false гасит гравитацию на 100%, но сохраняет сетевое владение — сервер видит ВСЕ твои перемещения и уходы в небо!
	local function setFarmStabilizer(hrp, enable)
		if enable then
			if not (hrp and hrp.Parent) then return end
			hrp.Anchored = false
			if not (farmZeroVel and farmZeroVel.Parent == hrp) then
				if farmZeroVel and farmZeroVel.Parent then
					pcall(function() farmZeroVel:Destroy() end)
				end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "CsFarmZeroVel"
				bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
				bv.Velocity = Vector3.zero
				bv.P = 1e5
				bv.Parent = hrp
				farmZeroVel = bv
			else
				farmZeroVel.Velocity = Vector3.zero
			end
		else
			if farmZeroVel and farmZeroVel.Parent then
				pcall(function() farmZeroVel:Destroy() end)
			end
			farmZeroVel = nil
		end
	end

	-- Защита от Fall Damage (отключает Freefall/FallingDown/Ragdoll на время перемещений и спуска)
	local function setAntiFallProtection(hum, enable)
		if enable then
			if not (hum and hum.Parent) then return end
			antiFallActiveHum = hum
			pcall(function()
				hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
			end)
		else
			local targetHum = hum or antiFallActiveHum
			if targetHum and targetHum.Parent then
				pcall(function()
					targetHum:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
					targetHum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
					targetHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
				end)
			end
			antiFallActiveHum = nil
		end
	end

	-- Проверка близости ЛЮБОЙ угрозы: Киллер + Бандиты + Мимики
	local function evaluatePointSafety(pos)
		if not pos then return true, math.huge end
		local minThreatDist = math.huge
		local isDanger = false

		local _, mDist = getNearestMonster(pos)
		if mDist then
			if mDist < minThreatDist then minThreatDist = mDist end
			if Config.farmSafeKiller and mDist <= Config.killerAlertDist then
				isDanger = true
			end
		end

		if Config.farmSafeKiller then
			for _, b in ipairs(getBanditTargets()) do
				local bPos = getModelPosition(b)
				if bPos then
					local d = (bPos - pos).Magnitude
					if d < minThreatDist then minThreatDist = d end
					if d <= BANDIT_SAFE_DIST then
						isDanger = true
					end
				end
			end
			for _, mi in ipairs(getMimicTargets()) do
				local miPos = getModelPosition(mi)
				if miPos then
					local d = (miPos - pos).Magnitude
					if d < minThreatDist then minThreatDist = d end
					if d <= MIMIC_SAFE_DIST then
						isDanger = true
					end
				end
			end
		end

		return not isDanger, minThreatDist
	end

	local function raycastGroundY(originPos, maxDown)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local exclude = {}
		if localPlayer and localPlayer.Character then table.insert(exclude, localPlayer.Character) end
		if safePadPart and safePadPart.Parent then table.insert(exclude, safePadPart) end
		local chars = Workspace:FindFirstChild("Characters")
		if chars then table.insert(exclude, chars) end
		local sf = getScrapFolder()
		if sf then table.insert(exclude, sf) end
		params.FilterDescendantsInstances = exclude
		params.IgnoreWater = true

		local res = Workspace:Raycast(originPos, Vector3.new(0, -(maxDown or 220), 0), params)
		return res and res.Position.Y or nil
	end

	local function setCharNoclip(char, enable)
		if enable then
			if not char then return end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					if savedCollide[d] == nil then
						savedCollide[d] = d.CanCollide
					end
					if d.CanCollide then
						pcall(function() d.CanCollide = false end)
					end
				end
			end
		else
			for part, orig in pairs(savedCollide) do
				if part and part.Parent then
					pcall(function() part.CanCollide = orig end)
				end
			end
			table.clear(savedCollide)
		end
	end

	local function setFarmAim(targetPos)
		farmAimTarget = (Config.farmAimCam and Config.autoFarmScrap and not State.unloaded) and targetPos or nil
		State.farmAimActive = (farmAimTarget ~= nil)

		if farmAimTarget then
			if not farmCamBound then
				farmCamBound = true
				pcall(function()
					RunService:BindToRenderStep(FARM_CAM_BIND, Enum.RenderPriority.Last.Value + 60, function()
						if State.unloaded or not Config.autoFarmScrap or not Config.farmAimCam or not farmAimTarget then
							State.farmAimActive = false
							return
						end
						local c = Workspace.CurrentCamera
						if not c or isPlayerInFinisher() then return end
						local camPos = c.CFrame.Position
						local lookPt = farmAimTarget
						local horiz = Vector2.new(camPos.X - lookPt.X, camPos.Z - lookPt.Z).Magnitude
						if horiz < 0.2 then
							lookPt = lookPt + Vector3.new(0, 0, -0.16)
						end
						c.CFrame = CFrame.lookAt(camPos, lookPt)
					end)
				end)
			end
		else
			if farmCamBound then
				farmCamBound = false
				pcall(function() RunService:UnbindFromRenderStep(FARM_CAM_BIND) end)
			end
		end
	end

	local function getScrapAimAndStand(scrap, visPart, hrp, hum)
		local mainObj = scrap and scrap:FindFirstChild("Main")
		local mainPart = (mainObj and mainObj:IsA("BasePart")) and mainObj or visPart
		local mainPos = mainPart.Position

		local meshTop = visPart.Position.Y + math.clamp(visPart.Size.Y * 0.5, 0.15, 1.2)
		local gY = raycastGroundY(mainPos + Vector3.new(0, 4, 0), 8)
		local topY = gY and math.max(meshTop, gY) or meshTop

		local feetOff = getFeetOffset(hrp, hum)
		local standY = math.clamp(topY + feetOff + 0.2, mainPos.Y + feetOff + 0.1, mainPos.Y + 4.15)
		local standPos = Vector3.new(mainPos.X, standY, mainPos.Z)
		return mainPos, standPos
	end

	-- Плавный ступенчатый спуск БЕЗ Anchored = true (100% репликация на сервер + 0% FallHit!)
	local function safeSteppedMoveTo(char, hrp, hum, targetPos, releaseAfter)
		if not (hrp and hrp.Parent and hum and hum.Health > 0) then return false end
		setAntiFallProtection(hum, true)
		if hum.Sit then pcall(function() hum.Sit = false end) end
		setCharNoclip(char, true)

		-- Держим Anchored = false и гасим гравитацию через BodyVelocity(0,0,0), чтобы сервер видел КАЖДЫЙ шаг!
		hrp.Anchored = false
		setFarmStabilizer(hrp, true)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero

		local startY = hrp.Position.Y
		local drop = startY - targetPos.Y
		if drop > 6 then
			local curY = startY
			hrp.CFrame = CFrame.new(targetPos.X, curY, targetPos.Z)
			task.wait(0.025)

			while curY > (targetPos.Y + 6) and not State.unloaded do
				curY = math.max(targetPos.Y, curY - 6)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				hrp.CFrame = CFrame.new(targetPos.X, curY, targetPos.Z)
				task.wait(0.02)
			end
		end

		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(targetPos)
		task.wait(0.04)

		safeZonePos = nil
		safeZoneBaseY = nil
		destroySafePad()

		if releaseAfter then
			setCharNoclip(char, false)
			setFarmStabilizer(hrp, false)
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
			farmPhysicsActive = false
		end
		return true
	end

	local function placeCharacterAtScrap(char, hrp, hum, pos)
		safeSteppedMoveTo(char, hrp, hum, pos, true)
	end

	-- Промежуточный шаг полёта для Tween (hrp.Anchored = false + BodyVelocity(0,0,0) -> сервер видит реальный полёт!)
	local function stepFlightUpright(char, hrp, hum, pos)
		farmPhysicsActive = true
		if hum then
			setAntiFallProtection(hum, true)
			if hum.Sit then pcall(function() hum.Sit = false end) end
		end
		setCharNoclip(char, true)
		hrp.Anchored = false
		setFarmStabilizer(hrp, true)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
	end

	local function landOnGround(char, hrp, hum, restoreFreefall)
		setFarmAim(nil)
		if not (hrp and hrp.Parent and hum and hum.Health > 0) then
			safeZonePos = nil
			safeZoneBaseY = nil
			destroySafePad()
			setFarmStabilizer(hrp, false)
			setCharNoclip(char, false)
			setAntiFallProtection(hum, false)
			farmPhysicsActive = false
			return
		end
		local feetOff = getFeetOffset(hrp, hum)
		local gY = raycastGroundY(hrp.Position + Vector3.new(0, 3, 0), 260)
		local targetPos = (gY and (hrp.Position.Y - gY) > (feetOff + 2.5))
			and Vector3.new(hrp.Position.X, gY + feetOff + 0.2, hrp.Position.Z)
			or hrp.Position
		safeSteppedMoveTo(char, hrp, hum, targetPos, true)
		if restoreFreefall then
			task.delay(0.35, function()
				if not Config.autoFarmScrap or (FarmModes[Config.farmModeIdx] == "Walk") then
					setAntiFallProtection(hum, false)
				end
			end)
		end
	end

	local function releaseFarmPhysics(dropToGround)
		setFarmAim(nil)
		local wasElevated = (safeZonePos ~= nil) or (safePadPart ~= nil) or farmPhysicsActive
		local char, hrp, hum = getPlayerRoot()
		if hrp and hrp.Parent and hum and hum.Health > 0 then
			if dropToGround and (wasElevated or hrp.Anchored or farmZeroVel ~= nil) and not isPlayerIncapacitated(hum) then
				landOnGround(char, hrp, hum, true)
				return
			end
			safeZonePos = nil
			safeZoneBaseY = nil
			destroySafePad()
			setFarmStabilizer(hrp, false)
			setCharNoclip(char, false)
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			setAntiFallProtection(hum, false)
		else
			safeZonePos = nil
			safeZoneBaseY = nil
			destroySafePad()
			setFarmStabilizer(nil, false)
			setCharNoclip(char, false)
			setAntiFallProtection(nil, false)
		end
		farmPhysicsActive = false
	end

	-- Анти-рэгдолл пауза: полностью отпускает тело и ждёт, пока персонаж сам встанет на ноги (+0.45с запас)
	local function waitUntilCharacterRecovers()
		setFarmAim(nil)
		local char, hrp, hum = getPlayerRoot()
		setFarmStabilizer(hrp, false)
		setCharNoclip(char, false)
		if hrp and hrp.Parent then hrp.Anchored = false end
		setAntiFallProtection(hum, false)

		local ragdollStart = os.clock()
		local nudgedUnragdoll = false
		while Config.autoFarmScrap and not State.unloaded do
			local _, curHrp, curHum = getPlayerRoot()
			if not curHrp or not curHum or curHum.Health <= 0 then
				task.wait(0.35)
				return false
			end
			if not isPlayerIncapacitated(curHum) then
				task.wait(0.45)
				return true
			end
			local st = getPlayerStatsFolder()
			local canUn = st and st:FindFirstChild("CanUnRagdoll")
			if not nudgedUnragdoll and (os.clock() - ragdollStart) > 1.2 and canUn and canUn:IsA("BoolValue") and canUn.Value == true then
				nudgedUnragdoll = true
				pcall(function() curHum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			end
			task.wait(0.15)
		end
		return false
	end

	stopAutoFarm = function()
		releaseFarmPhysics(true)
	end

	-- Небесная сейв-зона с 100% репликацией на сервер (hrp.Anchored = false + BodyVelocity(0,0,0) + платформа под ногами!)
	local function enterSkySafeZone(char, hrp, hum)
		setFarmAim(nil)
		if not (hrp and hrp.Parent and hum and hum.Health > 0) then return end
		if isPlayerIncapacitated(hum) then return end

		table.clear(failedUntil)
		setAntiFallProtection(hum, true)

		local feetOff = getFeetOffset(hrp, hum)
		local safeH = math.clamp(Config.farmSafeHeight or 24, 16, 45)

		if not safeZonePos then
			local gY = raycastGroundY(hrp.Position + Vector3.new(0, 4, 0), 240)
			safeZoneBaseY = gY or hrp.Position.Y
			safeZonePos = Vector3.new(hrp.Position.X, safeZoneBaseY + safeH, hrp.Position.Z)
		else
			safeZonePos = Vector3.new(safeZonePos.X, (safeZoneBaseY or hrp.Position.Y) + safeH, safeZonePos.Z)
		end

		-- Если киллер стоит прямо под точкой ожидания — смещаемся по небу подальше к Shop / Skill Tower
		local _, mDist = getNearestMonster(safeZonePos)
		if Config.farmSafeKiller and mDist and mDist < 85 then
			loadMapLandmarksOnce()
			local candidates = {}
			if State.cachedShopPos then table.insert(candidates, State.cachedShopPos) end
			if State.cachedSkillTowerPos then table.insert(candidates, State.cachedSkillTowerPos) end
			local bestPt, bestMD = nil, mDist
			for _, pt in ipairs(candidates) do
				local _, d = getNearestMonster(pt)
				if d and d > bestMD + 40 then
					bestMD = d
					bestPt = pt
				end
			end
			if bestPt then
				safeZoneBaseY = bestPt.Y
				safeZonePos = Vector3.new(bestPt.X, bestPt.Y + safeH, bestPt.Z)
			end
		end

		if not (safePadPart and safePadPart.Parent) then
			local pad = Instance.new("Part")
			pad.Name = "CsFarmSafePad"
			pad.Size = Vector3.new(20, 2, 20)
			pad.Transparency = 1
			pad.Anchored = true
			pad.CanCollide = true
			pad.CanQuery = true
			pad.CanTouch = false
			pad.Parent = Workspace
			safePadPart = pad
		end
		safePadPart.CFrame = CFrame.new(safeZonePos.X, safeZonePos.Y - feetOff - 1.0, safeZonePos.Z)

		setCharNoclip(char, false)
		-- КРИТИЧНО: hrp.Anchored = false! Стабилизатор держит в воздухе, а сервер видит тебя ровно на высоте +safeH (киллер НЕ достаёт)!
		hrp.Anchored = false
		setFarmStabilizer(hrp, true)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		if (hrp.Position - safeZonePos).Magnitude > 1.5 then
			hrp.CFrame = CFrame.new(safeZonePos)
		end
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
		farmPhysicsActive = true
	end

	-- Рекурсивный поиск скрапа с учётом ВСЕХ угроз (Киллер + Бандиты + Мимики)
	local function findNextScrap(pPos, preferFarFromThreat)
		local scrapFolder = getScrapFolder()
		if not scrapFolder then return nil, nil end
		local now = os.clock()
		local bestScrap, bestPart = nil, nil
		local bestScore = preferFarFromThreat and -1 or math.huge

		local function scan(folder)
			for _, item in ipairs(folder:GetChildren()) do
				if item:IsA("Folder") then
					scan(item)
				elseif (item:IsA("Model") or item:IsA("BasePart")) and (not failedUntil[item] or now >= failedUntil[item]) then
					local part = getVisiblePart(item)
					if part then
						local isSafe, threatDist = evaluatePointSafety(part.Position)
						if isSafe then
							if preferFarFromThreat then
								local score = (threatDist < 1e9) and threatDist or (part.Position - pPos).Magnitude
								if score > bestScore then
									bestScore = score
									bestScrap = item
									bestPart = part
								end
							else
								local d = (part.Position - pPos).Magnitude
								if d < bestScore then
									bestScore = d
									bestScrap = item
									bestPart = part
								end
							end
						end
					end
				end
			end
		end

		scan(scrapFolder)
		return bestScrap, bestPart
	end

	local function moveToScrap(scrap, part, forceEscapeTeleport)
		local mode = forceEscapeTeleport and "Teleport" or (FarmModes[Config.farmModeIdx] or "Teleport")
		local char, hrp, hum = getPlayerRoot()
		if not hrp or not hum or hum.Health <= 0 or isPlayerIncapacitated(hum) then return false, nil end

		local mainPos, standPos = getScrapAimAndStand(scrap, part, hrp, hum)

		if mode == "Teleport" then
			setFarmAim(mainPos)
			placeCharacterAtScrap(char, hrp, hum, standPos)
			return true, mainPos
		elseif mode == "Tween" then
			local speed = 52
			local startT = os.clock()
			local feetOff = getFeetOffset(hrp, hum)
			setFarmAim(nil)
			setAntiFallProtection(hum, true)
			hrp.Anchored = false
			setFarmStabilizer(hrp, true)
			safeZonePos = nil
			safeZoneBaseY = nil
			destroySafePad()

			while Config.autoFarmScrap and not State.unloaded do
				local curVis = getVisiblePart(scrap)
				if not curVis then
					setFarmStabilizer(hrp, false)
					setCharNoclip(char, false)
					return false, nil
				end
				local curChar, curHrp, curHum = getPlayerRoot()
				if not curHrp or not curHum or curHum.Health <= 0 or isPlayerIncapacitated(curHum) then
					setFarmStabilizer(curHrp, false)
					setCharNoclip(curChar, false)
					return false, nil
				end
				if Config.farmSafeKiller then
					local safeTarget = evaluatePointSafety(mainPos)
					if not safeTarget then
						setFarmStabilizer(curHrp, false)
						setCharNoclip(curChar, false)
						return false, nil
					end
				end

				mainPos, standPos = getScrapAimAndStand(scrap, curVis, curHrp, curHum)
				local curPos = curHrp.Position
				local diff = standPos - curPos
				local dist = diff.Magnitude
				local horizDist = Vector2.new(diff.X, diff.Z).Magnitude

				if horizDist <= 5 then
					setFarmAim(mainPos)
				end

				if dist <= 1.4 then
					setFarmAim(mainPos)
					placeCharacterAtScrap(curChar, curHrp, curHum, standPos)
					return true, mainPos
				end
				if (os.clock() - startT) > 15 then
					setFarmStabilizer(curHrp, false)
					setCharNoclip(curChar, false)
					return false, nil
				end

				local dt = RunService.Heartbeat:Wait()
				local step = math.min(dist, speed * dt)
				local nextPos = curPos + diff.Unit * step

				if horizDist > 4.5 then
					local gY = raycastGroundY(Vector3.new(nextPos.X, math.max(nextPos.Y, curPos.Y) + 35, nextPos.Z), 120)
					if gY then
						local minFlightY = gY + feetOff + 2.0
						if nextPos.Y < minFlightY then
							nextPos = Vector3.new(nextPos.X, minFlightY, nextPos.Z)
						end
					end
				end

				stepFlightUpright(curChar, curHrp, curHum, nextPos)
			end
			setFarmStabilizer(hrp, false)
			setCharNoclip(char, false)
			return false, nil
		else
			if safeZonePos ~= nil or safePadPart ~= nil or hrp.Anchored or farmZeroVel ~= nil or antiFallActiveHum ~= nil then
				landOnGround(char, hrp, hum, true)
			end
			setFarmAim(nil)

			local startT = os.clock()
			local lastCheckPos = hrp.Position
			local lastCheckT = startT

			while Config.autoFarmScrap and not State.unloaded do
				local curVis = getVisiblePart(scrap)
				if not curVis then return false, nil end
				local curChar, curHrp, curHum = getPlayerRoot()
				if not curHrp or not curHum or curHum.Health <= 0 or isPlayerIncapacitated(curHum) then
					return false, nil
				end
				if Config.farmSafeKiller then
					local safeHere = evaluatePointSafety(curHrp.Position)
					local safeTarget = evaluatePointSafety(mainPos)
					if not safeHere or not safeTarget then
						pcall(function() curHum:MoveTo(curHrp.Position) end)
						return false, nil
					end
				end

				mainPos, standPos = getScrapAimAndStand(scrap, curVis, curHrp, curHum)
				local dist3D = (mainPos - curHrp.Position).Magnitude
				local horizDist = Vector2.new(mainPos.X - curHrp.Position.X, mainPos.Z - curHrp.Position.Z).Magnitude

				if horizDist <= 3.8 and dist3D <= 5.5 then
					pcall(function() curHum:MoveTo(curHrp.Position) end)
					setFarmAim(mainPos)
					return true, mainPos
				end
				if (os.clock() - startT) > 14 then
					pcall(function() curHum:MoveTo(curHrp.Position) end)
					return false, nil
				end

				pcall(function() curHum:MoveTo(Vector3.new(mainPos.X, curHrp.Position.Y, mainPos.Z)) end)

				local now = os.clock()
				if (now - lastCheckT) >= 0.65 then
					if (curHrp.Position - lastCheckPos).Magnitude < 0.45 then
						pcall(function() curHum.Jump = true end)
					end
					lastCheckPos = curHrp.Position
					lastCheckT = now
				end
				task.wait(0.12)
			end
			return false, nil
		end
	end

	task.spawn(function()
		while not State.unloaded do
			if not Config.autoFarmScrap then
				if farmPhysicsActive or farmCamBound or safeZonePos ~= nil or safePadPart ~= nil or farmZeroVel ~= nil or antiFallActiveHum ~= nil then
					releaseFarmPhysics(true)
				end
				task.wait(0.2)
			else
				local char, hrp, hum = getPlayerRoot()
				if not hrp or not hum or hum.Health <= 0 then
					setFarmAim(nil)
					safeZonePos = nil
					safeZoneBaseY = nil
					destroySafePad()
					setFarmStabilizer(nil, false)
					setAntiFallProtection(nil, false)
					task.wait(0.4)
				elseif isPlayerIncapacitated(hum) then
					waitUntilCharacterRecovers()
				else
					local safeHere = evaluatePointSafety(hrp.Position)
					local threatNear = Config.farmSafeKiller and (not safeHere)

					local scrap, part = findNextScrap(hrp.Position, threatNear)
					if not scrap or not part then
						enterSkySafeZone(char, hrp, hum)
						task.wait(0.1)
					else
						local reached, mainPos = moveToScrap(scrap, part, threatNear)
						if reached and Config.autoFarmScrap and getVisiblePart(scrap) then
							setFarmAim(mainPos)
							task.wait(0.1)

							local collected = false
							for attempt = 1, 6 do
								if not Config.autoFarmScrap or State.unloaded then break end
								if not getVisiblePart(scrap) then collected = true break end

								local _, hNow, huNow = getPlayerRoot()
								if not hNow or not huNow or huNow.Health <= 0 then break end
								if isPlayerIncapacitated(huNow) then
									waitUntilCharacterRecovers()
									break
								end
								if Config.farmSafeKiller then
									local stillSafe = evaluatePointSafety(hNow.Position)
									if not stillSafe then
										break
									end
								end

								setFarmAim(mainPos)
								triggerScrapInteraction(scrap, 0.04)
								if attempt >= 3 then
									local pe = scrap:FindFirstChild("PromptEvent", true)
									if pe and pe:IsA("RemoteEvent") then
										pcall(function() pe:FireServer() end)
									end
								end
								task.wait(0.11)
								if not getVisiblePart(scrap) then collected = true break end
							end

							if not collected then
								failedUntil[scrap] = os.clock() + 5
							end
							task.wait(math.max(0.05, (Config.farmDelayMs or 300) / 1000))
						else
							if scrap and not reached then
								failedUntil[scrap] = os.clock() + 3.5
							end
							task.wait(0.1)
						end
					end
				end
			end
		end
	end)
end

	return function()
		if stopAutoFarm then pcall(stopAutoFarm) end
		if CollectionHoldTime and origGetHoldTime then
			pcall(function() CollectionHoldTime.GetHoldTime = origGetHoldTime end)
		end
	end, function()
		if stopAutoFarm then pcall(stopAutoFarm) end
	end
end)()
local setInfStamina, applySprintDrainState = (function()
-- === REAL CONFIGURABLE INFINITE STAMINA (ПРЯМАЯ РАБОТА С RS.Statistics.<Player>.Stamina) ===
local origSprintDrain = localPlayer and localPlayer:GetAttribute("SprintDrainMultiplier")
local staminaConn = nil
local parryStartConn = nil
local boundStaminaObj = nil
local trackedMaxStamina = 100
local prevStaminaVal = 100
local staminaWriteGuard = false

local lastJumpTime = 0
local lastSwingTime = 0
local lastParrySpendTime = 0


local function applySprintDrainState()
	if not localPlayer then return end
	if Config.infStamina and Config.staminaRun then
		local cur = localPlayer:GetAttribute("SprintDrainMultiplier")
		if cur ~= nil and cur ~= 0 then origSprintDrain = cur end
		pcall(function() localPlayer:SetAttribute("SprintDrainMultiplier", 0) end)
	else
		if origSprintDrain ~= nil then
			pcall(function() localPlayer:SetAttribute("SprintDrainMultiplier", origSprintDrain) end)
		end
	end
end

local function writeStaminaSafely(obj, val)
	if not (obj and obj.Parent) then return end
	staminaWriteGuard = true
	pcall(function() obj.Value = val end)
	prevStaminaVal = val
	staminaWriteGuard = false
end

local function getActionStates()
	local st = getPlayerStatsFolder()
	local isRun = false
	local isAtt = false
	local isParry = false
	if st then
		local r = st:FindFirstChild("Runing")
		local a = st:FindFirstChild("Attacking")
		local p = st:FindFirstChild("Parrying")
		isRun = (r and r:IsA("BoolValue") and r.Value == true) or false
		isAtt = (a and a:IsA("BoolValue") and a.Value == true) or false
		isParry = (p and p:IsA("BoolValue") and p.Value == true) or false
	end
	return isRun, isAtt, isParry
end

local function bindPlayerStaminaObj()
	local st = getPlayerStatsFolder()
	local stamObj = st and st:FindFirstChild("Stamina")
	if not (stamObj and (stamObj:IsA("NumberValue") or stamObj:IsA("IntValue"))) then
		return
	end
	if boundStaminaObj == stamObj then return end

	if staminaConn then pcall(function() staminaConn:Disconnect() end) staminaConn = nil end
	if parryStartConn then pcall(function() parryStartConn:Disconnect() end) parryStartConn = nil end

	boundStaminaObj = stamObj
	trackedMaxStamina = math.max(100, stamObj.Value)
	prevStaminaVal = stamObj.Value

	local pStart = st:FindFirstChild("ParryStart")
	if pStart and pStart:IsA("ValueBase") then
		parryStartConn = pStart:GetPropertyChangedSignal("Value"):Connect(function()
			lastParrySpendTime = os.clock()
		end)
		addConn(parryStartConn)
	end

	staminaConn = stamObj:GetPropertyChangedSignal("Value"):Connect(function()
		if State.unloaded or staminaWriteGuard then return end
		local cur = stamObj.Value
		if cur > trackedMaxStamina then
			trackedMaxStamina = cur
		end

		if not Config.infStamina then
			prevStaminaVal = cur
			return
		end

		if Config.staminaLock then
			if cur < trackedMaxStamina then
				writeStaminaSafely(stamObj, trackedMaxStamina)
			end
			return
		end

		if cur < prevStaminaVal then
			local drop = prevStaminaVal - cur
			local now = os.clock()
			local isRun, isAtt, isParry = getActionStates()

			local _, _, hum = getPlayerRoot()
			local hState = hum and hum:GetState() or nil
			local jumpedNow = ((now - lastJumpTime) <= 0.55)
				or (hState == Enum.HumanoidStateType.Jumping)
				or ((now - lastJumpTime) <= 0.85 and hState == Enum.HumanoidStateType.Freefall)

			local swungNow = isAtt or ((now - lastSwingTime) <= 0.55)
			local parriedNow = isParry or ((now - lastParrySpendTime) <= 0.55)
			local ranNow = isRun or (drop > 0 and drop < 4.5 and not jumpedNow and not swungNow and not parriedNow)

			local shouldRefund = false
			if Config.staminaJump and jumpedNow then
				shouldRefund = true
			elseif Config.staminaSwing and swungNow then
				shouldRefund = true
			elseif Config.staminaParry and parriedNow then
				shouldRefund = true
			elseif Config.staminaRun and ranNow then
				shouldRefund = true
			end

			if shouldRefund then
				writeStaminaSafely(stamObj, prevStaminaVal)
			else
				prevStaminaVal = cur
			end
		else
			prevStaminaVal = cur
		end
	end)
	addConn(staminaConn)
end

local function setInfStamina(enabled)
	Config.infStamina = enabled == true
	applySprintDrainState()
	if Config.infStamina then
		bindPlayerStaminaObj()
		if Config.staminaLock and boundStaminaObj and boundStaminaObj.Parent then
			writeStaminaSafely(boundStaminaObj, trackedMaxStamina)
		end
	end
end

-- Фиксируем моменты прыжка (обычного и с разбега), удара и нажатия блока
addConn(UIS.JumpRequest:Connect(function()
	lastJumpTime = os.clock()
end))

addConn(UIS.InputBegan:Connect(function(input, gp)
	if not gp and input.UserInputType == Enum.UserInputType.MouseButton3 then
		State.inSuperUntil = math.max(State.inSuperUntil, os.clock() + 3.2)
	end
end))

addConn(UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local char = localPlayer and localPlayer.Character
		if char and char:FindFirstChildOfClass("Tool") then
			lastSwingTime = os.clock()
		end
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		local blockKeyName = ParryKeys[Config.parryKeyIdx] or "F"
		if input.KeyCode == Enum.KeyCode.F or (Enum.KeyCode[blockKeyName] and input.KeyCode == Enum.KeyCode[blockKeyName]) then
			lastParrySpendTime = os.clock()
		end
	end
end))

do
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local swingRem = remotes and remotes:FindFirstChild("SwingFeedback")
	if swingRem and swingRem:IsA("RemoteEvent") then
		addConn(swingRem.OnClientEvent:Connect(function()
			lastSwingTime = os.clock()
		end))
	end
end

if localPlayer then
	addConn(localPlayer:GetAttributeChangedSignal("SprintDrainMultiplier"):Connect(function()
		if Config.infStamina and Config.staminaRun then
			local cur = localPlayer:GetAttribute("SprintDrainMultiplier")
			if cur ~= nil and cur ~= 0 then
				origSprintDrain = cur
				pcall(function() localPlayer:SetAttribute("SprintDrainMultiplier", 0) end)
			end
		end
	end))
	addConn(localPlayer.CharacterAdded:Connect(function()
		task.delay(1.0, function()
			if State.unloaded then return end
			bindPlayerStaminaObj()
			if Config.infStamina then
				applySprintDrainState()
			end
			Zoom.onRespawn()
			Extras.onRespawn(localPlayer and localPlayer.Character)
		end)
	end))
end

bindPlayerStaminaObj()

addConn(RunService.Heartbeat:Connect(function()
	if State.unloaded or not Config.infStamina then return end
	if not (boundStaminaObj and boundStaminaObj.Parent) then
		bindPlayerStaminaObj()
	end
	if Config.staminaRun and localPlayer and localPlayer:GetAttribute("SprintDrainMultiplier") ~= 0 then
		pcall(function() localPlayer:SetAttribute("SprintDrainMultiplier", 0) end)
	end
	if boundStaminaObj and boundStaminaObj.Parent then
		if boundStaminaObj.Value > trackedMaxStamina then
			trackedMaxStamina = boundStaminaObj.Value
		end
		if Config.staminaLock and boundStaminaObj.Value < trackedMaxStamina then
			writeStaminaSafely(boundStaminaObj, trackedMaxStamina)
		end
	end
end))

	return setInfStamina, applySprintDrainState
end)()
-- === НАПОЛНЕНИЕ ВКЛАДКИ VISUALS ===
do
	local function _run()
	local gEsp = UI.MakeGroupbox(visL, "grp_esp")

	bindControl("espEnabled", UI.MakeCheck(gEsp, "opt_enabled", false, function(v)
		Config.espEnabled = v
		refreshAllEsp()
	end))

	local scrapCheck = bindControl("scrapEnabled", UI.MakeCheck(gEsp, "opt_scrap", false, function(v)
		Config.scrapEnabled = v
		ESP.scrap.update(Config.espEnabled and Config.scrapEnabled)
	end))
	local scrapSet = UI.MakeBooleanSettings(scrapCheck.Frame)
	bindControl("scrapDot", UI.MakeCheck(scrapSet, "sub_dot", Config.scrapDot, function(v) Config.scrapDot = v ESP.scrap.refreshVisuals() end))
	bindControl("scrapDist", UI.MakeCheck(scrapSet, "sub_dist", Config.scrapDist, function(v) Config.scrapDist = v ESP.scrap.refreshVisuals() end))
	bindControl("scrapFade", UI.MakeCheck(scrapSet, "sub_fade", Config.scrapFade, function(v) Config.scrapFade = v ESP.scrap.refreshVisuals() end))
	bindControl("scrapMaxDist", UI.MakeSlider(scrapSet, "sub_maxdist", 50, 1000, Config.scrapMaxDist, "m", function(v)
		Config.scrapMaxDist = v
		ESP.scrap.refreshVisuals()
	end, true))

	local itemsCheck = bindControl("itemsEnabled", UI.MakeCheck(gEsp, "opt_items", false, function(v)
		Config.itemsEnabled = v
		ESP.items.update(Config.espEnabled and Config.itemsEnabled)
	end))
	local itemsSet = UI.MakeBooleanSettings(itemsCheck.Frame)
	bindControl("itemsDot", UI.MakeCheck(itemsSet, "sub_dot", Config.itemsDot, function(v) Config.itemsDot = v ESP.items.refreshVisuals() end))
	bindControl("itemsNames", UI.MakeCheck(itemsSet, "sub_names", Config.itemsNames, function(v) Config.itemsNames = v ESP.items.refreshVisuals() end))
	bindControl("itemsDist", UI.MakeCheck(itemsSet, "sub_dist", Config.itemsDist, function(v) Config.itemsDist = v ESP.items.refreshVisuals() end))
	bindControl("itemsFade", UI.MakeCheck(itemsSet, "sub_fade", Config.itemsFade, function(v) Config.itemsFade = v ESP.items.refreshVisuals() end))
	bindControl("itemsSpawners", UI.MakeCheck(itemsSet, "sub_spawners", Config.itemsSpawners, function(v)
		Config.itemsSpawners = v
		ESP.items.update(Config.espEnabled and Config.itemsEnabled)
	end))
	bindControl("itemsMaxDist", UI.MakeSlider(itemsSet, "sub_maxdist", 50, 1000, Config.itemsMaxDist, "m", function(v)
		Config.itemsMaxDist = v
		ESP.items.refreshVisuals()
	end, true))
	bindControl("itemBlacklist", UI.MakeMultiSelect(itemsSet, "sub_blacklist", {
		"DualAxe", "Bat", "Bandage", "Flashlight", "Katana",
		"Shovel", "Sword", "Tablet", "Spear", "Soda", "Bag",
	}, function(_, selectedMap)
		Config.itemBlacklist = {}
		for k, v in pairs(selectedMap) do
			if v then Config.itemBlacklist[k] = true end
		end
		ESP.items.update(Config.espEnabled and Config.itemsEnabled)
	end))

	local function bindEntityRow(langKey, cfgPrefix, espObj, extraFn)
		local chk = bindControl(cfgPrefix .. "Enabled", UI.MakeCheck(gEsp, langKey, false, function(v)
			Config[cfgPrefix .. "Enabled"] = v
			espObj.update(Config.espEnabled and Config[cfgPrefix .. "Enabled"])
		end))
		local set = UI.MakeBooleanSettings(chk.Frame)
		bindControl(cfgPrefix .. "Dot", UI.MakeCheck(set, "sub_dot", Config[cfgPrefix .. "Dot"], function(v) Config[cfgPrefix .. "Dot"] = v espObj.sync() end))
		bindControl(cfgPrefix .. "Names", UI.MakeCheck(set, "sub_names", Config[cfgPrefix .. "Names"], function(v) Config[cfgPrefix .. "Names"] = v espObj.sync() end))
		bindControl(cfgPrefix .. "Dist", UI.MakeCheck(set, "sub_dist", Config[cfgPrefix .. "Dist"], function(v) Config[cfgPrefix .. "Dist"] = v espObj.sync() end))
		bindControl(cfgPrefix .. "Chams", UI.MakeCheck(set, "sub_chams", Config[cfgPrefix .. "Chams"], function(v) Config[cfgPrefix .. "Chams"] = v espObj.sync() end))
		if extraFn then extraFn(set) end
	end

	bindEntityRow("opt_skilltower", "skillTower", ESP.skillTower)
	bindEntityRow("opt_killer", "killer", ESP.killer)
	bindEntityRow("opt_trader", "trader", ESP.trader, function(set)
		bindControl("traderColorIdx", UI.MakeColorCycle(set, "sub_color", TraderColors, Config.traderColorIdx, function(idx)
			Config.traderColorIdx = idx
			ESP.trader.sync()
		end))
	end)
	bindEntityRow("opt_shop", "shop", ESP.shop, function(set)
		bindControl("shopColorIdx", UI.MakeColorCycle(set, "sub_color", TraderColors, Config.shopColorIdx, function(idx)
			Config.shopColorIdx = idx
			ESP.shop.sync()
		end))
	end)
	bindEntityRow("opt_bandits", "bandits", ESP.bandits)
	bindEntityRow("opt_mimics", "mimics", ESP.mimics)
	bindEntityRow("opt_rare", "rare", ESP.rare, function(set)
		bindControl("rareAlert", UI.MakeCheck(set, "sub_alert", Config.rareAlert, function(v) Config.rareAlert = v end))
	end)

	local gWorld = UI.MakeGroupbox(visR, "grp_world")

	local tabletCheck = bindControl("tabletHud", UI.MakeCheck(gWorld, "opt_tablet", false, function(v)
		Config.tabletHud = v
		tabletFrame.Visible = v
	end))
	local tabletSet = UI.MakeBooleanSettings(tabletCheck.Frame)
	bindControl("killerAlertDist", UI.MakeSlider(tabletSet, "sub_alertdist", 50, 300, Config.killerAlertDist, "m", function(v)
		Config.killerAlertDist = v
	end))

	bindControl("fullbright", UI.MakeCheck(gWorld, "opt_fullbright", false, function(v) setFullbright(v) end))
	bindControl("noFog", UI.MakeCheck(gWorld, "opt_nofog", false, function(v) setNoFog(v) end))
	local zoomCheck = bindControl("noKillerZoom", UI.MakeCheck(gWorld, "opt_nokillerzoom", false, function(v) Zoom.set(v) end))
	local zoomSet = UI.MakeBooleanSettings(zoomCheck.Frame)
	bindControl("noZoomDisableAlign", UI.MakeCheck(zoomSet, "sub_zoom_align", Config.noZoomDisableAlign, function(v)
		Config.noZoomDisableAlign = v
		Zoom.setAlign(Config.noKillerZoom and v)
	end))
	bindControl("noZoomLockFov", UI.MakeCheck(zoomSet, "sub_zoom_fov", Config.noZoomLockFov, function(v)
		Config.noZoomLockFov = v
		Zoom.updateLoop()
	end))

	bindControl("noZoomAntiYank", UI.MakeCheck(zoomSet, "sub_zoom_antiyank", Config.noZoomAntiYank, function(v)
		Config.noZoomAntiYank = v
		Zoom.updateLoop()
	end))
	bindControl("noZoomMuteEffects", UI.MakeCheck(zoomSet, "sub_zoom_effects", Config.noZoomMuteEffects, function(v)
		Config.noZoomMuteEffects = v
		if Config.noKillerZoom then
			Zoom.toggleRemotes(false)
			Zoom.toggleRemotes(true)
		end
	end))
	bindControl("noZoomNoShake", UI.MakeCheck(zoomSet, "sub_zoom_noshake", Config.noZoomNoShake, function(v)
		Config.noZoomNoShake = v
		Zoom.applyNoShake()
		Zoom.updateLoop()
	end))
	bindControl("noZoomMuteSound", UI.MakeCheck(zoomSet, "sub_zoom_mutesnd", Config.noZoomMuteSound, function(v)
		Config.noZoomMuteSound = v
		Zoom.applyMuteSound()
	end))

	bindControl("antiDelusion", UI.MakeCheck(gWorld, "opt_antidelusion", false, function(v) Extras.setAntiDelusion(v) end))

	local chaseCheck = bindControl("muteChaseMusic", UI.MakeCheck(gWorld, "opt_mutechase", false, function(v) Extras.setMuteChaseMusic(v) end))
	local chaseSet = UI.MakeBooleanSettings(chaseCheck.Frame)
	bindControl("chaseMusicKeepInFight", UI.MakeCheck(chaseSet, "sub_chase_keepfight", Config.chaseMusicKeepInFight, function(v)
		Config.chaseMusicKeepInFight = v
		Extras.syncChaseMusic()
	end))
	bindControl("chaseMusicFightDist", UI.MakeSlider(chaseSet, "sub_chase_dist", 15, 150, Config.chaseMusicFightDist, "m", function(v)
		Config.chaseMusicFightDist = v
		Extras.syncChaseMusic()
	end))

	local limbCheck = bindControl("limbAlert", UI.MakeCheck(gWorld, "opt_limbalert", false, function(v)
		Config.limbAlert = v
		if not v then limbFrame.Visible = false end
	end))
	local limbSet = UI.MakeBooleanSettings(limbCheck.Frame)
	bindControl("limbAlertPct", UI.MakeSlider(limbSet, "sub_limbpct", 10, 80, Config.limbAlertPct, "%", function(v) Config.limbAlertPct = v end))
	bindControl("limbAlwaysShow", UI.MakeCheck(limbSet, "sub_limbalways", Config.limbAlwaysShow, function(v) Config.limbAlwaysShow = v end))
	end
	_run()
end

-- === НАПОЛНЕНИЕ ВКЛАДКИ COMBAT ===
do
	local function _run()
	local gParry = UI.MakeGroupbox(combL, "grp_combat_parry")
	bindControl("autoParry", UI.MakeCheck(gParry, "opt_autoparry", false, function(v) Config.autoParry = v end))
	local autoEquipCheck = bindControl("autoEquipWeapon", UI.MakeCheck(gParry, "opt_autoequip", Config.autoEquipWeapon, function(v) Config.autoEquipWeapon = v end))
	local autoEquipSet = UI.MakeBooleanSettings(autoEquipCheck.Frame)
	bindControl("autoEquipRange", UI.MakeSlider(autoEquipSet, "sub_equipdist", 20, 200, Config.autoEquipRange, "m", function(v) Config.autoEquipRange = v end))
	bindControl("parryRange", UI.MakeSlider(gParry, "sub_parryrange", 6, 30, Config.parryRange, "m", function(v) Config.parryRange = v end))
	bindControl("parryKeyIdx", UI.MakeModeCycle(gParry, "sub_parrykey", ParryKeys, Config.parryKeyIdx, function(idx) Config.parryKeyIdx = idx end))
	bindControl("parryDelayMs", UI.MakeSlider(gParry, "sub_parrydelay", 0, 500, Config.parryDelayMs, "ms", function(v) Config.parryDelayMs = v end))
	bindControl("parryHoldMs", UI.MakeSlider(gParry, "sub_parryhold", 50, 500, Config.parryHoldMs, "ms", function(v) Config.parryHoldMs = v end))
	bindControl("parryCooldownMs", UI.MakeSlider(gParry, "sub_parrycd", 150, 1500, Config.parryCooldownMs, "ms", function(v) Config.parryCooldownMs = v end))

	local gSuper = UI.MakeGroupbox(combR, "grp_combat_super")
	bindControl("autoSuper", UI.MakeCheck(gSuper, "opt_autosuper", false, function(v) Config.autoSuper = v end))
	bindControl("superModeIdx", UI.MakeModeCycle(gSuper, "sub_supermode", SuperTriggerModes, Config.superModeIdx, function(idx) Config.superModeIdx = idx end))
	bindControl("superClicks", UI.MakeSlider(gSuper, "sub_superclicks", 2, 5, Config.superClicks, "x", function(v) Config.superClicks = v end))
	bindControl("superIntervalMs", UI.MakeSlider(gSuper, "sub_superint", 30, 120, Config.superIntervalMs, "ms", function(v) Config.superIntervalMs = v end))
	bindControl("superManualKey", UI.MakeKeybind(gSuper, "sub_superkey", Config.superManualKey, function(key) Config.superManualKey = key end))
	end
	_run()
end

-- === НАПОЛНЕНИЕ ВКЛАДКИ MISC ===
do
	local function _run()
	local gGame = UI.MakeGroupbox(miscL, "grp_gameplay")

	bindControl("instantPickup", UI.MakeCheck(gGame, "opt_instpickup", false, function(v) Config.instantPickup = v end))

	bindControl("instantBandage", UI.MakeCheck(gGame, "opt_instbandage", false, function(v) Extras.setInstantBandage(v) end))

	bindControl("infInventory", UI.MakeCheck(gGame, "opt_infinv", false, function(v) Extras.setInfInventory(v) end))

	local autoColCheck = bindControl("autoCollectScrap", UI.MakeCheck(gGame, "opt_autocollect", false, function(v) Config.autoCollectScrap = v end))
	local autoColSet = UI.MakeBooleanSettings(autoColCheck.Frame)
	bindControl("autoCollectRange", UI.MakeSlider(autoColSet, "sub_range", 3, 15, Config.autoCollectRange, "m", function(v) Config.autoCollectRange = v end))
	bindControl("autoCollectDelayMs", UI.MakeSlider(autoColSet, "sub_col_delay", 25, 250, Config.autoCollectDelayMs, "ms", function(v) Config.autoCollectDelayMs = v end))
	bindControl("autoCollectHoldMs", UI.MakeSlider(autoColSet, "sub_col_hold", 10, 100, Config.autoCollectHoldMs, "ms", function(v) Config.autoCollectHoldMs = v end))
	bindControl("autoCollectUsePrompts", UI.MakeCheck(autoColSet, "sub_col_prompts", Config.autoCollectUsePrompts, function(v) Config.autoCollectUsePrompts = v end))
	bindControl("autoCollectOnScreen", UI.MakeCheck(autoColSet, "sub_onscreen", Config.autoCollectOnScreen, function(v) Config.autoCollectOnScreen = v end))

	local autoFarmCheck = bindControl("autoFarmScrap", UI.MakeCheck(gGame, "opt_autofarm", false, function(v)
		Config.autoFarmScrap = v
		if not v and stopAutoFarmFn then pcall(stopAutoFarmFn) end
	end))
	local autoFarmSet = UI.MakeBooleanSettings(autoFarmCheck.Frame)
	bindControl("farmModeIdx", UI.MakeModeCycle(autoFarmSet, "sub_mode", FarmModes, Config.farmModeIdx, function(idx) Config.farmModeIdx = idx end))
	bindControl("farmDelayMs", UI.MakeSlider(autoFarmSet, "sub_delay", 100, 1500, Config.farmDelayMs, "ms", function(v) Config.farmDelayMs = v end))
	bindControl("farmSafeKiller", UI.MakeCheck(autoFarmSet, "sub_safekiller", Config.farmSafeKiller, function(v) Config.farmSafeKiller = v end))
	bindControl("farmSafeHeight", UI.MakeSlider(autoFarmSet, "sub_safeheight", 16, 45, Config.farmSafeHeight, "m", function(v) Config.farmSafeHeight = v end))
	bindControl("farmAimCam", UI.MakeCheck(autoFarmSet, "sub_aimcam", Config.farmAimCam, function(v) Config.farmAimCam = v end))

	local stamCheck = bindControl("infStamina", UI.MakeCheck(gGame, "opt_infstam", false, function(v) setInfStamina(v) end))
	local stamSet = UI.MakeBooleanSettings(stamCheck.Frame)
	bindControl("staminaRun", UI.MakeCheck(stamSet, "sub_stam_run", Config.staminaRun, function(v) Config.staminaRun = v applySprintDrainState() end))
	bindControl("staminaJump", UI.MakeCheck(stamSet, "sub_stam_jump", Config.staminaJump, function(v) Config.staminaJump = v end))
	bindControl("staminaSwing", UI.MakeCheck(stamSet, "sub_stam_swing", Config.staminaSwing, function(v) Config.staminaSwing = v end))
	bindControl("staminaParry", UI.MakeCheck(stamSet, "sub_stam_parry", Config.staminaParry, function(v) Config.staminaParry = v end))
	bindControl("staminaLock", UI.MakeCheck(stamSet, "sub_stam_lock", Config.staminaLock, function(v) Config.staminaLock = v end))

	local scanWin, scanSetCompact, stopScanner = (function()
	-- === ВСТРОЕННЫЙ СКАНЕР (РАБОТАЕТ ВНУТРИ ОСНОВНОГО ХАБА, ОТДЕЛЬНЫЙ ФАЙЛ НЕ НУЖЕН) ===
	local scanWin = Instance.new("Frame")
	scanWin.Name = "EmbeddedScanner"
	scanWin.Size = UDim2.fromOffset(440, 290)
	scanWin.AnchorPoint = Vector2.new(0.5, 0)
	scanWin.Position = UDim2.new(0.5, 0, 0, 70)
	scanWin.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	scanWin.BorderSizePixel = 0
	scanWin.Active = true
	scanWin.Visible = false
	scanWin.ZIndex = 130
	scanWin.Parent = screenGui
	Instance.new("UICorner", scanWin).CornerRadius = UDim.new(0, 8)
	local swStroke = Instance.new("UIStroke", scanWin)
	swStroke.Color = Theme.White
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
		b.TextColor3 = Theme.White
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.ZIndex = 132
		b.Parent = swTop
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		return b
	end

	local swBtnLive = mkScanBtn("START LIVE", 0, 0.27, Color3.fromRGB(40, 140, 75))
	local swBtnCopy = mkScanBtn("COPY LOG", 0.28, 0.27, Color3.fromRGB(45, 110, 200))
	local swBtnScan = mkScanBtn("SCAN NOW", 0.56, 0.22, Color3.fromRGB(65, 65, 80))
	local swBtnMin = mkScanBtn("_", 0.79, 0.10, Color3.fromRGB(50, 50, 60))
	local swBtnClose = mkScanBtn("X", 0.90, 0.10, Color3.fromRGB(150, 45, 45))

	local swStatus = Instance.new("TextLabel")
	swStatus.Size = UDim2.new(1, -16, 0, 18)
	swStatus.Position = UDim2.fromOffset(8, 40)
	swStatus.BackgroundTransparency = 1
	swStatus.Font = Enum.Font.Gotham
	swStatus.TextSize = 11
	swStatus.TextXAlignment = Enum.TextXAlignment.Left
	swStatus.TextColor3 = Color3.fromRGB(180, 225, 255)
	swStatus.Text = "[v34] Press SCAN NOW or START LIVE before fight/zoom."
	swStatus.ZIndex = 131
	swStatus.Parent = scanWin

	local swScroll = Instance.new("ScrollingFrame")
	swScroll.Size = UDim2.new(1, -16, 1, -68)
	swScroll.Position = UDim2.fromOffset(8, 60)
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
	swBox.Text = ""
	swBox.ZIndex = 132
	swBox.Parent = swScroll

	local scanLogs = {}
	local scanConns = {}
	local scanLive = false
	local scanCompact = false

	local function scanFmtAttrs(inst)
		local ok, a = pcall(function() return inst:GetAttributes() end)
		if not ok or not a then return "" end
		local t = {}
		for k, v in pairs(a) do table.insert(t, tostring(k) .. "=" .. tostring(v)) end
		return #t > 0 and (" {" .. table.concat(t, ", ") .. "}") or ""
	end

	local lastBoxRefresh = 0
	local function scanRefreshBox(force)
		if not force and (scanCompact or not swScroll.Visible) then return end
		local now = os.clock()
		if not force and (now - lastBoxRefresh) < 0.5 then return end
		lastBoxRefresh = now
		local full = table.concat(scanLogs, "\n")
		swBox.Text = #full > 12000 and ("...(top trimmed, full in clipboard)...\n" .. string.sub(full, -11500)) or full
	end

	local function scanLog(s)
		if #scanLogs >= 600 then table.remove(scanLogs, 1) end
		table.insert(scanLogs, s)
		if not scanLive then scanRefreshBox(false) end
	end

	local function scanClearConns()
		for _, c in ipairs(scanConns) do pcall(function() c:Disconnect() end) end
		table.clear(scanConns)
	end

	local function scanSetCompact(c)
		scanCompact = c == true
		if scanCompact then
			scanWin.Size = UDim2.fromOffset(390, 66)
			swScroll.Visible = false
		else
			scanWin.Size = UDim2.fromOffset(440, 290)
			swScroll.Visible = true
			scanRefreshBox(true)
		end
	end

	local function runEmbeddedScan()
		scanLog("=== [THE HELL ON EARTH v34] ===")
		scanLog("=== 1. REMOTES & CONFIGURATION (RS) ===")
		pcall(function()
			local cfg = ReplicatedStorage:FindFirstChild("Configuration")
			if cfg then
				scanLog("-- RS.Configuration" .. scanFmtAttrs(cfg) .. " --")
				for _, c in ipairs(cfg:GetDescendants()) do
					local vstr = c:IsA("ValueBase") and (" = " .. tostring(c.Value)) or ""
					scanLog("  " .. c.Name .. " [" .. c.ClassName .. "]" .. vstr .. scanFmtAttrs(c))
				end
			end
			for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
				if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
					scanLog("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
				end
			end
		end)

		scanLog("\n=== 2. WORKSPACE TOP + CHARACTERS + NPCS ===")
		pcall(function()
			for _, ch in ipairs(Workspace:GetChildren()) do
				if not isRealPlayerCharacter(ch) and ch.Name ~= "Camera" then
					scanLog("  WS." .. ch.Name .. " [" .. ch.ClassName .. "] (" .. #ch:GetChildren() .. ")" .. scanFmtAttrs(ch))
				end
			end
			local chars = Workspace:FindFirstChild("Characters")
			if chars then
				scanLog("-- Characters (" .. #chars:GetChildren() .. ") --")
				for _, ch in ipairs(chars:GetChildren()) do
					local isP = isRealPlayerCharacter(ch) and "PLAYER" or "NPC"
					scanLog("  " .. ch.Name .. " [" .. ch.ClassName .. "] (" .. isP .. ")" .. scanFmtAttrs(ch))
				end
			end
		end)

		scanLog("\n=== 3. MAP MODE & MARKERS (PRESS [M] BEFORE SCAN!) ===")
		pcall(function()
			local cnt = 0
			for _, d in ipairs(Workspace:GetDescendants()) do
				if d:IsA("BillboardGui") and d.Name ~= "LootEsp" and d.Parent ~= screenGui then
					cnt = cnt + 1
					if cnt <= 30 then
						local texts = {}
						for _, t in ipairs(d:GetDescendants()) do
							if t:IsA("TextLabel") and t.Text ~= "" then table.insert(texts, t.Text) end
						end
						scanLog("  WS_BB: " .. d:GetFullName() .. " [" .. table.concat(texts, " | ") .. "]")
					end
				end
			end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if pg then
				local pCnt = 0
				for _, d in ipairs(pg:GetDescendants()) do
					local ln = string.lower(d.Name)
					if ln:find("map") or ln:find("marker") or ln:find("waypoint") or ln:find("mouse") or ln:find("mmb")
						or ln:find("parry") or ln:find("glory") or ln:find("eye") or ln:find("stare") or ln:find("stam") or ln:find("prompt") then
						pCnt = pCnt + 1
						if pCnt <= 40 then
							local vis = d:IsA("GuiObject") and (" Vis=" .. tostring(d.Visible)) or ""
							scanLog("  PG: " .. d:GetFullName() .. " [" .. d.ClassName .. "]" .. vis)
						end
					end
				end
			end
		end)

		scanLog("\n=== 4. SCRAP & LINEPROMPTS ===")
		pcall(function()
			local sf = getScrapFolder()
			local first = sf and sf:GetChildren()[1]
			if first then
				scanLog("  FirstScrap: " .. first.Name .. scanFmtAttrs(first))
				for _, d in ipairs(first:GetDescendants()) do
					local ex = d:IsA("ValueBase") and ("=" .. tostring(d.Value)) or ""
					scanLog("    - " .. d.Name .. " [" .. d.ClassName .. "]" .. ex .. scanFmtAttrs(d))
				end
			end
		end)

		scanRefreshBox()

		if getgc then
			task.spawn(function()
				local okGc, gc = pcall(getgc, true)
				if not okGc or type(gc) ~= "table" then return end
				local found = 0
				scanLog("\n=== 5. STAMINA / JUMP / PARRY / MAP TABLES ===")
				for i, v in ipairs(gc) do
					if i % 2500 == 0 then task.wait() end
					if type(v) == "table" then
						local hit = false
						pcall(function()
							for k, val in pairs(v) do
								if type(k) == "string" then
									local lk = string.lower(k)
									if (lk:find("stam") or lk:find("jump") or lk:find("parry") or lk:find("glory") or lk:find("mapmode"))
										and (type(val) == "number" or type(val) == "boolean" or type(val) == "function") then
										hit = true
										break
									end
								end
							end
						end)
						if hit then
							found = found + 1
							if found <= 25 then
								local keys = {}
								pcall(function()
									for kk, vv in pairs(v) do
										local tv = type(vv)
										local s = (tv == "number" or tv == "boolean" or tv == "string") and tostring(vv) or tv
										table.insert(keys, tostring(kk) .. "=" .. s)
										if #keys >= 8 then break end
									end
								end)
								scanLog("  GC: {" .. table.concat(keys, ", ") .. "}")
							end
						end
					end
				end
				scanLog("\n=== 6. DEEP STAMINA / WEAPON / CHARACTER AUDIT ===")
				pcall(function()
					local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
					local sBar = pg and pg:FindFirstChild("HUD") and pg.HUD:FindFirstChild("Bars") and pg.HUD.Bars:FindFirstChild("Stamina")
					if sBar then
						local valLbl = sBar:FindFirstChild("Value", true)
						local barF = sBar:FindFirstChild("Bar", true)
						local enF = sBar:FindFirstChild("Energy", true)
						scanLog(string.format("  HUD.Stamina: Value=%s | Bar=%s | Energy=%s",
							valLbl and valLbl:IsA("TextLabel") and valLbl.Text or "?",
							barF and barF:IsA("GuiObject") and tostring(barF.Size) or "?",
							enF and enF:IsA("GuiObject") and tostring(enF.Size) or "?"))
					end

					local char = localPlayer and localPlayer.Character
					if char then
						scanLog("  -- Character Values/Bindables/Scripts --")
						local vCnt = 0
						for _, d in ipairs(char:GetDescendants()) do
							if d:IsA("ValueBase") or d:IsA("BindableEvent") or d:IsA("BindableFunction") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
								vCnt = vCnt + 1
								if vCnt <= 35 then
									local extra = d:IsA("ValueBase") and ("=" .. tostring(d.Value)) or ""
									scanLog("    " .. d:GetFullName() .. " [" .. d.ClassName .. "]" .. extra .. scanFmtAttrs(d))
								end
							end
						end
					end

					local statsRoot = ReplicatedStorage:FindFirstChild("Statistics")
					local myStats = statsRoot and localPlayer and statsRoot:FindFirstChild(localPlayer.Name)
					if myStats then
						scanLog("  -- RS.Statistics." .. localPlayer.Name .. " --")
						for _, d in ipairs(myStats:GetDescendants()) do
							if d:IsA("ValueBase") then
								scanLog("    " .. d.Name .. " [" .. d.ClassName .. "] = " .. tostring(d.Value))
							end
						end
					end
				end)

				scanLog("\n=== 7. CAMERA ZOOM, BANDAGE & LIMBS AUDIT (FAST) ===")
				pcall(function()
					local char = localPlayer and localPlayer.Character
					if char then
						local hum = char:FindFirstChildOfClass("Humanoid")
						if hum then scanLog("  HumAttrs:" .. scanFmtAttrs(hum)) end
						if localPlayer then scanLog("  PlrAttrs:" .. scanFmtAttrs(localPlayer)) end
						local mySt = getPlayerStatsFolder()
						if mySt then scanLog("  StatsAttrs:" .. scanFmtAttrs(mySt)) end

						local bp = localPlayer and localPlayer:FindFirstChildOfClass("Backpack")
						local bdg = char:FindFirstChild("Bandage") or (bp and bp:FindFirstChild("Bandage"))
						if bdg then
							scanLog("  BANDAGE (" .. bdg.Parent.Name .. "):" .. scanFmtAttrs(bdg))
							for _, d in ipairs(bdg:GetDescendants()) do
								if d:IsA("ValueBase") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("RemoteEvent") then
									local ex = d:IsA("ValueBase") and ("=" .. tostring(d.Value)) or ""
									scanLog("    - " .. d.Name .. " [" .. d.ClassName .. "]" .. ex .. scanFmtAttrs(d))
								end
							end
						end
					end

					local mods = ReplicatedStorage:FindFirstChild("Modules")
					if mods then
						local mNames = {}
						for _, m in ipairs(mods:GetChildren()) do table.insert(mNames, m.Name) end
						scanLog("  RS.Modules: " .. table.concat(mNames, ", "))
					end

					local ps = localPlayer and localPlayer:FindFirstChild("PlayerScripts")
					if ps then
						local psNames = {}
						for _, ch in ipairs(ps:GetChildren()) do
							if ch.Name ~= "PlayerModule" and ch.Name ~= "RbxCharacterSounds" and ch.Name ~= "PlayerScriptsLoader" then
								table.insert(psNames, ch.Name .. "[" .. ch.ClassName .. "]")
							end
						end
						scanLog("  PlayerScripts: " .. table.concat(psNames, ", "))
					end
				end)

				-- Мгновенный аудит FovController, CameraModule и подписок RenderStepped/Remotes (без getgc!)
				pcall(function()
					local mods = ReplicatedStorage:FindFirstChild("Modules")
					if mods then
						for _, mName in ipairs({ "FovController", "CameraShaker", "Shaker", "ReliableSoundPlayback", "StaticAudioPlayback", "InventoryCapacity", "InventoryNotice", "ToolAnimationCompletion", "ToolHandler", "CooldownValues", "Music" }) do
							local mObj = mods:FindFirstChild(mName)
							if mObj and mObj:IsA("ModuleScript") then
								local okR, mt = pcall(require, mObj)
								if okR and type(mt) == "table" then
									local ks = {}
									for k, v in pairs(mt) do table.insert(ks, tostring(k) .. "=" .. type(v)) end
									scanLog("  " .. mName .. ": {" .. table.concat(ks, ", ") .. "}")
								end
							end
						end
					end
					local bgm = Workspace:FindFirstChild("BackgroundMusic")
					if bgm then
						local items = {}
						for _, ch in ipairs(bgm:GetDescendants()) do
							if ch:IsA("Sound") then
								table.insert(items, ch.Name .. "(" .. ch.SoundId .. " play=" .. tostring(ch.IsPlaying) .. " v=" .. string.format("%.2f", ch.Volume) .. ")")
							end
						end
						scanLog("  BackgroundMusic: " .. table.concat(items, ", "))
					end
					pcall(function()
						local playing = {}
						for _, root in ipairs({ SoundService, Workspace, localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui"), ReplicatedStorage }) do
							if root then
								for _, s in ipairs(root:GetDescendants()) do
									if s:IsA("Sound") and s.IsPlaying and s.Volume > 0.01 then
										table.insert(playing, s:GetFullName() .. "(" .. s.SoundId .. " v=" .. string.format("%.2f", s.Volume) .. ")")
										if #playing >= 12 then break end
									end
								end
							end
						end
						if #playing > 0 then scanLog("  PlayingSounds: " .. table.concat(playing, " | ")) end
					end)
					pcall(function()
						if State.getRecentSounds then
							local rec = State.getRecentSounds()
							if #rec > 0 then scanLog("  RecentSounds: " .. table.concat(rec, " || ")) end
						end
						local mods = ReplicatedStorage:FindFirstChild("Modules")
						local mm = mods and mods:FindFirstChild("Music")
						if mm and _getupvalues then
							local okR, mt = pcall(require, mm)
							if okR and type(mt) == "table" then
								local uInfo = {}
								for fnName, fn in pairs(mt) do
									if type(fn) == "function" then
										local okU, ups = pcall(_getupvalues, fn)
										if okU and type(ups) == "table" then
											for _, uv in pairs(ups) do
												if typeof(uv) == "Instance" then
													table.insert(uInfo, fnName .. ":" .. uv:GetFullName())
												end
											end
										end
									end
								end
								if #uInfo > 0 then scanLog("  MusicUpvals: " .. table.concat(uInfo, ", ")) end
							end
						end
						local lm = mods and mods:FindFirstChild("MapLandmarks")
						if lm then
							local okR, lt = pcall(require, lm)
							if okR and type(lt) == "table" then
								local ks = {}
								for k, v in pairs(lt) do table.insert(ks, tostring(k) .. "=" .. typeof(v)) end
								scanLog("  MapLandmarks: {" .. table.concat(ks, ", ") .. "}")
							end
						end
						scanLog("  StreamingEnabled: " .. tostring(Workspace.StreamingEnabled))
					end)
					local pfs = Workspace:FindFirstChild("PartForSounds")
					if pfs then
						local items = {}
						for _, ch in ipairs(pfs:GetDescendants()) do
							if ch:IsA("Sound") then
								table.insert(items, ch.Name .. "(" .. ch.SoundId .. ")")
							end
						end
						scanLog("  PartForSounds: " .. table.concat(items, ", "))
					end
					local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
					local eff = pg and pg:FindFirstChild("Effects")
					if eff then
						local items = {}
						for _, ch in ipairs(eff:GetDescendants()) do
							if ch:IsA("Sound") then
								table.insert(items, ch.Name .. "(" .. ch.SoundId .. ")")
							end
						end
						if #items > 0 then scanLog("  EffectsSounds: " .. table.concat(items, ", ")) end
					end
					local chars = Workspace:FindFirstChild("Characters")
					local mon = chars and chars:FindFirstChild("Monster")
					if mon then
						local mSnd = {}
						for _, ch in ipairs(mon:GetDescendants()) do
							if ch:IsA("Sound") then
								table.insert(mSnd, ch.Name .. "(" .. ch.SoundId .. ")")
							end
						end
						if #mSnd > 0 then scanLog("  MonsterSounds: " .. table.concat(mSnd, ", ")) end
					end
					-- Глубокая проверка InventoryCapacity.Get + Viewmodel Animators + CooldownValues
					pcall(function()
						local mods = ReplicatedStorage:FindFirstChild("Modules")
						local icMs = mods and mods:FindFirstChild("InventoryCapacity")
						if icMs and localPlayer then
							local okR, ic = pcall(require, icMs)
							if okR and type(ic) == "table" and type(ic.Get) == "function" then
								local okG, res = pcall(ic.Get, localPlayer)
								if okG then
									if type(res) == "table" then
										local ps = {}
										for kk, vv in pairs(res) do table.insert(ps, tostring(kk) .. "=" .. tostring(vv)) end
										scanLog("  InvCap.Get(plr): {" .. table.concat(ps, ", ") .. "}")
									else
										scanLog("  InvCap.Get(plr): " .. tostring(res) .. " [" .. type(res) .. "]")
									end
								end
							end
						end
						local curC = Workspace.CurrentCamera
						if curC then
							local vmAnims = {}
							for _, d in ipairs(curC:GetDescendants()) do
								if d:IsA("Animator") or d:IsA("AnimationController") then
									table.insert(vmAnims, d:GetFullName())
								end
							end
							if #vmAnims > 0 then scanLog("  CamAnimators: " .. table.concat(vmAnims, ", ")) end
						end
						local cdMs = mods and mods:FindFirstChild("CooldownValues")
						if cdMs and localPlayer then
							local okR, cd = pcall(require, cdMs)
							if okR and type(cd) == "table" and type(cd.ForPlayer) == "function" then
								local okC, res = pcall(cd.ForPlayer, localPlayer)
								if okC and type(res) == "table" then
									local ps = {}
									for kk, vv in pairs(res) do table.insert(ps, tostring(kk) .. "=" .. tostring(vv)) end
									scanLog("  CooldownValues: {" .. table.concat(ps, ", ") .. "}")
								end
							end
						end
						local wsMon = Workspace:FindFirstChild("Monster")
						if wsMon then
							local wms = {}
							for _, ch in ipairs(wsMon:GetDescendants()) do
								if ch:IsA("Sound") then table.insert(wms, ch.Name .. "(" .. ch.SoundId .. ")") end
							end
							if #wms > 0 then scanLog("  WS.MonsterSounds: " .. table.concat(wms, ", ")) end
						end
						local tacMs = mods and mods:FindFirstChild("ToolAnimationCompletion")
						if tacMs and _getconstants then
							local okR, tac = pcall(require, tacMs)
							if okR and type(tac) == "table" and type(tac.Wait) == "function" then
								local okC, cs = pcall(_getconstants, tac.Wait)
								if okC and type(cs) == "table" then
									local list = {}
									for _, cv in ipairs(cs) do
										if type(cv) == "string" or type(cv) == "number" then table.insert(list, tostring(cv)) end
									end
									scanLog("  ToolAnimComp.Wait consts: " .. table.concat(list, ", "))
								end
							end
						end
					end)
					local char = localPlayer and localPlayer.Character
					local cmMod = char and char:FindFirstChild("CameraModule")
					if cmMod and cmMod:IsA("ModuleScript") then
						local okR, cm = pcall(require, cmMod)
						if okR and type(cm) == "table" then
							local ks = {}
							for k, v in pairs(cm) do table.insert(ks, tostring(k) .. "=" .. type(v)) end
							scanLog("  CameraModule: {" .. table.concat(ks, ", ") .. "}")
						end
					end
					if getconnections then
						local function connOwner(c)
							local fn = c and c.Function
							if type(fn) ~= "function" then return "?" end
							local okE, env = pcall(_getfenv, fn)
							local s = okE and type(env) == "table" and rawget(env, "script") or nil
							return (s and typeof(s) == "Instance") and s:GetFullName() or "C/anon"
						end
						local remotes = ReplicatedStorage:FindFirstChild("Remotes")
						if remotes then
							for _, rn in ipairs({ "Seen", "UnSeen", "PreChase", "EndChase", "Peak", "Cutscene", "Scream", "Blind", "DelusionEncounter", "InventoryFull" }) do
								local r = remotes:FindFirstChild(rn)
								if r and r:IsA("RemoteEvent") then
									local okG, cs = pcall(getconnections, r.OnClientEvent)
									if okG and cs and #cs > 0 then
										local owners = {}
										for _, c in ipairs(cs) do table.insert(owners, connOwner(c) .. "(en=" .. tostring(c.Enabled) .. ")") end
										scanLog("  REM_CONN " .. rn .. ": " .. table.concat(owners, ", "))
									end
								end
							end
						end
						local okRS, rsConns = pcall(getconnections, RunService.RenderStepped)
						if okRS and rsConns then
							local owners = {}
							local seen = {}
							for _, c in ipairs(rsConns) do
								local o = connOwner(c)
								if not seen[o] and o ~= "C/anon" then
									seen[o] = true
									table.insert(owners, o)
								end
							end
							scanLog("  RENDER_CONNS: " .. table.concat(owners, " | "))
						end
					end
				end)
				scanRefreshBox(true)
				swStatus.Text = "Scan done! Lines: " .. tostring(#scanLogs) .. " (press COPY LOG)"
			end)
		end
	end

	local function hookScanModel(m)
		local hum = m:FindFirstChildOfClass("Humanoid")
		local anim = hum and hum:FindFirstChildOfClass("Animator")
		if anim then
			table.insert(scanConns, anim.AnimationPlayed:Connect(function(tr)
				if not scanLive then return end
				local pPos = getPlayerPos()
				local mp = getAnyPart(m)
				local dist = (pPos and mp) and math.floor((pPos - mp.Position).Magnitude) or -1
				-- Не спамим лог далёкими бандитами и торговцем
				if m.Name ~= "Monster" and dist > 45 then return end
				local aid = tr.Animation and tr.Animation.AnimationId or "?"
				local anm = tr.Animation and tr.Animation.Name or tr.Name
				scanLog(string.format("[%.1f] ANIM %s d=%dm loop=%s id=%s name=%s p=%s",
					os.clock() % 1000, m.Name, dist, tostring(tr.Looped), aid, anm, tostring(tr.Priority)))
			end))
		end
	end

	addConn(swBtnScan.MouseButton1Click:Connect(function()
		scanLive = false
		scanClearConns()
		table.clear(scanLogs)
		scanSetCompact(false)
		swStatus.Text = "Scanning..."
		task.spawn(runEmbeddedScan)
	end))

	addConn(swBtnLive.MouseButton1Click:Connect(function()
		scanClearConns()
		table.clear(scanLogs)
		scanLive = true
		scanSetCompact(true)
		setMenuOpen(false)
		swStatus.Text = "LIVE ON! Catch 1 zoom/sound, then press COPY LOG."
		Zoom.hookFov()
		Zoom.ensureSoundHooks()
		local lastFovCtrlLog = 0
		Zoom.setLiveLog(function(action, val)
			if not scanLive then return end
			local now = os.clock()
			if (now - lastFovCtrlLog) < 0.12 then return end
			lastFovCtrlLog = now
			scanLog(string.format("[%.1f] FOV_CTRL %s = %s", now % 1000, tostring(action), tostring(val)))
		end)
		task.spawn(runEmbeddedScan)

		local curC = Workspace.CurrentCamera
		if curC then
			local lastFovLog = 0
			local lastYankLog = 0
			local prevCamLook = curC.CFrame.LookVector
			table.insert(scanConns, curC:GetPropertyChangedSignal("CameraType"):Connect(function()
				if scanLive then
					scanLog(string.format("[%.1f] CAM_TYPE=%s", os.clock() % 1000, tostring(curC.CameraType)))
				end
			end))
			table.insert(scanConns, curC:GetPropertyChangedSignal("CameraSubject"):Connect(function()
				if scanLive then
					local subj = curC.CameraSubject
					scanLog(string.format("[%.1f] CAM_SUBJ=%s", os.clock() % 1000, subj and subj:GetFullName() or "nil"))
				end
			end))
			table.insert(scanConns, curC:GetPropertyChangedSignal("FieldOfView"):Connect(function()
				if scanLive and curC.FieldOfView < 66 and (os.clock() - lastFovLog) > 0.35 then
					lastFovLog = os.clock()
					scanLog(string.format("[%.1f] CAM_FOV=%.1f Type=%s", os.clock() % 1000, curC.FieldOfView, tostring(curC.CameraType)))
				end
			end))
			table.insert(scanConns, RunService.RenderStepped:Connect(function()
				if not scanLive then return end
				local lk = curC.CFrame.LookVector
				local ang = math.deg(math.acos(math.clamp(prevCamLook:Dot(lk), -1, 1)))
				local md = UIS:GetMouseDelta().Magnitude
				prevCamLook = lk
				if ang > 6 and md < 1.5 and (os.clock() - lastYankLog) > 0.35 then
					lastYankLog = os.clock()
					scanLog(string.format("[%.1f] CAM_YANK deg=%.1f fov=%.1f type=%s", os.clock() % 1000, ang, curC.FieldOfView, tostring(curC.CameraType)))
				end
			end))
		end
		local stLive = getPlayerStatsFolder()
		if stLive then
			for _, fn in ipairs({ "MonsterIsNear", "Chasing", "InCutscene", "Fearless", "FovMultiplier" }) do
				local v = stLive:FindFirstChild(fn)
				if v and v:IsA("ValueBase") then
					table.insert(scanConns, v:GetPropertyChangedSignal("Value"):Connect(function()
						if scanLive then
							scanLog(string.format("[%.1f] STAT %s=%s", os.clock() % 1000, fn, tostring(v.Value)))
						end
					end))
				end
			end
		end
		for _, sRoot in ipairs({ Workspace:FindFirstChild("PartForSounds"), SoundService, Workspace.CurrentCamera }) do
			if sRoot then
				table.insert(scanConns, sRoot.ChildAdded:Connect(function(ch)
					if scanLive and ch:IsA("Sound") then
						scanLog(string.format("[%.1f] SOUND[%s]: %s id=%s", os.clock() % 1000, sRoot.Name, ch.Name, ch.SoundId))
					end
				end))
			end
		end

		local chars = Workspace:FindFirstChild("Characters")
		if chars then
			for _, ch in ipairs(chars:GetChildren()) do
				if ch:IsA("Model") and not isRealPlayerCharacter(ch) then hookScanModel(ch) end
			end
			table.insert(scanConns, chars.ChildAdded:Connect(function(ch)
				if not scanLive then return end
				scanLog(string.format("[%.1f] SPAWN_CHAR: %s [%s]%s", os.clock() % 1000, ch.Name, ch.ClassName, scanFmtAttrs(ch)))
				task.delay(0.2, function() if scanLive and ch.Parent and ch:IsA("Model") then hookScanModel(ch) end end)
			end))
		end
		table.insert(scanConns, Workspace.ChildAdded:Connect(function(ch)
			if scanLive and ch:IsA("Model") and not isRealPlayerCharacter(ch) then
				scanLog(string.format("[%.1f] SPAWN_WS: %s [%s]%s", os.clock() % 1000, ch.Name, ch.ClassName, scanFmtAttrs(ch)))
			end
		end))
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			table.insert(scanConns, pg.DescendantAdded:Connect(function(d)
				if not scanLive or d:IsDescendantOf(screenGui) then return end
				if d:IsA("TextLabel") then
					task.defer(function()
						if d.Parent and d.Text ~= "" then
							scanLog(string.format("[%.1f] UI_TXT: %s = %s", os.clock() % 1000, d.Name, string.sub(d.Text, 1, 50)))
						end
					end)
				elseif d:IsA("ImageLabel") then
					local ln = string.lower(d.Name)
					if ln:find("mouse") or ln:find("mmb") or ln:find("parry") or ln:find("eye") or ln:find("glory") then
						scanLog(string.format("[%.1f] UI_IMG: %s img=%s", os.clock() % 1000, d:GetFullName(), d.Image))
					end
				end
			end))
		end
	end))

	addConn(swBtnMin.MouseButton1Click:Connect(function() scanSetCompact(not scanCompact) end))

	addConn(swBtnCopy.MouseButton1Click:Connect(function()
		scanLive = false
		Zoom.setLiveLog(nil)
				scanClearConns()
		scanSetCompact(false)
		scanRefreshBox(true)
		local full = table.concat(scanLogs, "\n")
		local copied = false
		local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		if clip then copied = pcall(clip, full) end
		local saved = false
		if writefile then saved = pcall(writefile, "cs_combat_log.txt", full) end
		swStatus.Text = string.format("Lines: %d | Clip: %s | File: %s",
			#scanLogs, copied and "OK" or "select text", saved and "OK" or "no")
	end))

	addConn(swBtnClose.MouseButton1Click:Connect(function()
		scanLive = false
		Zoom.setLiveLog(nil)
				scanClearConns()
		scanWin.Visible = false
	end))

		local function stopScanner() scanLive = false Zoom.setLiveLog(nil) scanClearConns() end
		return scanWin, scanSetCompact, stopScanner
	end)()

	local cfgWin, refreshConfigList = (function()
	-- === ОТДЕЛЬНОЕ ОКНО СЕТАПОВ (ДИНАМИЧНЫЕ КОНФИГИ ДЛЯ КАЖДОГО ПОЛЬЗОВАТЕЛЯ) ===
	local CFG_DIR = "CsGuiConfigs"
	local AUTOLOAD_FILE = CFG_DIR .. "/_autoload.txt"
	local hasFS = (writefile ~= nil and readfile ~= nil and listfiles ~= nil and isfile ~= nil)

	local function ensureCfgDir()
		if not hasFS then return false end
		if isfolder and makefolder then
			local ok, exists = pcall(isfolder, CFG_DIR)
			if ok and not exists then pcall(makefolder, CFG_DIR) end
		elseif makefolder then
			pcall(makefolder, CFG_DIR)
		end
		return true
	end

	local function sanitizeCfgName(raw)
		if type(raw) ~= "string" then return "" end
		local cleaned = raw:gsub("[^%w%-%_]", "")
		return string.sub(cleaned, 1, 24)
	end

	local function getAutoLoadName()
		if not hasFS then return nil end
		local okE, exists = pcall(isfile, AUTOLOAD_FILE)
		if not (okE and exists) then return nil end
		local okR, data = pcall(readfile, AUTOLOAD_FILE)
		if okR and type(data) == "string" and data ~= "" then
			return sanitizeCfgName(data)
		end
		return nil
	end

	local function serializeCurrentConfig()
		local payload = {
			__lang = CurrentLang,
			uiPositions = State.layoutCapture and State.layoutCapture() or nil,
			data = {},
		}
		for k, v in pairs(Config) do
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

	local function applyLoadedConfig(jsonStr, isAutoLoad, cfgName)
		local okD, decoded = pcall(function() return HttpService:JSONDecode(jsonStr) end)
		if not okD or type(decoded) ~= "table" then return false end

		if type(cfgName) == "string" and cfgName ~= "" then
			State.activeConfigName = cfgName
		end

		if type(decoded.__lang) == "string" and LangData[decoded.__lang] then
			setLanguage(decoded.__lang)
		end

		local data = type(decoded.data) == "table" and decoded.data or decoded
		-- Сначала применяем все поднастройки, и в конце общий espEnabled, чтобы ESP перестроился 1 раз
		local espVal = data.espEnabled
		for k, v in pairs(data) do
			if k ~= "espEnabled" and ControlRegistry[k] then
				local realVal = v
				if type(v) == "table" and v.__key ~= nil then
					realVal = v.__key
				end
				pcall(ControlRegistry[k].Set, realVal)
			end
		end
		if espVal ~= nil and ControlRegistry.espEnabled then
			pcall(ControlRegistry.espEnabled.Set, espVal)
		end
		if type(decoded.uiPositions) == "table" and State.layoutApply then
			-- При автозагрузке на старте: если _layout.json уже есть (свежие позиции с выхода), не затираем его старым конфигом!
			if not (isAutoLoad and State.hasSavedLayoutFile) then
				pcall(State.layoutApply, decoded.uiPositions, true)
			end
		end
		return true
	end

	-- Авто-синхронизация позиций всех плашек в активный/автозагруженный сетап при перетаскивании
	State.syncLayoutToActiveConfig = function(layoutTbl)
		if not hasFS or type(layoutTbl) ~= "table" then return end
		local targetName = State.activeConfigName or getAutoLoadName()
		if not targetName or targetName == "" then return end
		local path = CFG_DIR .. "/" .. targetName .. ".json"
		local okE, ex = pcall(isfile, path)
		if not (okE and ex) then return end
		local okR, raw = pcall(readfile, path)
		if not (okR and type(raw) == "string" and raw ~= "") then return end
		local okD, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
		if not (okD and type(decoded) == "table") then return end
		decoded.uiPositions = layoutTbl
		local okEnc, encoded = pcall(function() return HttpService:JSONEncode(decoded) end)
		if okEnc and encoded then
			pcall(writefile, path, encoded)
		end
	end

	local cfgWin = Instance.new("Frame")
	cfgWin.Name = "ConfigWindow"
	cfgWin.Size = UDim2.fromOffset(330, 290)
	cfgWin.AnchorPoint = Vector2.new(0.5, 0.5)
	cfgWin.Position = UDim2.new(0.5, 190, 0.5, 0)
	cfgWin.BackgroundColor3 = Theme.Main
	cfgWin.BorderSizePixel = 0
	cfgWin.Active = true
	cfgWin.Visible = false
	cfgWin.ZIndex = 125
	cfgWin.Parent = screenGui
	Instance.new("UICorner", cfgWin).CornerRadius = UDim.new(0, 7)
	local cfgWinStroke = Instance.new("UIStroke", cfgWin)
	cfgWinStroke.Color = Color3.fromRGB(55, 55, 65)
	cfgWinStroke.Thickness = 1.2

	local cfgHeader = Instance.new("Frame")
	cfgHeader.Size = UDim2.new(1, -16, 0, 26)
	cfgHeader.Position = UDim2.fromOffset(8, 8)
	cfgHeader.BackgroundTransparency = 1
	cfgHeader.ZIndex = 126
	cfgHeader.Parent = cfgWin

	local cfgTitleLbl = Instance.new("TextLabel")
	cfgTitleLbl.Size = UDim2.new(1, -30, 1, 0)
	cfgTitleLbl.BackgroundTransparency = 1
	cfgTitleLbl.Font = Enum.Font.GothamBold
	cfgTitleLbl.TextSize = 12
	cfgTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	cfgTitleLbl.TextColor3 = Theme.White
	cfgTitleLbl.ZIndex = 126
	cfgTitleLbl.Parent = cfgHeader
	onLangChange(function() cfgTitleLbl.Text = T("cfg_title") end)

	local cfgCloseBtn = Instance.new("TextButton")
	cfgCloseBtn.Size = UDim2.fromOffset(24, 22)
	cfgCloseBtn.Position = UDim2.new(1, -24, 0, 2)
	cfgCloseBtn.BackgroundColor3 = Color3.fromRGB(130, 40, 40)
	cfgCloseBtn.BorderSizePixel = 0
	cfgCloseBtn.Font = Enum.Font.GothamBold
	cfgCloseBtn.TextSize = 11
	cfgCloseBtn.TextColor3 = Theme.White
	cfgCloseBtn.Text = "X"
	cfgCloseBtn.ZIndex = 127
	cfgCloseBtn.Parent = cfgHeader
	Instance.new("UICorner", cfgCloseBtn).CornerRadius = UDim.new(0, 4)

	local cfgInputRow = Instance.new("Frame")
	cfgInputRow.Size = UDim2.new(1, -16, 0, 28)
	cfgInputRow.Position = UDim2.fromOffset(8, 38)
	cfgInputRow.BackgroundTransparency = 1
	cfgInputRow.ZIndex = 126
	cfgInputRow.Parent = cfgWin

	local cfgNameBox = Instance.new("TextBox")
	cfgNameBox.Size = UDim2.new(0.48, -4, 1, 0)
	cfgNameBox.BackgroundColor3 = Theme.Control
	cfgNameBox.BorderSizePixel = 0
	cfgNameBox.Font = Enum.Font.Gotham
	cfgNameBox.TextSize = 12
	cfgNameBox.TextColor3 = Theme.White
	cfgNameBox.PlaceholderColor3 = Theme.Dim
	cfgNameBox.TextXAlignment = Enum.TextXAlignment.Left
	cfgNameBox.ClearTextOnFocus = false
	cfgNameBox.Text = ""
	cfgNameBox.ZIndex = 127
	cfgNameBox.Parent = cfgInputRow
	Instance.new("UICorner", cfgNameBox).CornerRadius = UDim.new(0, 5)
	Instance.new("UIStroke", cfgNameBox).Color = Color3.fromRGB(45, 45, 50)
	local cfgBoxPad = Instance.new("UIPadding", cfgNameBox)
	cfgBoxPad.PaddingLeft = UDim.new(0, 8)
	onLangChange(function() cfgNameBox.PlaceholderText = T("cfg_placeholder") end)

	local cfgSaveBtn = Instance.new("TextButton")
	cfgSaveBtn.Size = UDim2.new(0.28, -4, 1, 0)
	cfgSaveBtn.Position = UDim2.new(0.48, 0, 0, 0)
	cfgSaveBtn.BackgroundColor3 = Color3.fromRGB(40, 130, 75)
	cfgSaveBtn.BorderSizePixel = 0
	cfgSaveBtn.Font = Enum.Font.GothamBold
	cfgSaveBtn.TextSize = 11
	cfgSaveBtn.TextColor3 = Theme.White
	cfgSaveBtn.ZIndex = 127
	cfgSaveBtn.Parent = cfgInputRow
	Instance.new("UICorner", cfgSaveBtn).CornerRadius = UDim.new(0, 5)
	onLangChange(function() cfgSaveBtn.Text = T("cfg_save") end)

	local cfgCopyCurBtn = Instance.new("TextButton")
	cfgCopyCurBtn.Size = UDim2.new(0.24, 0, 1, 0)
	cfgCopyCurBtn.Position = UDim2.new(0.76, 0, 0, 0)
	cfgCopyCurBtn.BackgroundColor3 = Color3.fromRGB(55, 95, 165)
	cfgCopyCurBtn.BorderSizePixel = 0
	cfgCopyCurBtn.Font = Enum.Font.GothamBold
	cfgCopyCurBtn.TextSize = 11
	cfgCopyCurBtn.TextColor3 = Theme.White
	cfgCopyCurBtn.ZIndex = 127
	cfgCopyCurBtn.Parent = cfgInputRow
	Instance.new("UICorner", cfgCopyCurBtn).CornerRadius = UDim.new(0, 5)
	onLangChange(function() cfgCopyCurBtn.Text = T("cfg_copy") end)

	local cfgStatusLbl = Instance.new("TextLabel")
	cfgStatusLbl.Size = UDim2.new(1, -16, 0, 16)
	cfgStatusLbl.Position = UDim2.fromOffset(8, 70)
	cfgStatusLbl.BackgroundTransparency = 1
	cfgStatusLbl.Font = Enum.Font.Gotham
	cfgStatusLbl.TextSize = 11
	cfgStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	cfgStatusLbl.TextColor3 = Color3.fromRGB(165, 210, 255)
	cfgStatusLbl.Text = ""
	cfgStatusLbl.ZIndex = 126
	cfgStatusLbl.Parent = cfgWin

	local cfgListScroll = Instance.new("ScrollingFrame")
	cfgListScroll.Size = UDim2.new(1, -16, 1, -96)
	cfgListScroll.Position = UDim2.fromOffset(8, 88)
	cfgListScroll.BackgroundColor3 = Theme.Child
	cfgListScroll.BorderSizePixel = 0
	cfgListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	cfgListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	cfgListScroll.ScrollBarThickness = 3
	cfgListScroll.ZIndex = 126
	cfgListScroll.Parent = cfgWin
	Instance.new("UICorner", cfgListScroll).CornerRadius = UDim.new(0, 6)
	Instance.new("UIStroke", cfgListScroll).Color = Color3.fromRGB(32, 32, 36)

	local cfgListPad = Instance.new("UIPadding", cfgListScroll)
	cfgListPad.PaddingTop = UDim.new(0, 6)
	cfgListPad.PaddingBottom = UDim.new(0, 6)
	cfgListPad.PaddingLeft = UDim.new(0, 6)
	cfgListPad.PaddingRight = UDim.new(0, 6)

	local cfgListLayout = Instance.new("UIListLayout", cfgListScroll)
	cfgListLayout.Padding = UDim.new(0, 5)
	cfgListLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local function listSavedConfigs()
		local names = {}
		if not ensureCfgDir() then return names end
		local okL, files = pcall(listfiles, CFG_DIR)
		if not okL or type(files) ~= "table" then return names end
		for _, fullPath in ipairs(files) do
			local fname = tostring(fullPath):match("([^/\\]+)$")
			if fname and fname:sub(-5) == ".json" then
				table.insert(names, fname:sub(1, -6))
			end
		end
		table.sort(names)
		return names
	end

	local function refreshConfigList()
		for _, ch in ipairs(cfgListScroll:GetChildren()) do
			if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
		end

		if not hasFS then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 28)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 11
			empty.TextColor3 = Theme.Red
			empty.TextWrapped = true
			empty.Text = T("cfg_nofs")
			empty.ZIndex = 127
			empty.Parent = cfgListScroll
			return
		end

		local names = listSavedConfigs()
		local autoName = getAutoLoadName()

		if #names == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 28)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 11
			empty.TextColor3 = Theme.Dim
			empty.Text = T("cfg_empty")
			empty.ZIndex = 127
			empty.Parent = cfgListScroll
			return
		end

		for idx, cfgName in ipairs(names) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 28)
			row.BackgroundColor3 = Theme.Control
			row.BorderSizePixel = 0
			row.LayoutOrder = idx
			row.ZIndex = 127
			row.Parent = cfgListScroll
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

			local isAuto = (autoName == cfgName)
			local nl = Instance.new("TextLabel")
			nl.Size = UDim2.new(1, -138, 1, 0)
			nl.Position = UDim2.fromOffset(8, 0)
			nl.BackgroundTransparency = 1
			nl.Font = Enum.Font.GothamBold
			nl.TextSize = 11
			nl.TextXAlignment = Enum.TextXAlignment.Left
			nl.TextTruncate = Enum.TextTruncate.AtEnd
			nl.TextColor3 = isAuto and Theme.Amber or Theme.White
			nl.Text = (isAuto and "★ " or "") .. cfgName
			nl.ZIndex = 128
			nl.Parent = row

			local function mkRowBtn(txt, rightOff, w, bg)
				local b = Instance.new("TextButton")
				b.Size = UDim2.fromOffset(w, 22)
				b.Position = UDim2.new(1, -rightOff, 0.5, -11)
				b.BackgroundColor3 = bg
				b.BorderSizePixel = 0
				b.Font = Enum.Font.GothamBold
				b.TextSize = 10
				b.TextColor3 = Theme.White
				b.Text = txt
				b.ZIndex = 128
				b.Parent = row
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
				return b
			end

			local bLoad = mkRowBtn(T("cfg_load"), 130, 58, Color3.fromRGB(45, 100, 175))
			local bAuto = mkRowBtn("★", 68, 24, isAuto and Color3.fromRGB(185, 130, 30) or Color3.fromRGB(45, 45, 52))
			local bDel = mkRowBtn(T("cfg_del"), 40, 36, Color3.fromRGB(130, 40, 40))

			bLoad.MouseButton1Click:Connect(function()
				local path = CFG_DIR .. "/" .. cfgName .. ".json"
				local okR, raw = pcall(readfile, path)
				if okR and applyLoadedConfig(raw, false, cfgName) then
					cfgNameBox.Text = cfgName
					cfgStatusLbl.Text = T("cfg_loaded") .. cfgName
				end
			end)

			bAuto.MouseButton1Click:Connect(function()
				ensureCfgDir()
				if getAutoLoadName() == cfgName then
					if delfile then pcall(delfile, AUTOLOAD_FILE) else pcall(writefile, AUTOLOAD_FILE, "") end
					cfgStatusLbl.Text = T("cfg_auto_off")
				else
					pcall(writefile, AUTOLOAD_FILE, cfgName)
					cfgStatusLbl.Text = T("cfg_auto_on") .. cfgName
				end
				refreshConfigList()
			end)

			bDel.MouseButton1Click:Connect(function()
				local path = CFG_DIR .. "/" .. cfgName .. ".json"
				if delfile then pcall(delfile, path) end
				if getAutoLoadName() == cfgName then
					if delfile then pcall(delfile, AUTOLOAD_FILE) else pcall(writefile, AUTOLOAD_FILE, "") end
				end
				cfgStatusLbl.Text = T("cfg_deleted") .. cfgName
				refreshConfigList()
			end)
		end
	end

	addConn(cfgSaveBtn.MouseButton1Click:Connect(function()
		if not ensureCfgDir() then
			cfgStatusLbl.Text = T("cfg_nofs")
			return
		end
		local name = sanitizeCfgName(cfgNameBox.Text)
		if name == "" then name = "default" end
		local okW = pcall(writefile, CFG_DIR .. "/" .. name .. ".json", serializeCurrentConfig())
		if okW then
			State.activeConfigName = name
			cfgNameBox.Text = name
			cfgStatusLbl.Text = T("cfg_saved") .. name
			refreshConfigList()
		end
	end))

	addConn(cfgCopyCurBtn.MouseButton1Click:Connect(function()
		local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		if clip then
			pcall(clip, serializeCurrentConfig())
			cfgStatusLbl.Text = T("cfg_copied")
		end
	end))

	addConn(cfgCloseBtn.MouseButton1Click:Connect(function()
		cfgWin.Visible = false
	end))

	onLangChange(function()
		if cfgWin.Visible then refreshConfigList() end
	end)

	-- Автозагрузка выбранного сетапа при старте скрипта
	task.defer(function()
		local auto = getAutoLoadName()
		if auto and auto ~= "" then
			local path = CFG_DIR .. "/" .. auto .. ".json"
			local okE, ex = pcall(isfile, path)
			if okE and ex then
				local okR, raw = pcall(readfile, path)
				if okR and raw then
					applyLoadedConfig(raw, true, auto)
					print("[CS GUI v34] Auto-loaded config:", auto)
				end
			end
		end
	end)

		return cfgWin, refreshConfigList
	end)()

	local gUi = UI.MakeGroupbox(miscR, "grp_interface")
	bindControl("menuKey", UI.MakeKeybind(gUi, "opt_menukey", Config.menuKey, function(key) Config.menuKey = key end))
	bindControl("showMobileBtn", UI.MakeCheck(gUi, "opt_mobilebtn", Config.showMobileBtn, function(v)
		Config.showMobileBtn = v
		toggleButton.Visible = v
	end))
	UI.MakeActionButton(gUi, "opt_configs", Color3.fromRGB(50, 125, 95), function()
		cfgWin.Visible = not cfgWin.Visible
		if cfgWin.Visible then refreshConfigList() end
	end)
	UI.MakeActionButton(gUi, "opt_scanner", Color3.fromRGB(45, 95, 165), function()
		scanWin.Visible = not scanWin.Visible
		if scanWin.Visible then scanSetCompact(false) end
	end)
	UI.MakeActionButton(gUi, "opt_resetui", Color3.fromRGB(60, 62, 74), function()
		if State.layoutReset then pcall(State.layoutReset) end
	end)
	UI.MakeActionButton(gUi, "opt_unload", Color3.fromRGB(115, 35, 35), function()
		stopScanner()
		if _G.__CsGuiCleanup then pcall(_G.__CsGuiCleanup) end
	end)
	end
	_run()
end

-- === НАПОЛНЕНИЕ ВКЛАДКИ GUIDE (ИНСТРУКЦИИ) ===
do
	local function _run()
	local selectedTopicIdx = 1
	local topicBtns = {}

	local guideCard = Instance.new("Frame")
	guideCard.Size = UDim2.new(1, 0, 0, 0)
	guideCard.AutomaticSize = Enum.AutomaticSize.Y
	guideCard.BackgroundColor3 = Theme.Child
	guideCard.BorderSizePixel = 0
	guideCard.Parent = guideR
	Instance.new("UICorner", guideCard).CornerRadius = UDim.new(0, 6)
	Instance.new("UIStroke", guideCard).Color = Color3.fromRGB(32, 32, 32)

	local gcPad = Instance.new("UIPadding", guideCard)
	gcPad.PaddingTop = UDim.new(0, 12)
	gcPad.PaddingBottom = UDim.new(0, 12)
	gcPad.PaddingLeft = UDim.new(0, 12)
	gcPad.PaddingRight = UDim.new(0, 12)

	local gcList = Instance.new("UIListLayout", guideCard)
	gcList.Padding = UDim.new(0, 8)
	gcList.SortOrder = Enum.SortOrder.LayoutOrder

	local guideTitleLbl = Instance.new("TextLabel")
	guideTitleLbl.Size = UDim2.new(1, 0, 0, 0)
	guideTitleLbl.AutomaticSize = Enum.AutomaticSize.Y
	guideTitleLbl.BackgroundTransparency = 1
	guideTitleLbl.Font = Enum.Font.GothamBold
	guideTitleLbl.TextSize = 13
	guideTitleLbl.TextWrapped = true
	guideTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	guideTitleLbl.TextColor3 = Theme.White
	guideTitleLbl.LayoutOrder = 1
	guideTitleLbl.Parent = guideCard

	local guideSep = Instance.new("Frame")
	guideSep.Size = UDim2.new(1, 0, 0, 1)
	guideSep.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
	guideSep.BorderSizePixel = 0
	guideSep.LayoutOrder = 2
	guideSep.Parent = guideCard

	local guideBodyLbl = Instance.new("TextLabel")
	guideBodyLbl.Size = UDim2.new(1, 0, 0, 0)
	guideBodyLbl.AutomaticSize = Enum.AutomaticSize.Y
	guideBodyLbl.BackgroundTransparency = 1
	guideBodyLbl.Font = Enum.Font.Gotham
	guideBodyLbl.TextSize = 12
	guideBodyLbl.LineHeight = 1.3
	guideBodyLbl.TextWrapped = true
	guideBodyLbl.TextXAlignment = Enum.TextXAlignment.Left
	guideBodyLbl.TextColor3 = Color3.fromRGB(220, 220, 225)
	guideBodyLbl.LayoutOrder = 3
	guideBodyLbl.Parent = guideCard

	local function refreshGuideView()
		local topic = GuideTopics[selectedTopicIdx] or GuideTopics[1]
		guideTitleLbl.Text = topic.title[CurrentLang] or topic.title.en or topic.title.ru
		guideBodyLbl.Text = topic.body[CurrentLang] or topic.body.en or topic.body.ru

		for i, info in ipairs(topicBtns) do
			local active = (i == selectedTopicIdx)
			info.btn.BackgroundColor3 = active and Color3.fromRGB(34, 34, 40) or Theme.Child
			info.lbl.TextColor3 = active and Theme.White or Theme.Dim
			info.lbl.Text = GuideTopics[i].title[CurrentLang] or GuideTopics[i].title.en or GuideTopics[i].title.ru
			info.stroke.Color = active and Color3.fromRGB(80, 80, 95) or Color3.fromRGB(30, 30, 30)
		end
	end

	for i, _ in ipairs(GuideTopics) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 32)
		b.BackgroundColor3 = Theme.Child
		b.BorderSizePixel = 0
		b.AutoButtonColor = false
		b.Text = ""
		b.Parent = guideL
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		local st = Instance.new("UIStroke", b)
		st.Color = Color3.fromRGB(30, 30, 30)
		st.Thickness = 1

		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -14, 1, 0)
		l.Position = UDim2.fromOffset(8, 0)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamMedium
		l.TextSize = 11
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Theme.Dim
		l.Parent = b

		addConn(b.MouseButton1Click:Connect(function()
			selectedTopicIdx = i
			refreshGuideView()
		end))
		topicBtns[i] = { btn = b, lbl = l, stroke = st }
	end

	onLangChange(refreshGuideView)
	end
	_run()
end

-- === ВКЛАДКА CREDITS ===
do
	local function _run()
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.Child
	card.BorderSizePixel = 0
	card.Parent = creditsPage

	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
	Instance.new("UIStroke", card).Color = Color3.fromRGB(30, 30, 30)

	local cardPad = Instance.new("UIPadding", card)
	cardPad.PaddingTop = UDim.new(0, 14)
	cardPad.PaddingBottom = UDim.new(0, 14)
	cardPad.PaddingLeft = UDim.new(0, 14)
	cardPad.PaddingRight = UDim.new(0, 14)

	local cardLayout = Instance.new("UIListLayout", card)
	cardLayout.Padding = UDim.new(0, 10)
	cardLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local function makeMetaBadge(langKey, valueText, order)
		local badge = Instance.new("Frame")
		badge.Size = UDim2.new(1, 0, 0, 36)
		badge.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
		badge.BorderSizePixel = 0
		badge.LayoutOrder = order
		badge.Parent = card
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 7)
		Instance.new("UIStroke", badge).Color = Color3.fromRGB(38, 38, 38)

		local keyLbl = Instance.new("TextLabel")
		keyLbl.Size = UDim2.new(0.5, -14, 1, 0)
		keyLbl.Position = UDim2.fromOffset(12, 0)
		keyLbl.BackgroundTransparency = 1
		keyLbl.Font = Enum.Font.GothamMedium
		keyLbl.TextSize = 12
		keyLbl.TextColor3 = Theme.Dim
		keyLbl.TextXAlignment = Enum.TextXAlignment.Left
		keyLbl.Parent = badge
		onLangChange(function() keyLbl.Text = T(langKey) end)

		local valLbl = Instance.new("TextLabel")
		valLbl.Size = UDim2.new(0.5, -14, 1, 0)
		valLbl.Position = UDim2.new(0.5, 2, 0, 0)
		valLbl.BackgroundTransparency = 1
		valLbl.Font = Enum.Font.GothamBold
		valLbl.TextSize = 13
		valLbl.TextColor3 = Theme.White
		valLbl.TextXAlignment = Enum.TextXAlignment.Right
		valLbl.Text = valueText
		valLbl.Parent = badge
	end

	makeMetaBadge("cred_for", "9icon & @buaag", 1)
	makeMetaBadge("cred_by", "9icon & @buaag", 2)

	local sep = Instance.new("Frame")
	sep.Size = UDim2.new(1, 0, 0, 1)
	sep.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	sep.BorderSizePixel = 0
	sep.LayoutOrder = 3
	sep.Parent = card

	for i, key in ipairs({ "cred_l1", "cred_l2", "cred_l3", "cred_l4", "cred_l5" }) do
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 0)
		lbl.AutomaticSize = Enum.AutomaticSize.Y
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.LineHeight = 1.25
		lbl.TextWrapped = true
		lbl.TextColor3 = Color3.fromRGB(225, 225, 225)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.LayoutOrder = 3 + i
		lbl.Parent = card
		onLangChange(function() lbl.Text = T(key) end)
	end

	local sep2 = Instance.new("Frame")
	sep2.Size = UDim2.new(1, 0, 0, 1)
	sep2.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	sep2.BorderSizePixel = 0
	sep2.LayoutOrder = 9
	sep2.Parent = card

	local contactBtn = Instance.new("TextButton")
	contactBtn.Size = UDim2.new(1, 0, 0, 38)
	contactBtn.BackgroundColor3 = Color3.fromRGB(24, 34, 48)
	contactBtn.BorderSizePixel = 0
	contactBtn.AutoButtonColor = false
	contactBtn.Text = ""
	contactBtn.LayoutOrder = 10
	contactBtn.Parent = card
	Instance.new("UICorner", contactBtn).CornerRadius = UDim.new(0, 7)
	local contactStroke = Instance.new("UIStroke", contactBtn)
	contactStroke.Color = Color3.fromRGB(58, 125, 200)
	contactStroke.Thickness = 1

	local contactLeft = Instance.new("TextLabel")
	contactLeft.Size = UDim2.new(0.62, -12, 1, 0)
	contactLeft.Position = UDim2.fromOffset(12, 0)
	contactLeft.BackgroundTransparency = 1
	contactLeft.Font = Enum.Font.GothamMedium
	contactLeft.TextSize = 11
	contactLeft.TextColor3 = Color3.fromRGB(185, 215, 250)
	contactLeft.TextXAlignment = Enum.TextXAlignment.Left
	contactLeft.TextTruncate = Enum.TextTruncate.AtEnd
	contactLeft.Parent = contactBtn

	local contactRight = Instance.new("TextLabel")
	contactRight.Size = UDim2.new(0.38, -12, 1, 0)
	contactRight.Position = UDim2.new(0.62, 0, 0, 0)
	contactRight.BackgroundTransparency = 1
	contactRight.Font = Enum.Font.GothamBold
	contactRight.TextSize = 12
	contactRight.TextColor3 = Theme.White
	contactRight.TextXAlignment = Enum.TextXAlignment.Right
	contactRight.Text = "✈ " .. CONTACT_HANDLE
	contactRight.Parent = contactBtn

	local contactCopiedTick = 0
	local function refreshContactBtn()
		contactLeft.Text = T("cred_contact_hint") .. " (" .. CONTACT_PLATFORM .. ")"
		contactRight.Text = "✈ " .. CONTACT_HANDLE
		contactBtn.BackgroundColor3 = Color3.fromRGB(24, 34, 48)
		contactStroke.Color = Color3.fromRGB(58, 125, 200)
	end
	onLangChange(refreshContactBtn)

	addConn(contactBtn.MouseButton1Click:Connect(function()
		local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		if clip then pcall(clip, CONTACT_URL) end
		contactCopiedTick = contactCopiedTick + 1
		local myTick = contactCopiedTick
		contactBtn.BackgroundColor3 = Color3.fromRGB(26, 62, 42)
		contactStroke.Color = Theme.Green
		contactLeft.Text = T("cred_copied") .. CONTACT_URL
		contactRight.Text = "✓"
		task.delay(2.2, function()
			if contactCopiedTick == myTick and contactBtn.Parent then
				refreshContactBtn()
			end
		end)
	end))
	end
	_run()
end

-- === ПЕРЕКЛЮЧЕНИЕ ВКЛАДОК ===
do
	local function _run()
	local current = "Visuals"
	local allBtns = { Visuals = Nav.visualsBtn, Combat = Nav.combatBtn, Misc = Nav.miscBtn, Guide = Nav.guideBtn, Credits = Nav.creditsBtn }
	local allPages = { Visuals = visualsPage, Combat = combatPage, Misc = miscPage, Guide = guidePage, Credits = creditsPage }

	local function SetTab(name, instant)
		current = name
		if State.activePopupClose then State.activePopupClose() end

		for n, b in pairs(allBtns) do
			b:FindFirstChild("Label").TextColor3 = (n == name) and Theme.White or Theme.Dim
		end

		local target = Nav.BarTarget(Nav.tabOrder[name] or 1)
		if instant then
			Nav.activeBar.Position = target
		else
			Tween:Create(Nav.activeBar, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = target }):Play()
		end

		for n, p in pairs(allPages) do
			p.Visible = (n == name)
		end
	end

	for name, btn in pairs(allBtns) do
		addConn(btn.MouseButton1Click:Connect(function() SetTab(name) end))
		addConn(btn.MouseEnter:Connect(function()
			if current ~= name then btn:FindFirstChild("Label").TextColor3 = Theme.White end
		end))
		addConn(btn.MouseLeave:Connect(function()
			if current ~= name then btn:FindFirstChild("Label").TextColor3 = Theme.Dim end
		end))
	end

	SetTab("Visuals", true)
	end
	_run()
end

-- === ГОРЯЧИЕ КЛАВИШИ И ПЕРЕТАСКИВАНИЕ ===
addConn(UIS.InputBegan:Connect(function(input, gameProcessed)
	if State.waitingKeybind then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if Config.menuKey and input.KeyCode == Config.menuKey then
			if not gameProcessed or State.isOpen then
				setMenuOpen(not State.isOpen)
			end
		elseif Config.autoSuper and Config.superManualKey and input.KeyCode == Config.superManualKey then
			if not gameProcessed and SuperTriggerModes[Config.superModeIdx] == "ManualKey" then
				pressMiddleMouseBurst()
			end
		end
	end
end))

do
	local function _initDragAndLayout()
		local LAYOUT_DIR = "CsGuiConfigs"
		local LAYOUT_FILE = LAYOUT_DIR .. "/_layout.json"
		local canFS = (writefile ~= nil and readfile ~= nil and isfile ~= nil)

		local embeddedScanWin = screenGui:FindFirstChild("EmbeddedScanner")
		local cfgWinObj = screenGui:FindFirstChild("ConfigWindow")

		local managedFrames = {
			toggleButton = toggleButton,
			main = main,
			tabletFrame = tabletFrame,
			limbFrame = limbFrame,
			scanner = embeddedScanWin,
			configs = cfgWinObj,
		}

		local defaultPositions = {}
		for key, obj in pairs(managedFrames) do
			if obj then defaultPositions[key] = obj.Position end
		end

		local function clampPosToViewport(obj, p)
			local curCam = Workspace.CurrentCamera
			local vs = curCam and curCam.ViewportSize or Vector2.new(1280, 720)
			local px = p.X.Scale * vs.X + p.X.Offset
			local py = p.Y.Scale * vs.Y + p.Y.Offset
			local margin = 2
			local cpx = math.clamp(px, margin, math.max(margin, vs.X - margin))
			local cpy = math.clamp(py, margin, math.max(margin, vs.Y - margin))
			return UDim2.new(p.X.Scale, math.floor(cpx - p.X.Scale * vs.X + 0.5), p.Y.Scale, math.floor(cpy - p.Y.Scale * vs.Y + 0.5))
		end

		local function captureLayout()
			local out = {}
			for key, obj in pairs(managedFrames) do
				if obj and obj.Parent then
					local p = obj.Position
					out[key] = { xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset }
				end
			end
			return out
		end

		local function saveLayout(skipConfigSync)
			if not canFS then return end
			if isfolder and makefolder then
				local okF, ex = pcall(isfolder, LAYOUT_DIR)
				if okF and not ex then pcall(makefolder, LAYOUT_DIR) end
			elseif makefolder then
				pcall(makefolder, LAYOUT_DIR)
			end
			local snap = captureLayout()
			local okE, encoded = pcall(function() return HttpService:JSONEncode(snap) end)
			if okE and encoded then
				pcall(writefile, LAYOUT_FILE, encoded)
				State.hasSavedLayoutFile = true
			end
			if not skipConfigSync and State.syncLayoutToActiveConfig then
				pcall(State.syncLayoutToActiveConfig, snap)
			end
		end

		local function applyLayout(tbl, alsoPersist)
			if type(tbl) ~= "table" then return end
			for key, obj in pairs(managedFrames) do
				local d = tbl[key]
				if obj and obj.Parent and type(d) == "table"
					and type(d.xs) == "number" and type(d.xo) == "number"
					and type(d.ys) == "number" and type(d.yo) == "number" then
					obj.Position = clampPosToViewport(obj, UDim2.new(d.xs, d.xo, d.ys, d.yo))
				end
			end
			if alsoPersist then saveLayout(true) end
		end

		local function loadLayout()
			if not canFS then return end
			local okE, ex = pcall(isfile, LAYOUT_FILE)
			if not (okE and ex) then return end
			local okR, raw = pcall(readfile, LAYOUT_FILE)
			if not (okR and type(raw) == "string" and raw ~= "") then return end
			local okD, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
			if okD and type(decoded) == "table" then
				State.hasSavedLayoutFile = true
				applyLayout(decoded, false)
			end
		end

		local function resetLayout()
			for key, pos in pairs(defaultPositions) do
				local obj = managedFrames[key]
				if obj and obj.Parent then obj.Position = pos end
			end
			saveLayout()
		end

		State.layoutCapture = captureLayout
		State.layoutApply = applyLayout
		State.layoutSave = saveLayout
		State.layoutReset = resetLayout

		local function makeDraggable(guiObj, onClickIfNotDragged)
			local dragging = false
			local activeInput = nil
			local dragStart = nil
			local startPos = nil
			local moved = false

			addConn(guiObj.InputBegan:Connect(function(input)
				if State.sliderDragging then return end
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					activeInput = input
					dragStart = input.Position
					startPos = guiObj.Position
					moved = false
				end
			end))

			addConn(UIS.InputChanged:Connect(function(input)
				if not dragging or State.sliderDragging then return end
				local isSameTouch = (activeInput and activeInput.UserInputType == Enum.UserInputType.Touch and input == activeInput)
				local isMouseMove = (activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
				if isSameTouch or isMouseMove then
					local delta = input.Position - dragStart
					if delta.Magnitude > 8 then moved = true end
					if moved then
						guiObj.Position = UDim2.new(
							startPos.X.Scale, startPos.X.Offset + delta.X,
							startPos.Y.Scale, startPos.Y.Offset + delta.Y
						)
					end
				end
			end))

			addConn(UIS.InputEnded:Connect(function(input)
				if dragging and input == activeInput then
					dragging = false
					activeInput = nil
					if moved then
						saveLayout()
					elseif onClickIfNotDragged then
						onClickIfNotDragged()
					end
				end
			end))
		end

		makeDraggable(toggleButton, function() setMenuOpen(not State.isOpen) end)
		makeDraggable(main, nil)
		makeDraggable(tabletFrame, nil)
		makeDraggable(limbFrame, nil)
		if embeddedScanWin then makeDraggable(embeddedScanWin, nil) end
		if cfgWinObj then makeDraggable(cfgWinObj, nil) end

		loadLayout()
	end
	_initDragAndLayout()
end

-- === ПОЛНАЯ ОЧИСТКА ===
_G.__CsGuiCleanup = function()
	State.unloaded = true
	Config.autoCollectScrap = false
	Config.autoFarmScrap = false
	Config.autoParry = false
	Config.autoSuper = false
	setMenuOpen(false)

	ESP.scrap.clear()
	ESP.items.clear()
	ESP.skillTower.clear()
	ESP.killer.clear()
	ESP.trader.clear()
	ESP.shop.clear()
	for _, ak in ipairs({ "shopAnchorPart", "skillTowerAnchor", "killerAnchor", "traderAnchor" }) do
		if State[ak] and State[ak].Parent then
			pcall(function() State[ak]:Destroy() end)
			State[ak] = nil
		end
	end
	ESP.bandits.clear()
	ESP.mimics.clear()
	ESP.rare.clear()

	setFullbright(false)
	setNoFog(false)
	if State.layoutSave then pcall(State.layoutSave) end
	Zoom.cleanup()
	Extras.cleanup()
	_G.__CsNamecallActive = nil
	setInfStamina(false)

	restoreHoldTime()

	for _, conn in ipairs(State.connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(State.connections)

	if screenGui and screenGui.Parent then screenGui:Destroy() end
end

print("[CS GUI v34] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
