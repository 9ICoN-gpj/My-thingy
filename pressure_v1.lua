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
	_G.__CsRtdFnHandler = nil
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

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

local GUI_NAME = "CsRtdPublicHud"
local PUBLIC_DIR = "CsRtdPublic"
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

local Events = ReplicatedStorage:FindFirstChild("Events") or ReplicatedStorage:WaitForChild("Events", 15)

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
		tab_combat = "Бой и Абилки",
		tab_lobby = "Лобби и Ящики",
		tab_scanner = "Сканер и Spy",
		tab_settings = "Настройки",
		tab_credits = "Авторы",

		sec_wave_spawner = "Сетап спавна по волнам (Авто-фарм)",
		sec_abilities = "Умные авто-абилки юнитов и босса",
		sec_tower_hp = "Точное HP башен и Anti-AFK",
		sec_notes = "Секретные ноты (Лобби)",
		sec_crates = "Анимация ящиков",
		sec_upgrades = "Авто-улучшение юнитов и рун",
		sec_merchant = "Торговец (Авто-покупка по выбору)",
		sec_skilltree = "Древо навыков (Авто-вложение SP)",
		sec_achiev = "Достижения",
		sec_scan_ctrl = "TD Сканер и Remote Spy",
		sec_spy_filters = "Фильтры LIVE-записи",
		sec_appearance = "Внешний вид и язык",
		sec_configs = "Сетапы (Конфиги)",
		sec_tools = "Консоль и Выход",

		opt_wave_enable = "Включить умный авто-спавн по квотам",
		opt_wave_reserve = "Резервировать энергию под квоту (ждать КД големов)",
		opt_wave_no_native = "Отключать игровой авто-спавн (чтобы не тратил энергию)",
		opt_wave_slot = "Слот %d • Квота/волну (0=Выкл, 16=∞ Добив)",
		opt_wave_boss = "Босс • Квота/волну (0=Выкл, 16=∞ Добив)",
		opt_wave_custom = "Своё правило по именам (пусто = по слотам выше)",
		opt_wave_custom_ph = "Напр: RockGolem=2, Archer=2, Mummy=*",
		opt_wave_check = "Показать текущие слоты, цены и план волны",
		opt_skip_victory = "Мгновенный пропуск конца матча + Авто-Retry (обычный + Endless)",
		opt_auto_abilities = "Включить авто-абилки",
		opt_smart_heal = "Умный хил (ждать раненых союзников в радиусе)",
		opt_heal_pct = "Порог HP для умного хила (%)",
		opt_status_stacks = "Мин. стаков статуса для абилок (Cursed Gaze и др.)",
		opt_auto_offense = "Умные атакующие и бафф-абилки (авто-дальность + стаки)",
		opt_exact_tower_hp = "Точное числовое HP над башнями (цифрами)",
		opt_anti_afk = "Anti-AFK (защита от кика за 20 мин)",

		opt_collect_notes = "Собрать все 10 музыкальных нот (1 клик)",
		opt_crate_skip_anim = "Скрывать анимацию открытия ящиков (показ дропа в уведомлении)",
		opt_upg_skip_cutscene = "Пропуск катсцены улучшения (без UpgradeScene)",
		opt_upg_equipped_only = "Улучшать только экипированных юнитов и босса",
		opt_upg_now = "Улучшить всех готовых юнитов сейчас",
		opt_upg_key = "Клавиша быстрого улучшения юнитов",
		opt_upg_auto = "Авто-улучшение юнитов в лобби (и после ящиков)",
		opt_upg_runes_eq = "Улучшать только экипированные руны",
		opt_upg_runes_now = "Улучшить все готовые руны сейчас",
		opt_upg_runes_key = "Клавиша быстрого улучшения рун",
		opt_upg_runes_auto = "Авто-улучшение рун в лобби (и после ящиков)",
		opt_merch_items = "Что покупать у Торговца (точный выбор)",
		opt_merch_mingold = "Не тратить ниже запаса золота",
		opt_merch_buy_now = "Купить выбранное у Торговца сейчас",
		opt_merch_auto = "Авто-покупка у Торговца (в лобби и при рестоке)",
		opt_skill_target = "Основной навык для авто-прокачки",
		opt_skill_backup = "Запасной навык (когда основной макс.)",
		opt_skill_remember = "Автоматически запоминать последний прокачанный навык",
		opt_skill_now = "Вложить SP в выбранный навык сейчас",
		opt_skill_auto = "Авто-вложение SP при появлении очков",
		opt_claim_achiev = "Забрать все готовые достижения",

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
		wind_loaded = "Reverse TD v2.6 загружен! Меню: ",
		scan_copied = "Лог скопирован и сохранён в workspace/rtd_diag.txt",
		scan_cleared = "Лог очищен.",
		notes_not_lobby = "Зайди в лобби, чтобы собрать 10 нот.",
		notes_done = "Сбор нот завершён! Обработано: ",
		achiev_done = "Проверены достижения. Забрано: ",
		upg_done = "Улучшение завершено. Прокачано: ",
		upg_none = "Нет юнитов, готовых к улучшению (или не хватает золота).",
		upg_upgraded = "Улучшено: ",
		rune_done = "Улучшение рун завершено. Прокачано: ",
		rune_none = "Нет рун, готовых к улучшению (или не хватает золота).",
		merch_bought = "Куплено у Торговца: ",
		merch_none = "У Торговца нет выбранных товаров в наличии (или не хватает золота).",
		merch_empty = "Сначала выбери нужные товары в списке Торговца.",
		skill_done = "Навык прокачан! Вложено SP: ",
		skill_none = "Нет доступных SP или навык уже максимальный.",
		skill_rem_msg = "Запомнен целевой навык: ",

		cred_by = "Разработчик",
		cred_l1 = "Скрипт и TD-сканер для Reverse Tower Defense от 9icon.",
		cred_l2 = "Сетапы спавна по волнам, умные авто-абилки, точное HP башен, авто-улучшения, Торговец и Remote Spy.",
		cred_copy_tg = "Скопировать Telegram (@mi_sonik)",
		cred_copied = "Скопировано: ",
	},
	en = {
		tab_combat = "Combat & Abilities",
		tab_lobby = "Lobby & Crates",
		tab_scanner = "Scanner & Spy",
		tab_settings = "Settings",
		tab_credits = "Credits",

		sec_wave_spawner = "Wave Spawn Presets (Auto-Farm)",
		sec_abilities = "Smart Unit & Boss Auto-Abilities",
		sec_tower_hp = "Exact Tower HP & Anti-AFK",
		sec_notes = "Secret Music Notes (Lobby)",
		sec_crates = "Crate Animation",
		sec_upgrades = "Auto-Upgrade Units & Runes",
		sec_merchant = "Merchant Auto-Buy (Exact Filter)",
		sec_skilltree = "Skill Tree Auto-Upgrade (SP)",
		sec_achiev = "Achievements",
		sec_scan_ctrl = "TD Scanner & Remote Spy",
		sec_spy_filters = "LIVE Recording Filters",
		sec_appearance = "Appearance & Language",
		sec_configs = "Configs (Setups)",
		sec_tools = "Console & Exit",

		opt_wave_enable = "Enable Smart Quota Wave Spawner",
		opt_wave_reserve = "Reserve Energy for Quota Units (Wait for Long CDs)",
		opt_wave_no_native = "Disable Game Auto-Spawn (Prevent Energy Waste)",
		opt_wave_slot = "Slot %d • Quota/Wave (0=Off, 16=∞ Fill)",
		opt_wave_boss = "Boss • Quota/Wave (0=Off, 16=∞ Fill)",
		opt_wave_custom = "Custom Name Rules (Blank = Use Slot Sliders)",
		opt_wave_custom_ph = "Ex: RockGolem=2, Archer=2, Mummy=*",
		opt_wave_check = "Show Current Slots, Costs & Wave Plan",
		opt_skip_victory = "Instant Skip End Screen + Auto-Retry (Normal + Endless)",
		opt_auto_abilities = "Enable Auto-Abilities",
		opt_smart_heal = "Smart Heal (Wait for Wounded Allies in Radius)",
		opt_heal_pct = "HP Threshold for Smart Heal (%)",
		opt_status_stacks = "Min Status Stacks for Abilities (Cursed Gaze, etc.)",
		opt_auto_offense = "Smart Offense & Buff Abilities (Auto-Range + Stacks)",
		opt_exact_tower_hp = "Exact Numeric HP Above Towers",
		opt_anti_afk = "Anti-AFK (Prevent 20m Idle Kick)",

		opt_collect_notes = "Collect All 10 Music Notes (1 Click)",
		opt_crate_skip_anim = "Hide Crate Opening Animation (Show Drop Notification)",
		opt_upg_skip_cutscene = "Skip Upgrade Cutscene (No UpgradeScene)",
		opt_upg_equipped_only = "Only Upgrade Equipped Units & Boss",
		opt_upg_now = "Upgrade All Ready Units Now",
		opt_upg_key = "Hotkey: Upgrade Ready Units",
		opt_upg_auto = "Auto-Upgrade Units in Lobby (and After Crates)",
		opt_upg_runes_eq = "Only Upgrade Equipped Runes",
		opt_upg_runes_now = "Upgrade All Ready Runes Now",
		opt_upg_runes_key = "Hotkey: Upgrade Ready Runes",
		opt_upg_runes_auto = "Auto-Upgrade Runes in Lobby (and After Crates)",
		opt_merch_items = "Merchant Buy List (Exact Items)",
		opt_merch_mingold = "Minimum Gold Reserve to Keep",
		opt_merch_buy_now = "Buy Selected Merchant Offers Now",
		opt_merch_auto = "Auto-Buy Merchant Offers (Lobby & Restock)",
		opt_skill_target = "Primary Target Skill",
		opt_skill_backup = "Backup Skill (Once Primary is Maxed)",
		opt_skill_remember = "Auto-Remember Last Manually Upgraded Skill",
		opt_skill_now = "Spend SP on Target Skill Now",
		opt_skill_auto = "Auto-Spend SP Whenever Available",
		opt_claim_achiev = "Claim All Ready Achievements",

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
		wind_loaded = "Reverse TD v2.6 loaded! Menu: ",
		scan_copied = "Log copied & saved to workspace/rtd_diag.txt",
		scan_cleared = "Log cleared.",
		notes_not_lobby = "Enter the lobby to collect all 10 notes.",
		notes_done = "Music notes sweep finished! Touched: ",
		achiev_done = "Checked achievements. Claimed: ",
		upg_done = "Unit upgrade sweep finished. Upgraded: ",
		upg_none = "No units ready to upgrade (or not enough gold).",
		upg_upgraded = "Upgraded: ",
		rune_done = "Rune upgrade finished. Upgraded: ",
		rune_none = "No runes ready to upgrade (or not enough gold).",
		merch_bought = "Bought from Merchant: ",
		merch_none = "No selected Merchant items in stock (or not enough gold).",
		merch_empty = "Select at least one item in Merchant Buy List first.",
		skill_done = "Skill upgraded! SP spent: ",
		skill_none = "No SP available or skill already maxed.",
		skill_rem_msg = "Remembered target skill: ",

		cred_by = "Developer",
		cred_l1 = "Script & TD Remote Spy for Reverse Tower Defense by 9icon.",
		cred_l2 = "Wave spawn presets, smart auto-abilities, exact tower HP, auto-upgrades, Merchant & Remote Spy.",
		cred_copy_tg = "Copy Telegram (@mi_sonik)",
		cred_copied = "Copied: ",
	},
	uk = {
		tab_combat = "Бій і Здібності",
		tab_lobby = "Лобі та Ящики",
		tab_scanner = "Сканер і Spy",
		tab_settings = "Налаштування",
		tab_credits = "Автори",

		sec_wave_spawner = "Сетап спавну по хвилях (Авто-фарм)",
		sec_abilities = "Розумні авто-здібності юнітів і боса",
		sec_tower_hp = "Точне HP веж і Anti-AFK",
		sec_notes = "Секретні ноти (Лобі)",
		sec_crates = "Анімація ящиків",
		sec_upgrades = "Авто-покращення юнітів і рун",
		sec_merchant = "Торговець (Авто-покупка за вибором)",
		sec_skilltree = "Дерево навичок (Авто-вкладення SP)",
		sec_achiev = "Досягнення",
		sec_scan_ctrl = "TD Сканер і Remote Spy",
		sec_spy_filters = "Фільтри LIVE-запису",
		sec_appearance = "Вигляд і мова",
		sec_configs = "Сетапи (Конфіги)",
		sec_tools = "Консоль і Вихід",

		opt_wave_enable = "Увімкнути розумний авто-спавн за квотами",
		opt_wave_reserve = "Резервувати енергію під квоту (чекати КД големів)",
		opt_wave_no_native = "Вимикати ігровий авто-спавн (щоб не витрачав енергію)",
		opt_wave_slot = "Слот %d • Квота/хвилю (0=Вимк, 16=∞ Добів)",
		opt_wave_boss = "Бос • Квота/хвилю (0=Вимк, 16=∞ Добів)",
		opt_wave_custom = "Своє правило за іменами (пусто = за слотами вище)",
		opt_wave_custom_ph = "Напр: RockGolem=2, Archer=2, Mummy=*",
		opt_wave_check = "Показати поточні слоти, ціни та план хвилі",
		opt_skip_victory = "Миттєвий пропуск кінця матчу + Авто-Retry (звичайний + Endless)",
		opt_auto_abilities = "Увімкнути авто-здібності",
		opt_smart_heal = "Розумний хіл (чекати поранених союзників у радіусі)",
		opt_heal_pct = "Поріг HP для розумного хілу (%)",
		opt_status_stacks = "Мін. стаків статусу для здібностей (Cursed Gaze тощо)",
		opt_auto_offense = "Розумні атакувальні та баф-здібності (авто-дальність + стаки)",
		opt_exact_tower_hp = "Точне числове HP над вежами (цифрами)",
		opt_anti_afk = "Anti-AFK (захист від кіку за 20 хв)",

		opt_collect_notes = "Зібрати всі 10 музичних нот (1 клік)",
		opt_crate_skip_anim = "Ховати анімацію відкриття ящиків (показ дропу в сповіщенні)",
		opt_upg_skip_cutscene = "Пропуск катсцени покращення (без UpgradeScene)",
		opt_upg_equipped_only = "Покращувати лише екіпірованих юнітів і боса",
		opt_upg_now = "Покращити всіх готових юнітів зараз",
		opt_upg_key = "Клавіша швидкого покращення юнітів",
		opt_upg_auto = "Авто-покращення юнітів у лобі (і після ящиків)",
		opt_upg_runes_eq = "Покращувати лише екіпіровані руни",
		opt_upg_runes_now = "Покращити всі готові руни зараз",
		opt_upg_runes_key = "Клавіша швидкого покращення рун",
		opt_upg_runes_auto = "Авто-покращення рун у лобі (і після ящиків)",
		opt_merch_items = "Що купувати у Торговця (точний вибір)",
		opt_merch_mingold = "Не витрачати нижче запасу золота",
		opt_merch_buy_now = "Купити обране у Торговця зараз",
		opt_merch_auto = "Авто-покупка у Торговця (в лобі та при рестоку)",
		opt_skill_target = "Основна навичка для авто-прокачки",
		opt_skill_backup = "Запасна навичка (коли основна макс.)",
		opt_skill_remember = "Автоматично запам'ятовувати останню прокачану навичку",
		opt_skill_now = "Вкласти SP в обрану навичку зараз",
		opt_skill_auto = "Авто-вкладення SP при появі очок",
		opt_claim_achiev = "Забрати всі готові досягнення",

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
		wind_loaded = "Reverse TD v2.6 завантажено! Меню: ",
		scan_copied = "Лог скопійовано й збережено у workspace/rtd_diag.txt",
		scan_cleared = "Лог очищено.",
		notes_not_lobby = "Зайди в лобі, щоб зібрати 10 нот.",
		notes_done = "Збір нот завершено! Оброблено: ",
		achiev_done = "Перевірено досягнення. Забрано: ",
		upg_done = "Покращення завершено. Прокачано: ",
		upg_none = "Немає юнітів, готових до покращення (або замало золота).",
		upg_upgraded = "Покращено: ",
		rune_done = "Покращення рун завершено. Прокачано: ",
		rune_none = "Немає рун, готових до покращення (або замало золота).",
		merch_bought = "Куплено у Торговця: ",
		merch_none = "У Торговця немає обраних товарів у наявності (або замало золота).",
		merch_empty = "Спочатку обери потрібні товари у списку Торговця.",
		skill_done = "Навичку прокачано! Вкладено SP: ",
		skill_none = "Немає доступних SP або навичка вже максимальна.",
		skill_rem_msg = "Запам'ятано цільову навичку: ",

		cred_by = "Розробник",
		cred_l1 = "Скрипт та TD-сканер для Reverse Tower Defense від 9icon.",
		cred_l2 = "Сетапи спавну по хвилях, розумні авто-здібності, точне HP веж, авто-покращення, Торговець і Remote Spy.",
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
	waveSpawnerEnabled = false,
	waveReserveEnergy = true,
	waveDisableNativeAuto = true,
	waveSlot1 = 0,
	waveSlot2 = 0,
	waveSlot3 = 0,
	waveSlot4 = 0,
	waveSlot5 = 0,
	waveBossSlot = 0,
	waveCustomRules = "",
	skipVictoryAutoRetry = false,

	autoAbilities = false,
	smartHealMode = true,
	healHpPct = 35,
	minStatusStacks = 15,
	autoOffenseAbilities = true,
	exactTowerHp = false,
	antiAfk = true,

	skipCrateAnim = true,

	autoUpgradeUnits = false,
	upgradeEquippedOnly = false,
	skipUpgradeCutscene = true,
	upgradeUnitsKey = nil,

	autoUpgradeRunes = false,
	upgradeEquippedRunesOnly = false,
	upgradeRunesKey = nil,

	merchantWhitelist = {},
	merchantMinGold = 0,
	autoBuyMerchant = false,

	skillTreeTarget = "None",
	skillTreeBackup = "None",
	skillTreeRememberLast = true,
	autoUpgradeSkillTree = false,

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
	connections = {},
	renderSteps = {},
	syncGuardUntil = 0,
	ncHookActive = false,
	fnHookActive = false,
	inNcDispatch = false,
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
	unitHpMap = {},
	abilityCdUntil = {},
	towerHpLabels = {},
	unitAbilityCatalog = nil,
	measuredAbilityRange = {},
	unitChargeMap = {},
	disabledCrateConns = {},
	disabledUpgradeConns = {},
	ourProtectedFns = {},
	ourCrateToastFn = nil,
	ourUpgradeToastFn = nil,
	upgradeAckCount = 0,
	upgradeRunning = false,
	runeUpgradeRunning = false,
	merchantRunning = false,
	skillUpgradeRunning = false,
	skillAckCount = 0,
	pendingUpgradeAfterCrateAt = 0,
	pendingSkillSpendAt = 0,
	pendingMerchantAt = 0,
	pendingRememberedSkill = nil,
	matchId = 1,
	matchStartedAt = os.clock(),
	sawMainBaseAlive = false,
	retryTriggeredMatchId = 0,
	retryPulseActive = false,
	retryDecided = false,
	pendingEndMatchReason = nil,
	rewardsInfoRemote = nil,
	endStatsRemote = nil,
	origBoundKeysObj = nil,
	origBoundKeysVal = nil,
	activeConfigName = nil,
	hasSavedLayoutFile = false,
}

local function addConn(c)
	if c then table.insert(State.connections, c) end
	return c
end

local function isInMatch()
	return Workspace:FindFirstChild("Units") ~= nil or ReplicatedStorage:FindFirstChild("MapInfo") ~= nil
end

local function isInLobby()
	return Workspace:FindFirstChild("Lobby") ~= nil
end

local function getEvents()
	if Events and Events.Parent then return Events end
	Events = ReplicatedStorage:FindFirstChild("Events")
	return Events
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

-- === ANTI-AFK (ZERO CAMERA IMPACT) ===
if localPlayer then
	addConn(localPlayer.Idled:Connect(function()
		if State.unloaded or not Config.antiAfk then return end
		if VirtualUser then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end
	end))
end

-- === SHIFTLOCK GUARD (AUTO-EXECUTE SAFE: WAITS FOR PlayerScripts/BoundKeys & LOCKS RightShift OUT OF SHIFTLOCK!) ===
local function stripMenuKeyFromBoundKeys(bk)
	if not (bk and bk:IsA("StringValue")) then return false end
	if not State.origBoundKeysObj then
		State.origBoundKeysObj = bk
		State.origBoundKeysVal = bk.Value
		addConn(bk:GetPropertyChangedSignal("Value"):Connect(function()
			if State.unloaded then return end
			local menuKeyName = Config.menuKey and Config.menuKey.Name or "RightShift"
			if bk.Value:find(menuKeyName, 1, true) then
				stripMenuKeyFromBoundKeys(bk)
			end
		end))
	end
	local menuKeyName = Config.menuKey and Config.menuKey.Name or "RightShift"
	local baseVal = State.origBoundKeysVal or bk.Value
	local kept = {}
	for part in string.gmatch(baseVal, "[^,%s]+") do
		if part ~= menuKeyName then
			kept[#kept + 1] = part
		end
	end
	local targetVal = table.concat(kept, ",")
	if bk.Value ~= targetVal then
		bk.Value = targetVal
	end
	return true
end

local function syncShiftLockGuard()
	local okFound = false
	pcall(function()
		local ps = localPlayer and (localPlayer:FindFirstChildOfClass("PlayerScripts") or localPlayer:FindFirstChild("PlayerScripts"))
		if not ps then return end
		local bk = ps:FindFirstChild("BoundKeys", true)
		if bk and bk:IsA("StringValue") then
			okFound = stripMenuKeyFromBoundKeys(bk)
		end
	end)
	return okFound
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
local notifyUser = nil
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

-- === SCREEN GUI + FLOATING SCANNER (HIDDEN BY DEFAULT, ZERO CAMERA INTERFERENCE!) ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = GUI_NAME
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 55
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local attachedParent = attachGuiSafely(screenGui)

local scanWin = Instance.new("Frame")
scanWin.Name = "RtdScanner"
scanWin.Size = UDim2.fromOffset(490, 320)
scanWin.AnchorPoint = Vector2.new(0.5, 0)
scanWin.Position = UDim2.new(0.5, 0, 0, 64)
scanWin.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
scanWin.BorderSizePixel = 0
scanWin.Active = true
scanWin.Visible = false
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
ScanUI.status.Text = "[Reverse TD v2.6] Camera & RMB 100% free. Press SCAN NOW or START LIVE."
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
ScanUI.box.Text = "[Reverse TD v2.6] Ready."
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

-- === DUAL OUTGOING REMOTE SPY (__namecall + direct FireServer/InvokeServer hookfunction for pcall(rem.FireServer, ...)!) ===
local function enqueueSpyCall(method, selfObj, ...)
	if State.unloaded then return end
	-- Remember manually upgraded Skill Tree skill even when LIVE Scanner is OFF (table-lookup only, zero C stack risk!)
	if Config.skillTreeRememberLast and method == "FireServer" and selfObj == State.skillUpgradeRemote then
		local a1 = ...
		if type(a1) == "string" and a1 ~= "" then
			State.pendingRememberedSkill = a1
		end
	end
	if Config.skipVictoryAutoRetry and method == "InvokeServer" and (selfObj == State.rewardsInfoRemote or selfObj == State.endStatsRemote) then
		State.pendingEndMatchReason = "EndStatsScreen"
	end
	if not State.liveActive or not Config.spyOutgoing then return end
	if #State.pendingNcQueue >= 140 then return end
	local n = select("#", ...)
	local a1, a2, a3, a4, a5, a6 = ...
	State.pendingNcQueue[#State.pendingNcQueue + 1] = { method, selfObj, n, a1, a2, a3, a4, a5, a6 }
end

ENV.__CsRtdNcHandler = function(selfObj, method, ...)
	enqueueSpyCall(method, selfObj, ...)
end

ENV.__CsRtdFnHandler = function(selfObj, method, ...)
	if State.inNcDispatch then return end
	enqueueSpyCall(method, selfObj, ...)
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
							State.inNcDispatch = true
							h(self, m, ...)
							local ok, r1, r2, r3, r4 = pcall(oldNc, self, ...)
							State.inNcDispatch = false
							if ok then return r1, r2, r3, r4 end
							error(r1, 2)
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
							State.inNcDispatch = true
							h(self, m, ...)
							local ok, r1, r2, r3, r4 = pcall(oldNc, self, ...)
							State.inNcDispatch = false
							if ok then return r1, r2, r3, r4 end
							error(r1, 2)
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

if ENV.__CsRtdFnInstalled then
	State.fnHookActive = true
elseif hookfunction then
	local wrap = newcclosure or function(f) return f end
	pcall(function()
		local dummyRe = Instance.new("RemoteEvent")
		local oldFire
		oldFire = hookfunction(dummyRe.FireServer, wrap(function(self, ...)
			local h = ENV.__CsRtdFnHandler
			if h and not (checkcaller and checkcaller()) then
				h(self, "FireServer", ...)
			end
			return oldFire(self, ...)
		end))
		dummyRe:Destroy()

		local dummyRf = Instance.new("RemoteFunction")
		local oldInvoke
		oldInvoke = hookfunction(dummyRf.InvokeServer, wrap(function(self, ...)
			local h = ENV.__CsRtdFnHandler
			if h and not (checkcaller and checkcaller()) then
				h(self, "InvokeServer", ...)
			end
			return oldInvoke(self, ...)
		end))
		dummyRf:Destroy()

		ENV.__CsRtdFnInstalled = true
		State.fnHookActive = true
	end)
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

-- === FEATURE 1: EXACT NUMERIC TOWER HP OVERLAY (READS TowerValues.Health / MaxHealth / Shield!) ===
local function readTowerHp(tower)
	if not (tower and tower.Parent) then return nil, nil, 0 end
	local hp, maxHp, shield = nil, nil, 0

	-- 1. Primary source verified from Reverse TD: TowerSpawnPoint.TowerValues.{Health, MaxHealth, Shield}
	local tv = (tower.Parent and tower.Parent:FindFirstChild("TowerValues")) or tower:FindFirstChild("TowerValues")
	if tv then
		local hv = tv:FindFirstChild("Health") or tv:FindFirstChild("Hp") or tv:FindFirstChild("HP")
		local mv = tv:FindFirstChild("MaxHealth") or tv:FindFirstChild("MaxHp") or tv:FindFirstChild("MaxHP")
		local sv = tv:FindFirstChild("Shield")
		if hv and (hv:IsA("NumberValue") or hv:IsA("IntValue")) then hp = hv.Value end
		if mv and (mv:IsA("NumberValue") or mv:IsA("IntValue")) then maxHp = mv.Value end
		if sv and (sv:IsA("NumberValue") or sv:IsA("IntValue")) then shield = sv.Value end
	end

	-- 2. Attributes fallback (TowerSpawnPoint / MainTower)
	local function checkObj(o)
		if not o then return end
		local ah = o:GetAttribute("Hp") or o:GetAttribute("Health") or o:GetAttribute("HP") or o:GetAttribute("CurrentHp") or o:GetAttribute("CurrentHealth")
		local am = o:GetAttribute("MaxHp") or o:GetAttribute("MaxHealth") or o:GetAttribute("MaxHP")
		local as = o:GetAttribute("Shield")
		if hp == nil and type(ah) == "number" then hp = ah end
		if maxHp == nil and type(am) == "number" then maxHp = am end
		if shield == 0 and type(as) == "number" then shield = as end
	end
	checkObj(tower)
	if tower.Parent then checkObj(tower.Parent) end

	-- 3. Humanoid / Value children fallback
	if hp == nil then
		local hum = tower:FindFirstChildOfClass("Humanoid")
		if hum and hum.MaxHealth > 0 then hp, maxHp = hum.Health, hum.MaxHealth end
	end
	if hp == nil then
		for _, parentObj in ipairs(tower.Parent and { tower, tower.Parent } or { tower }) do
			for _, ch in ipairs(parentObj:GetChildren()) do
				if ch:IsA("NumberValue") or ch:IsA("IntValue") then
					local l = string.lower(ch.Name)
					if l == "hp" or l == "health" or l == "currenthp" then hp = ch.Value
					elseif l == "maxhp" or l == "maxhealth" then maxHp = ch.Value end
				end
			end
			if hp ~= nil then break end
		end
	end
	-- 4. BillboardGui text fallback
	if hp == nil then
		local searchRoot = tower.Parent or tower
		for _, d in ipairs(searchRoot:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text ~= "" and d.Text:find("/", 1, true) then
				local a, b = d.Text:match("(%d+%.?%d*)%s*/%s*(%d+%.?%d*)")
				if a and b then
					hp, maxHp = tonumber(a), tonumber(b)
					break
				end
			end
		end
	end
	return hp, maxHp, shield or 0
end

local function clearTowerHpLabels()
	for t, entry in pairs(State.towerHpLabels) do
		if entry.bb then pcall(function() entry.bb:Destroy() end) end
		State.towerHpLabels[t] = nil
	end
end

local function refreshTowerHpLabels()
	if not Config.exactTowerHp or not isInMatch() then
		clearTowerHpLabels()
		return
	end
	local towers = CollectionService:GetTagged("Tower")
	local valid = {}
	for _, tw in ipairs(towers) do
		if tw and tw.Parent and tw:IsDescendantOf(Workspace) then
			local hp, maxHp, shield = readTowerHp(tw)
			if hp ~= nil and hp > 0 then
				valid[tw] = true
				local entry = State.towerHpLabels[tw]
				if not entry then
					local part = (tw.Parent and tw.Parent:IsA("BasePart") and tw.Parent)
						or tw:FindFirstChild("MainPart")
						or (tw:IsA("Model") and tw.PrimaryPart)
						or tw:FindFirstChildWhichIsA("BasePart", true)
					if part then
						local bbH = tonumber(tw:GetAttribute("HpBillboardHeight")) or 6
						local bb = Instance.new("BillboardGui")
						bb.Name = "CsRtdTowerHp"
						bb.Adornee = part
						bb.Size = UDim2.fromOffset(140, 22)
						bb.StudsOffset = Vector3.new(0, math.clamp(bbH + 1.5, 4.5, 28), 0)
						bb.AlwaysOnTop = true
						bb.MaxDistance = 350
						bb.Parent = screenGui

						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.fromScale(1, 1)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 13
						lbl.TextColor3 = Color3.fromRGB(255, 245, 160)
						lbl.TextStrokeTransparency = 0.15
						lbl.Parent = bb
						entry = { bb = bb, lbl = lbl, lastTxt = "" }
						State.towerHpLabels[tw] = entry
					end
				end
				if entry then
					local txt = maxHp and string.format("%d / %d", math.ceil(hp), math.ceil(maxHp)) or tostring(math.ceil(hp))
					if shield and shield > 0 then
						txt = txt .. string.format(" [+%d]", math.ceil(shield))
					end
					if entry.lastTxt ~= txt then
						entry.lastTxt = txt
						entry.lbl.Text = txt
						if shield and shield > 0 then
							entry.lbl.TextColor3 = Color3.fromRGB(115, 220, 255)
						elseif maxHp and maxHp > 0 then
							local r = hp / maxHp
							entry.lbl.TextColor3 = r <= 0.25 and Color3.fromRGB(255, 90, 90)
								or (r <= 0.6 and Color3.fromRGB(255, 195, 85) or Color3.fromRGB(165, 255, 165))
						end
					end
				end
			end
		end
	end
	for tw, entry in pairs(State.towerHpLabels) do
		if not valid[tw] then
			if entry.bb then pcall(function() entry.bb:Destroy() end) end
			State.towerHpLabels[tw] = nil
		end
	end
end

-- === FEATURE 2: SMART AUTO-RANGE UNIT & BOSS ABILITIES (EXACT UnitStats + AbilityRangeModel + TOWER/ALLY TARGETING!) ===
local KNOWN_HEAL_ABILITIES = {
	["Vital Pulse"] = true,
}

local KNOWN_BUFF_ABILITIES = {
	["Mix It Up"] = true,
}

local function classifyAbilityKind(abName, abTbl)
	if KNOWN_HEAL_ABILITIES[abName] then return "heal" end
	if KNOWN_BUFF_ABILITIES[abName] then return "buff" end
	local l = string.lower(tostring(abName or ""))
	if l:find("heal", 1, true) or l:find("vital", 1, true) or l:find("mend", 1, true)
		or l:find("regen", 1, true) or l:find("cure", 1, true) or l:find("pulse", 1, true) then
		return "heal"
	end
	if type(abTbl) == "table" then
		if abTbl.Heal ~= nil or abTbl.HealPercent ~= nil or abTbl.Type == "Heal" then return "heal" end
		if abTbl.Buff ~= nil or abTbl.Type == "Buff" or abTbl.Target == "Allies" then return "buff" end
	end
	if l:find("mix", 1, true) or l:find("buff", 1, true) or l:find("boost", 1, true)
		or l:find("aura", 1, true) or l:find("rally", 1, true) or l:find("haste", 1, true)
		or l:find("inspire", 1, true) or l:find("shield", 1, true) then
		return "buff"
	end
	return "offense"
end

local function extractNumericRange(tbl)
	if type(tbl) ~= "table" then return nil end
	for _, k in ipairs({ "AbilityRange", "AbilityRadius", "SkillRange", "SkillRadius", "HealRange", "HealRadius", "AuraRange", "AuraRadius", "ExplosionRange", "ExplosionRadius", "Radius", "AOE", "Aoe", "Range", "Distance" }) do
		local v = tbl[k]
		if type(v) == "number" and v > 0 and v <= 200 then
			return v
		end
	end
	return nil
end

local function loadUnitAbilityCatalog()
	if State.unitAbilityCatalog then return State.unitAbilityCatalog end
	local cat = {
		EssenceCultist = { { ability = "Vital Pulse", kind = "heal", range = nil } },
	}
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local usMod = mods and mods:FindFirstChild("UnitStats")
		if not (usMod and usMod:IsA("ModuleScript")) then return end
		local us = require(usMod)
		if type(us) ~= "table" or type(us.GetAllStats) ~= "function" then return end
		local all = us.GetAllStats()
		if type(all) ~= "table" then return end
		for unitName, uData in pairs(all) do
			if type(uData) == "table" then
				local unitBaseRange = extractNumericRange(uData)
				local found = {}
				local ab = uData.Ability or uData.ActiveAbility or uData.Skill
				if type(ab) == "string" and ab ~= "" then
					if ab ~= "Mix It Up" then
						found[#found + 1] = { ability = ab, kind = classifyAbilityKind(ab, nil), range = unitBaseRange }
					end
				elseif type(ab) == "table" then
					local an = ab.Name or ab.AbilityName or ab.Title
					local isModeSwitch = (ab.ModeImages ~= nil) or (type(ab.Cooldown) == "number" and ab.Cooldown <= 0.5) or (an == "Mix It Up")
					if type(an) == "string" and an ~= "" and not isModeSwitch then
						found[#found + 1] = { ability = an, kind = classifyAbilityKind(an, ab), range = extractNumericRange(ab) or unitBaseRange }
					end
				end
				if type(uData.Abilities) == "table" then
					for ak, av in pairs(uData.Abilities) do
						local an = (type(av) == "table" and (av.Name or av.AbilityName)) or (type(av) == "string" and av) or (type(ak) == "string" and ak)
						if type(an) == "string" and an ~= "" then
							local r = (type(av) == "table" and extractNumericRange(av)) or unitBaseRange
							found[#found + 1] = { ability = an, kind = classifyAbilityKind(an, av), range = r }
						end
					end
				end
				if #found > 0 then
					cat[tostring(unitName)] = found
				end
			end
		end
	end)
	State.unitAbilityCatalog = cat
	return cat
end

-- Auto-measure true world radius whenever the game spawns AbilityRangeModel for any unit!
addConn(Workspace.ChildAdded:Connect(function(ch)
	if State.unloaded or not ch or ch.Name ~= "AbilityRangeModel" then return end
	task.defer(function()
		if not (ch and ch.Parent) then return end
		local unitId = ch:GetAttribute("Unit")
		if type(unitId) ~= "string" or unitId == "" then return end
		local baseName = unitId:gsub("%d+$", "")
		local ok, _, sz = pcall(function() return ch:GetBoundingBox() end)
		if ok and typeof(sz) == "Vector3" then
			local rad = math.max(sz.X, sz.Z) * 0.5
			if rad >= 2 and rad <= 120 then
				State.measuredAbilityRange[baseName] = rad
			end
		end
	end)
end))

local function getEffectiveAbilityRange(unitName, ab)
	local measured = State.measuredAbilityRange[unitName]
	if type(measured) == "number" and measured >= 2 then
		return measured
	end
	if ab and type(ab.range) == "number" and ab.range >= 2 then
		return ab.range
	end
	-- Tight realistic defaults (map itself is ~45 studs, actual unit skill circles are ~8-14 studs!)
	if ab and ab.kind == "heal" then return 14 end
	if ab and ab.kind == "buff" then return 14 end
	local low = string.lower(tostring(ab and ab.ability or ""))
	if low:find("detonate", 1, true) then return 9 end
	return 12
end

local function getModelPos(m)
	if not (m and m.Parent) then return nil end
	local pp = (m:IsA("Model") and m.PrimaryPart) or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
	if pp then return pp.Position end
	if m:IsA("Model") then
		local ok, cf = pcall(function() return m:GetPivot() end)
		if ok and typeof(cf) == "CFrame" then return cf.Position end
	end
	return nil
end

local function flatDist(a, b)
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Track real unit & boss HP from UpdateUnitHp / UpdateBossHealth + exact CD from UpdateUnitCooldownGui!
do
	local ev = getEvents()
	if ev then
		local function onHpUpdate(unitId, curHp, maxHp)
			if State.unloaded or type(unitId) ~= "string" then return end
			local ch = tonumber(curHp)
			local mh = tonumber(maxHp)
			if ch and mh and mh > 0 then
				if ch <= 0 then
					State.unitHpMap[unitId] = nil
				else
					State.unitHpMap[unitId] = { hp = ch, max = mh, pct = (ch / mh) * 100 }
				end
			end
		end
		local hpEv = ev:FindFirstChild("UpdateUnitHp")
		if hpEv and hpEv:IsA("RemoteEvent") then
			addConn(hpEv.OnClientEvent:Connect(onHpUpdate))
		end
		local bossHpEv = ev:FindFirstChild("UpdateBossHealth")
		if bossHpEv and bossHpEv:IsA("RemoteEvent") then
			addConn(bossHpEv.OnClientEvent:Connect(onHpUpdate))
		end
		local cdEv = ev:FindFirstChild("UpdateUnitCooldownGui")
		if cdEv and cdEv:IsA("RemoteEvent") then
			addConn(cdEv.OnClientEvent:Connect(function(unitName, remCd, kind)
				if State.unloaded or type(unitName) ~= "string" then return end
				local kl = string.lower(tostring(kind or ""))
				if kl ~= "unit" and kl ~= "" then
					local sec = tonumber(remCd) or 0
					if sec > 0 then
						State.abilityCdUntil["unit:" .. unitName] = os.clock() + math.min(sec, 60)
					else
						State.abilityCdUntil["unit:" .. unitName] = 0
					end
				end
			end))
		end
		local chargeEv = ev:FindFirstChild("UnitChargeStage")
		if chargeEv and chargeEv:IsA("RemoteEvent") then
			addConn(chargeEv.OnClientEvent:Connect(function(unitId, stage)
				if State.unloaded or type(unitId) ~= "string" then return end
				local st = tonumber(stage)
				if st then State.unitChargeMap[unitId] = st end
			end))
		end
		local restartEv = ev:FindFirstChild("MatchRestarted")
		if restartEv and restartEv:IsA("RemoteEvent") then
			addConn(restartEv.OnClientEvent:Connect(function()
				table.clear(State.unitHpMap)
				table.clear(State.abilityCdUntil)
				table.clear(State.unitChargeMap)
			end))
		end
		local annEv = ev:FindFirstChild("RemoteAnnouncement")
		if annEv and annEv:IsA("RemoteEvent") then
			addConn(annEv.OnClientEvent:Connect(function(msg)
				if type(msg) == "string" and string.lower(msg):find("ability is on cooldown", 1, true) then
					State.abilityCdUntil.__global = os.clock() + 1.2
				end
			end))
		end
	end
end

local function discoverEquippedAbilities()
	local list = {}
	local seen = {}
	local cat = loadUnitAbilityCatalog()
	local function addEntry(uName, abName, kind, range)
		if not (uName and abName) or abName == "Mix It Up" then return end
		local key = uName .. "|" .. abName
		if seen[key] then return end
		seen[key] = true
		list[#list + 1] = { unit = uName, ability = abName, kind = kind or classifyAbilityKind(abName, nil), range = range }
	end

	-- 1. Inspect live GUI AbilityButtons
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	local su = pg and pg:FindFirstChild("SpawnUnits")
	if su then
		for _, d in ipairs(su:GetDescendants()) do
			if d.Name == "AbilityButton" and (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
				local abFrame = d.Parent
				local unitNode = abFrame and abFrame.Parent
				local unitName = unitNode and unitNode.Name or nil
				local abName = nil
				if abFrame then
					local nt = abFrame:FindFirstChild("NameText", true) or abFrame:FindFirstChild("AbilityName", true)
					if nt and nt:IsA("TextLabel") and nt.Text ~= "" then abName = nt.Text end
					if not abName then
						abName = abFrame:GetAttribute("AbilityName") or abFrame:GetAttribute("Ability")
					end
				end
				if unitName and abName then
					local catRange = nil
					if cat[unitName] then
						for _, info in ipairs(cat[unitName]) do
							if info.ability == abName then catRange = info.range break end
						end
					end
					addEntry(unitName, abName, classifyAbilityKind(abName, nil), catRange)
				elseif unitName and cat[unitName] then
					for _, info in ipairs(cat[unitName]) do
						addEntry(unitName, info.ability, info.kind, info.range)
					end
				end
			end
		end
	end

	-- 2. Scan alive units in Workspace.Units against UnitStats catalog
	local unitsFolder = Workspace:FindFirstChild("Units")
	if unitsFolder then
		for _, u in ipairs(unitsFolder:GetChildren()) do
			local un = u:GetAttribute("UnitName") or u.Name:gsub("%d+$", "")
			if cat[un] then
				for _, info in ipairs(cat[un]) do
					addEntry(un, info.ability, info.kind, info.range)
				end
			end
		end
	end
	return list
end

local function readTowerEffectStacks(tw, effectName)
	if not (tw and tw.Parent) then return 0 end
	local tv = (tw.Parent and tw.Parent:FindFirstChild("TowerValues")) or tw:FindFirstChild("TowerValues")
	local eff = tv and tv:FindFirstChild("Effects")
	if eff then
		local v = eff:FindFirstChild(effectName)
		if v and (v:IsA("NumberValue") or v:IsA("IntValue")) then
			return tonumber(v.Value) or 0
		end
	end
	return 0
end

local function getAliveTowersInfo()
	local list = {}
	for _, tw in ipairs(CollectionService:GetTagged("Tower")) do
		if tw and tw.Parent and tw:IsDescendantOf(Workspace) then
			local hp = readTowerHp(tw)
			if hp == nil or hp > 0 then
				local p = (tw.Parent and tw.Parent:IsA("BasePart") and tw.Parent.Position) or getModelPos(tw)
				if p then
					list[#list + 1] = {
						pos = p,
						cursed = readTowerEffectStacks(tw, "Cursed"),
						chilled = readTowerEffectStacks(tw, "Chilled"),
						frostbite = readTowerEffectStacks(tw, "FrostBite"),
						marked = readTowerEffectStacks(tw, "Marked"),
					}
				end
			end
		end
	end
	return list
end

local function getCastersOnField(casterUnitName)
	local out = {}
	local unitsFolder = Workspace:FindFirstChild("Units")
	if not unitsFolder then return out end
	for _, u in ipairs(unitsFolder:GetChildren()) do
		local un = u:GetAttribute("UnitName") or u.Name:gsub("%d+$", "")
		if un == casterUnitName then
			local p = getModelPos(u)
			if p then
				out[#out + 1] = { model = u, name = u.Name, pos = p, hp = State.unitHpMap[u.Name] }
			end
		end
	end
	return out
end

local function shouldCastHealSmart(casters, maxPct, radius)
	if #casters == 0 then return false end
	local unitsFolder = Workspace:FindFirstChild("Units")
	if not unitsFolder then return false end
	for _, ally in ipairs(unitsFolder:GetChildren()) do
		local hpData = State.unitHpMap[ally.Name]
		if hpData and hpData.hp > 0 and hpData.pct <= maxPct then
			local aPos = getModelPos(ally)
			if aPos then
				for _, c in ipairs(casters) do
					if flatDist(aPos, c.pos) <= radius then
						return true
					end
				end
			end
		end
	end
	return false
end

local function shouldCastOffenseSmart(casters, abName, radius, towersInfo)
	if #casters == 0 or #towersInfo == 0 then return false end
	local lowAb = string.lower(tostring(abName or ""))
	local isDetonate = lowAb:find("detonate", 1, true) ~= nil
	local isCursedGaze = lowAb:find("cursed", 1, true) ~= nil or lowAb:find("gaze", 1, true) ~= nil
	-- Add 2.5 studs for tower footprint radius so edge-contact triggers cleanly
	local effR = radius + 2.5
	local minStacks = math.max(1, tonumber(Config.minStatusStacks) or 15)

	for _, c in ipairs(casters) do
		if isCursedGaze then
			-- Eye Of The Dune (Cursed Gaze): sum Cursed stacks across all towers in range; NEVER waste on 1 stack!
			local totalCursed = 0
			for _, tInfo in ipairs(towersInfo) do
				if flatDist(c.pos, tInfo.pos) <= effR then
					totalCursed = totalCursed + (tInfo.cursed or 0)
				end
			end
			if totalCursed >= minStacks then
				return true
			end
			-- Emergency last-stand cast right before dying so accumulated stacks aren't lost
			if c.hp and c.hp.pct <= 20 and totalCursed >= math.min(3, minStacks) then
				return true
			end
		else
			for _, tInfo in ipairs(towersInfo) do
				local d = flatDist(c.pos, tInfo.pos)
				if isDetonate then
					-- Snowy Squad Detonate: wait until close to a tower & either high charge or low HP!
					local stg = State.unitChargeMap[c.name] or 0
					if (d <= 14 and stg >= 3) or (d <= 22 and c.hp and c.hp.pct <= 35) or (d <= 10) then
						return true
					end
				else
					if d <= effR then
						return true
					end
				end
			end
		end
	end
	return false
end

local function shouldCastBuffSmart(casters, radius, towersInfo)
	if #casters == 0 then return false end
	local unitsFolder = Workspace:FindFirstChild("Units")
	if not unitsFolder then return false end
	for _, c in ipairs(casters) do
		-- Verify at least 1 other ally is inside aura radius AND an alive tower is in combat proximity!
		local nearTower = (#towersInfo == 0)
		for _, tInfo in ipairs(towersInfo) do
			if flatDist(c.pos, tInfo.pos) <= (radius + 22) then
				nearTower = true
				break
			end
		end
		if nearTower then
			for _, ally in ipairs(unitsFolder:GetChildren()) do
				if ally ~= c.model then
					local aPos = getModelPos(ally)
					if aPos and flatDist(aPos, c.pos) <= radius then
						return true
					end
				end
			end
		end
	end
	return false
end

local function runAutoAbilitiesTick()
	if not (Config.autoAbilities and isInMatch()) then return end
	local ev = getEvents()
	local useAb = ev and ev:FindFirstChild("UseUnitAbility")
	if not (useAb and useAb:IsA("RemoteEvent")) then return end
	local now = os.clock()
	if now < (State.abilityCdUntil.__global or 0) then return end

	local abilities = discoverEquippedAbilities()
	if #abilities == 0 then return end
	local towerPositions = nil

	for _, ab in ipairs(abilities) do
		local key = ab.unit .. "|" .. ab.ability
		local unitCd = State.abilityCdUntil["unit:" .. ab.unit] or 0
		if now >= (State.abilityCdUntil[key] or 0) and now >= unitCd then
			local casters = getCastersOnField(ab.unit)
			if #casters > 0 then
				local effRange = getEffectiveAbilityRange(ab.unit, ab)
				local shouldFire = false
				if ab.kind == "heal" then
					if Config.smartHealMode then
						shouldFire = shouldCastHealSmart(casters, Config.healHpPct or 35, effRange)
					else
						shouldFire = true
					end
				elseif Config.autoOffenseAbilities then
					if towerPositions == nil then towerPositions = getAliveTowersInfo() end
					if ab.kind == "buff" then
						shouldFire = shouldCastBuffSmart(casters, effRange, towerPositions)
					else
						shouldFire = shouldCastOffenseSmart(casters, ab.ability, effRange, towerPositions)
					end
				end

				if shouldFire then
					State.abilityCdUntil[key] = now + 1.8
					pcall(function() useAb:FireServer(ab.ability, ab.unit) end)
				end
			end
		end
	end
end

-- === FEATURE 3: COLLECT ALL 10 MUSIC NOTES IN LOBBY (ALWAYS TELEPORT + PROMPT + CLICK + PHYSICAL TOUCH!) ===
local function findLobbyMusicNotes()
	local notes = {}
	local seen = {}
	local function addNote(n)
		if not (n and n.Parent and n:IsDescendantOf(Workspace)) or seen[n] then return end
		seen[n] = true
		notes[#notes + 1] = n
	end
	for _, n in ipairs(CollectionService:GetTagged("MusicNote")) do
		addNote(n)
	end
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby then
		local notesFolder = lobby:FindFirstChild("Notes") or lobby:FindFirstChild("MusicNotes")
		if notesFolder then
			for _, n in ipairs(notesFolder:GetChildren()) do
				addNote(n)
			end
		end
		if #notes == 0 then
			for _, d in ipairs(lobby:GetDescendants()) do
				if (d:IsA("Model") or d:IsA("BasePart")) and not seen[d] then
					local low = string.lower(d.Name)
					if low:find("musicnote", 1, true) or low:match("^%a+%s+note$") or low:match("note%d+$") then
						addNote(d)
					end
				end
			end
		end
	end
	return notes
end

local function collectAllMusicNotes()
	if not isInLobby() then
		return false, T("notes_not_lobby")
	end
	local char = localPlayer and localPlayer.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if not hrp then return false, "No character root" end

	local notes = findLobbyMusicNotes()
	if #notes == 0 then return false, "0 notes found (run SCAN NOW in Lobby!)" end

	local origCF = hrp.CFrame
	local touched = 0
	for _, note in ipairs(notes) do
		if State.unloaded or not (char.Parent and hrp.Parent) then break end
		local part = note:IsA("BasePart") and note or note:FindFirstChild("MainPart") or note:FindFirstChildWhichIsA("BasePart", true)
		if part and part.Parent then
			touched = touched + 1
			-- ALWAYS physically teleport onto the note so server distance checks & physical .Touched both pass!
			hrp.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(CFrame.new(part.Position + Vector3.new(0, 1.2, 0)))
			task.wait(0.10)

			-- Trigger EVERY available interaction mechanism on the note (Prompt + ClickDetector + TouchTransmitter)
			for _, d in ipairs(note:GetDescendants()) do
				if d:IsA("ProximityPrompt") and fireproximityprompt then
					pcall(function()
						d.HoldDuration = 0
						d.RequiresLineOfSight = false
						fireproximityprompt(d)
					end)
				elseif d:IsA("ClickDetector") and fireclickdetector then
					pcall(fireclickdetector, d)
				elseif d:IsA("TouchTransmitter") and firetouchinterest and d.Parent and d.Parent:IsA("BasePart") then
					pcall(firetouchinterest, hrp, d.Parent, 0)
					task.wait(0.04)
					pcall(firetouchinterest, hrp, d.Parent, 1)
				end
			end
			if note:IsA("BasePart") then
				local pr = note:FindFirstChildOfClass("ProximityPrompt")
				if pr and fireproximityprompt then pcall(function() pr.HoldDuration = 0 fireproximityprompt(pr) end) end
				local cd = note:FindFirstChildOfClass("ClickDetector")
				if cd and fireclickdetector then pcall(fireclickdetector, cd) end
				if firetouchinterest then
					pcall(firetouchinterest, hrp, note, 0)
					task.wait(0.04)
					pcall(firetouchinterest, hrp, note, 1)
				end
			end

			-- Step directly into the center of the note for native Roblox physics .Touched
			char:PivotTo(CFrame.new(part.Position))
			task.wait(0.18)
		end
	end
	if char and char.Parent and hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		char:PivotTo(origCF)
	end
	return true, T("notes_done") .. tostring(touched)
end

-- === FEATURE 4: HIDE CRATE OPENING ANIMATION (COMPATIBLE WITH GAME'S NATIVE AUTO-OPEN & 2X SPEED) ===
local function isProtectedCallback(conn)
	if not conn then return false end
	local okF, fn = pcall(function() return conn.Function end)
	if okF and fn and State.ourProtectedFns[fn] then return true end
	return false
end

local function ensureOurCrateToastConnected(crateEv)
	if State.unloaded or not (crateEv and crateEv:IsA("RemoteEvent") and State.ourCrateToastFn) then return end
	if State.ourCrateToastConn then
		pcall(function() State.ourCrateToastConn:Disconnect() end)
		State.ourCrateToastConn = nil
	end
	State.ourCrateToastConn = crateEv.OnClientEvent:Connect(State.ourCrateToastFn)
end

local function syncSkipCrateAnim(enable)
	Config.skipCrateAnim = enable == true
	local ev = getEvents()
	local crateEv = ev and ev:FindFirstChild("CrateOpened")
	if not (crateEv and crateEv:IsA("RemoteEvent")) then return end
	if Config.skipCrateAnim then
		-- Temporarily disconnect our own toast listener so getconnections proxy mismatches can NEVER disable it!
		if State.ourCrateToastConn then
			pcall(function() State.ourCrateToastConn:Disconnect() end)
			State.ourCrateToastConn = nil
		end
		if getconnections then
			pcall(function()
				for _, conn in ipairs(getconnections(crateEv.OnClientEvent)) do
					if conn and conn.Enabled and conn.Disable and not isProtectedCallback(conn) then
						pcall(function() conn:Disable() end)
						State.disabledCrateConns[#State.disabledCrateConns + 1] = conn
					end
				end
			end)
		end
		ensureOurCrateToastConnected(crateEv)
		if localPlayer then
			pcall(function()
				localPlayer:SetAttribute("CrateOpeningBusy", false)
				localPlayer:SetAttribute("OwnCratesOpening", 0)
			end)
		end
	else
		for _, conn in ipairs(State.disabledCrateConns) do
			pcall(function() if conn and conn.Enable then conn:Enable() end end)
		end
		table.clear(State.disabledCrateConns)
		ensureOurCrateToastConnected(crateEv)
	end
end

-- === FEATURE 5: AUTO-CLAIM ACHIEVEMENTS (USES AchievementsInfo.List + MULTI-TIER LOOP!) ===
local KNOWN_ACHIEVEMENTS = {
	"Demolisher", "Alchemist", "Gold Digger", "Bob's Buddy", "Veteran",
	"Level Up", "Craftsman", "Loot Hunter",
	"Grassland Raider", "Sands Raider", "Shiverpeak Raider",
}

local function getAllAchievementNames()
	local names = {}
	local seen = {}
	local function addName(nm)
		if type(nm) == "string" and nm ~= "" and not seen[nm] then
			seen[nm] = true
			names[#names + 1] = nm
		end
	end
	-- 1. Authoritative game list from ReplicatedStorage.Modules.AchievementsInfo.List
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local aiMod = mods and mods:FindFirstChild("AchievementsInfo")
		if not (aiMod and aiMod:IsA("ModuleScript")) then return end
		local ai = require(aiMod)
		if type(ai) == "table" and type(ai.List) == "table" then
			for _, entry in ipairs(ai.List) do
				if type(entry) == "table" then addName(entry.Name) end
			end
		end
	end)
	-- 2. Built-in fallback list in case module require is restricted
	for _, nm in ipairs(KNOWN_ACHIEVEMENTS) do addName(nm) end
	return names
end

local function isClaimSuccessResult(res)
	if res == true then return true end
	if type(res) == "number" and res > 0 then return true end
	if type(res) == "string" and res ~= "" then
		local l = string.lower(res)
		if not l:find("fail", 1, true) and not l:find("not", 1, true) and not l:find("no ", 1, true) and not l:find("err", 1, true) then
			return true
		end
	end
	if type(res) == "table" then
		if res.Success == false or res.Ok == false or res.Error ~= nil then return false end
		if res.Success == true or res.Ok == true or res.Claimed == true
			or res.Gold ~= nil or res.SP ~= nil or res.Tier ~= nil or res.Rewards ~= nil or res.Reward ~= nil then
			return true
		end
		return next(res) ~= nil
	end
	return false
end

local function claimAllReadyAchievements()
	local ev = getEvents()
	local claimRf = ev and ev:FindFirstChild("ClaimAchievement")
	if not (claimRf and claimRf:IsA("RemoteFunction")) then
		return 0
	end
	local beforeClaimable = localPlayer and tonumber(localPlayer:GetAttribute("AchievementsClaimable")) or nil
	local names = getAllAchievementNames()
	local claimed = 0

	for _, achName in ipairs(names) do
		if State.unloaded then break end
		-- Claim up to 5 stacked tiers per achievement (Bronze -> Silver -> Gold -> etc.)
		for _ = 1, 5 do
			local okC, res = pcall(function() return claimRf:InvokeServer(achName) end)
			if okC and isClaimSuccessResult(res) then
				claimed = claimed + 1
				task.wait(0.08)
			else
				break
			end
		end
		task.wait(0.05)
	end

	-- Reconcile counter if server updated AchievementsClaimable attribute even when returning nil
	if claimed == 0 and beforeClaimable and beforeClaimable > 0 and localPlayer then
		task.wait(0.25)
		local afterClaimable = tonumber(localPlayer:GetAttribute("AchievementsClaimable")) or 0
		if afterClaimable < beforeClaimable then
			claimed = beforeClaimable - afterClaimable
		end
	end

	-- Fallback: also click any visible Claim buttons inside PlayerGui.Achievements if GUI is open
	if claimed == 0 then
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local achGui = pg and pg:FindFirstChild("Achievements")
		if achGui and firesignal then
			for _, d in ipairs(achGui:GetDescendants()) do
				if d:IsA("TextLabel") and string.upper(d.Text) == "CLAIM" and d.Visible then
					local btn = d:FindFirstAncestorWhichIsA("GuiButton")
					if btn and btn.Visible then
						pcall(firesignal, btn.MouseButton1Click)
						claimed = claimed + 1
						task.wait(0.12)
					end
				end
			end
		end
	end
	return claimed
end

-- === FEATURE 6: AUTO-UPGRADE UNITS (+ SKIP UPGRADE CUTSCENE!) ===
local function ensureOurUpgradeToastConnected(cutEv)
	if State.unloaded or not (cutEv and cutEv:IsA("RemoteEvent") and State.ourUpgradeToastFn) then return end
	if State.ourUpgradeToastConn then
		pcall(function() State.ourUpgradeToastConn:Disconnect() end)
		State.ourUpgradeToastConn = nil
	end
	State.ourUpgradeToastConn = cutEv.OnClientEvent:Connect(State.ourUpgradeToastFn)
end

local function syncSkipUpgradeCutscene(enable)
	Config.skipUpgradeCutscene = enable == true
	local ev = getEvents()
	local cutEv = ev and ev:FindFirstChild("UpgradeCutscene")
	if not (cutEv and cutEv:IsA("RemoteEvent")) then return end
	if Config.skipUpgradeCutscene then
		if State.ourUpgradeToastConn then
			pcall(function() State.ourUpgradeToastConn:Disconnect() end)
			State.ourUpgradeToastConn = nil
		end
		if getconnections then
			pcall(function()
				for _, conn in ipairs(getconnections(cutEv.OnClientEvent)) do
					if conn and conn.Enabled and conn.Disable and not isProtectedCallback(conn) then
						pcall(function() conn:Disable() end)
						State.disabledUpgradeConns[#State.disabledUpgradeConns + 1] = conn
					end
				end
			end)
		end
		ensureOurUpgradeToastConnected(cutEv)
	else
		for _, conn in ipairs(State.disabledUpgradeConns) do
			pcall(function() if conn and conn.Enable then conn:Enable() end end)
		end
		table.clear(State.disabledUpgradeConns)
		ensureOurUpgradeToastConnected(cutEv)
	end
end

local function extractGoldAmount(raw)
	if type(raw) == "number" then return raw end
	if type(raw) == "table" then
		return tonumber(raw.Gold or raw.Amount or raw.Value or raw[1])
	end
	return nil
end

local function collectUnitNamesFromEquippedTable(tbl, outSet)
	if type(tbl) ~= "table" then return end
	for k, v in pairs(tbl) do
		if type(v) == "string" and v ~= "" and v ~= "None" then
			outSet[v] = true
		elseif type(v) == "table" then
			local nm = v.Name or v.UnitName or v.Unit or v.Id
			if type(nm) == "string" and nm ~= "" and nm ~= "None" then
				outSet[nm] = true
			else
				collectUnitNamesFromEquippedTable(v, outSet)
			end
		elseif type(k) == "string" and v == true and k ~= "None" then
			outSet[k] = true
		end
	end
end

local function parseUnitUpgradeEntry(nameHint, val, reqTable, currentGold)
	local unitName = nil
	if type(nameHint) == "string" and nameHint ~= "" then
		unitName = nameHint
	elseif type(val) == "table" then
		unitName = val.Name or val.UnitName or val.Unit
	elseif type(val) == "string" and val ~= "" then
		unitName = val
	end
	if type(unitName) ~= "string" or unitName == "" or unitName == "None" then return nil end

	local lvl, exp, reqExp, reqGold = nil, nil, nil, nil
	local explicitlyReady = nil
	if type(val) == "table" then
		if val.Owned == false or val.IsUnlocked == false then return nil end
		lvl = tonumber(val.Level or val.Lvl or val.Tier)
		exp = tonumber(val.Exp or val.EXP or val.Xp or val.XP or val.Copies or val.Amount or val.Count or val.Progress)
		reqExp = tonumber(val.ExpNeeded or val.NeededExp or val.RequiredExp or val.MaxExp or val.CopiesNeeded or val.NeededCopies)
		reqGold = tonumber(val.GoldNeeded or val.NeededGold or val.GoldCost or val.UpgradeCost or val.Cost or val.Gold)
		if val.CanUpgrade == true or val.Upgradeable == true then explicitlyReady = true
		elseif val.CanUpgrade == false or val.Maxed == true or val.IsMax == true then explicitlyReady = false end
	end

	-- Cross-reference GetExpAndGoldNeededUnitsInfo() if available
	if type(reqTable) == "table" then
		local entry = reqTable[unitName] or (lvl and (reqTable[lvl] or reqTable[tostring(lvl)]))
		if type(entry) == "table" then
			if lvl and type(entry[lvl]) == "table" then entry = entry[lvl] end
			if reqExp == nil then
				reqExp = tonumber(entry.Exp or entry.EXP or entry.ExpNeeded or entry.NeededExp or entry.Copies or entry.Amount or entry[1])
			end
			if reqGold == nil then
				reqGold = tonumber(entry.Gold or entry.GoldNeeded or entry.NeededGold or entry.Cost or entry[2])
			end
		end
	end

	if explicitlyReady == false then return nil end
	if (reqExp ~= nil and reqExp >= 99999999) or (reqGold ~= nil and reqGold >= 99999999) then
		return nil
	end
	if reqExp ~= nil and reqExp > 0 and exp ~= nil and exp < reqExp then
		return nil
	end
	if reqGold ~= nil and reqGold > 0 and currentGold ~= nil and currentGold < reqGold then
		return nil
	end
	return { name = unitName, lvl = lvl, exp = exp, reqExp = reqExp, reqGold = reqGold }
end

local function upgradeAllReadyUnits()
	if State.upgradeRunning then return 0, false end
	local ev = getEvents()
	local upgRem = ev and ev:FindFirstChild("UpgradeUnit")
	if not (upgRem and upgRem:IsA("RemoteEvent")) then return 0, false end

	State.upgradeRunning = true
	local totalUpgraded = 0

	pcall(function()
		if Config.skipUpgradeCutscene then
			syncSkipUpgradeCutscene(true)
		end

		local getAdv = ev:FindFirstChild("GetUnitsAdvancedInfo")
		local getReq = ev:FindFirstChild("GetExpAndGoldNeededUnitsInfo")
		local getGold = ev:FindFirstChild("GetGoldInfo")
		local getEqU = ev:FindFirstChild("GetUnitsEquippedInfo")
		local getEqB = ev:FindFirstChild("GetBossesEquippedInfo")

		local advData, reqData, currentGold = nil, nil, nil
		if getAdv and getAdv:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getAdv:InvokeServer() end)
			if ok and type(r) == "table" then advData = r end
		end
		if getReq and getReq:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getReq:InvokeServer() end)
			if ok and type(r) == "table" then reqData = r end
		end
		if getGold and getGold:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getGold:InvokeServer() end)
			if ok then currentGold = extractGoldAmount(r) end
		end

		local equippedSet = {}
		if getEqU and getEqU:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getEqU:InvokeServer() end)
			if ok then collectUnitNamesFromEquippedTable(r, equippedSet) end
		end
		if getEqB and getEqB:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getEqB:InvokeServer() end)
			if ok then collectUnitNamesFromEquippedTable(r, equippedSet) end
		end

		local candidates = {}
		local seen = {}
		local function addCandidate(entry)
			if not (entry and entry.name) or seen[entry.name] then return end
			if Config.upgradeEquippedOnly and next(equippedSet) ~= nil and not equippedSet[entry.name] then
				return
			end
			seen[entry.name] = true
			candidates[#candidates + 1] = entry
		end

		if type(advData) == "table" then
			-- Support both flat map { Barb = {...} } and nested { Units = {...}, Bosses = {...} }
			local buckets = {}
			if type(advData.Units) == "table" then buckets[#buckets + 1] = advData.Units end
			if type(advData.Bosses) == "table" then buckets[#buckets + 1] = advData.Bosses end
			if #buckets == 0 then buckets[1] = advData end
			for _, b in ipairs(buckets) do
				for k, v in pairs(b) do
					local parsed = parseUnitUpgradeEntry(type(k) == "string" and k or nil, v, reqData, currentGold)
					if parsed then addCandidate(parsed) end
				end
			end
		end

		-- Fallback: if equipped-only is ON or advData schema was empty, check equipped units directly
		if #candidates == 0 and next(equippedSet) ~= nil then
			for uName in pairs(equippedSet) do
				addCandidate({ name = uName })
			end
		end

		for _, c in ipairs(candidates) do
			if State.unloaded then break end
			-- Support multi-level upgrades per unit (up to 6 levels in one sweep)
			for _ = 1, 6 do
				if State.unloaded then break end
				local beforeAck = State.upgradeAckCount
				pcall(function() upgRem:FireServer(c.name) end)
				-- Wait briefly for server confirmation (UpdateStatsAfterUpgrade / UpgradeCutscene)
				local confirmed = false
				local t0 = os.clock()
				while (os.clock() - t0) < 0.28 do
					if State.upgradeAckCount > beforeAck then
						confirmed = true
						break
					end
					task.wait(0.03)
				end
				if confirmed then
					totalUpgraded = totalUpgraded + 1
					task.wait(0.08)
				else
					break
				end
			end
		end
	end)

	State.upgradeRunning = false
	return totalUpgraded, true
end

-- === FEATURE 7: SMART WAVE SPAWN PRESETS (INDEPENDENT COOLDOWNS + FULL ENERGY + 0-COST SAFE!) ===
local WaveBot = {
	waveNum = 1,
	waveSpawned = {},
	pendingSpawnUntil = {},
	preSpawnEnergy = {},
	tryCheck = {},
	failedAtEnergy = {},
	lastObservedEnergy = -1,
	lastAnyFireAt = 0,
	lastFiredUnit = nil,
	unitCdUntil = {},
	unitCdLastPing = {},
	unitMaxCd = {},
	liveCost = {},   -- Authoritative live match cost (GetSlotUnitsStats / GUI / confirmed spawn)
	baseCost = {},   -- Base cost from UnitStats (may be discounted by runes/skill tree)
	statsLoaded = false,
	fetchingSlots = false,
	equippedSlots = {},
	bossSlotUnit = nil,
	lastSlotsFetch = 0,
	lastTick = 0,
}

function WaveBot.normKey(s)
	return string.lower(tostring(s or "")):gsub("[%s_%-]", "")
end

-- Returns: cost (number or nil), tier ("live" | "base" | "unknown")
function WaveBot.getUnitCost(uName)
	if not uName then return nil, "unknown" end
	if WaveBot.liveCost[uName] ~= nil then
		return WaveBot.liveCost[uName], "live"
	end
	if WaveBot.baseCost[uName] ~= nil then
		return WaveBot.baseCost[uName], "base"
	end
	return nil, "unknown"
end

function WaveBot.extractCostFromTable(tbl)
	if type(tbl) ~= "table" then return nil end
	for _, k in ipairs({ "Cost", "EnergyCost", "Energy", "SpawnCost", "UnitCost", "SummonCost", "DeployCost", "EnergyRequired" }) do
		local v = tonumber(tbl[k])
		if v ~= nil and v >= 0 and v <= 100 then
			return v
		end
	end
	for k, v in pairs(tbl) do
		if type(v) == "number" and v >= 0 and v <= 100 then
			local kl = string.lower(tostring(k))
			if kl == "cost" or kl:find("energy", 1, true) or kl:find("spawncost", 1, true) or kl:find("summoncost", 1, true) then
				if not kl:find("upgrade", 1, true) and not kl:find("gold", 1, true) and not kl:find("ability", 1, true) then
					return v
				end
			end
		end
	end
	return nil
end

function WaveBot.extractCdFromTable(tbl)
	if type(tbl) ~= "table" then return nil end
	for _, k in ipairs({ "Cooldown", "SpawnCooldown", "Cd", "CD", "SpawnCD" }) do
		local v = tonumber(tbl[k])
		if v ~= nil and v > 0 and v <= 300 then
			return v
		end
	end
	return nil
end

function WaveBot.loadUnitCostsFromStats()
	WaveBot.statsLoaded = true
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local usMod = mods and mods:FindFirstChild("UnitStats")
		if not (usMod and usMod:IsA("ModuleScript")) then return end
		local us = require(usMod)
		if type(us) ~= "table" then return end
		local all = (type(us.GetAllStats) == "function") and us.GetAllStats() or nil
		if type(all) == "table" then
			for unitName, uData in pairs(all) do
				if type(uData) == "table" then
					local uKey = tostring(unitName)
					local cost = WaveBot.extractCostFromTable(uData)
					if cost ~= nil then
						WaveBot.baseCost[uKey] = cost
					end
					local cd = WaveBot.extractCdFromTable(uData)
					if cd ~= nil then
						WaveBot.unitMaxCd[uKey] = cd
					end
				end
			end
		end
	end)
end

local function readCostLabelInSlot(slotContainer)
	if not slotContainer then return nil end
	-- Pass 1: named Cost / Energy labels (skip Ability / Level / Keybind / Cooldown)
	for _, d in ipairs(slotContainer:GetDescendants()) do
		if d:IsA("TextLabel") then
			local nl = string.lower(d.Name .. " " .. (d.Parent and d.Parent.Name or ""))
			if (nl:find("cost", 1, true) or nl:find("energy", 1, true) or nl:find("price", 1, true))
				and not nl:find("ability", 1, true) and not nl:find("lvl", 1, true) and not nl:find("level", 1, true) then
				local txtL = string.lower(tostring(d.Text or ""))
				if txtL:find("free", 1, true) then
					return 0
				end
				local num = tonumber(txtL:match("^%s*(%d+)%s*$") or txtL:match("(%d+)"))
				if num ~= nil and num >= 0 and num <= 100 then
					return num
				end
			end
		end
	end
	-- Pass 2: explicit "Free" text anywhere in slot (excluding ability frames)
	for _, d in ipairs(slotContainer:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible then
			local nl = string.lower(d.Name .. " " .. (d.Parent and d.Parent.Name or ""))
			if not nl:find("ability", 1, true) then
				local txtL = string.lower(tostring(d.Text or "")):gsub("^%s+", ""):gsub("%s+$", "")
				if txtL == "free" then
					return 0
				end
			end
		end
	end
	return nil
end

function WaveBot.readCostsAndSlotsFromGui()
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	local su = pg and pg:FindFirstChild("SpawnUnits")
	if not su then return end
	local ue = su:FindFirstChild("UnitsEquipped")
	local main = (ue and ue:FindFirstChild("UnitsMainFrame")) or su
	if not main then return end
	for i = 1, 5 do
		local slot = main:FindFirstChild("Slot" .. i) or main:FindFirstChild("UnitSlot" .. i)
		if slot then
			local prof = slot:FindFirstChild("UnitProfile") or slot
			local unitName = nil
			for _, ch in ipairs(prof:GetChildren()) do
				if (ch:IsA("Frame") or ch:IsA("ImageButton") or ch:IsA("TextButton")) and ch.Visible and ch.Name ~= "Empty" and ch.Name ~= "Locked" then
					if ch.Name ~= "UICorner" and ch.Name ~= "UIStroke" and ch.Name ~= "UIPadding" and ch.Name ~= "UIListLayout" and ch.Name ~= "UIGridLayout" then
						unitName = ch.Name
						break
					end
				end
			end
			if unitName and unitName ~= "" and not WaveBot.equippedSlots[i] then
				WaveBot.equippedSlots[i] = unitName
			end
			local targetName = WaveBot.equippedSlots[i] or unitName
			if targetName then
				local gc = readCostLabelInSlot(slot)
				if gc ~= nil then WaveBot.liveCost[targetName] = gc end
			end
		end
	end
	local bSlot = main:FindFirstChild("BossSlot1") or main:FindFirstChild("BossSlot")
	if bSlot then
		local prof = bSlot:FindFirstChild("UnitProfile") or bSlot
		for _, ch in ipairs(prof:GetChildren()) do
			if (ch:IsA("Frame") or ch:IsA("ImageButton") or ch:IsA("TextButton")) and ch.Visible and ch.Name ~= "Empty" and ch.Name ~= "Locked" then
				if not WaveBot.bossSlotUnit then WaveBot.bossSlotUnit = ch.Name end
				break
			end
		end
		if WaveBot.bossSlotUnit then
			local gc = readCostLabelInSlot(bSlot)
			if gc ~= nil then WaveBot.liveCost[WaveBot.bossSlotUnit] = gc end
		end
	end
end

function WaveBot.doFetchSlotsRemote()
	local ev = getEvents()
	if ev then
		local gEqU = ev:FindFirstChild("GetUnitsEquippedInfo")
		if gEqU and gEqU:IsA("RemoteFunction") then
			local ok, res = pcall(function() return gEqU:InvokeServer() end)
			if ok and type(res) == "table" then
				table.clear(WaveBot.equippedSlots)
				for idx = 1, 5 do
					local entry = res[idx] or res[tostring(idx)] or res["Slot" .. idx]
					local nm = nil
					if type(entry) == "string" then nm = entry
					elseif type(entry) == "table" then nm = entry.Name or entry.UnitName or entry.Unit end
					if type(nm) == "string" and nm ~= "" and nm ~= "None" then
						WaveBot.equippedSlots[idx] = nm
					end
				end
			end
		end
		local gEqB = ev:FindFirstChild("GetBossesEquippedInfo")
		if gEqB and gEqB:IsA("RemoteFunction") then
			local ok, res = pcall(function() return gEqB:InvokeServer() end)
			if ok then
				WaveBot.bossSlotUnit = nil
				if type(res) == "string" and res ~= "" and res ~= "None" then
					WaveBot.bossSlotUnit = res
				elseif type(res) == "table" then
					local b1 = res[1] or res["1"] or res.Boss1 or res.Boss
					local nm = type(b1) == "string" and b1 or (type(b1) == "table" and (b1.Name or b1.UnitName or b1.Unit))
					if type(nm) == "string" and nm ~= "" and nm ~= "None" then
						WaveBot.bossSlotUnit = nm
					end
				end
			end
		end
	end
	if next(WaveBot.equippedSlots) == nil and localPlayer then
		local fu = localPlayer:GetAttribute("FollowerUnits")
		if type(fu) == "string" and fu ~= "" then
			local uPart, bPart = fu:match("^([^|]*)|?(.*)$")
			local idx = 0
			for tok in string.gmatch(uPart or "", "[^,]+") do
				idx = idx + 1
				if tok ~= "" and tok ~= "None" then WaveBot.equippedSlots[idx] = tok end
			end
			if bPart and bPart ~= "" and bPart ~= "None" and not WaveBot.bossSlotUnit then
				WaveBot.bossSlotUnit = bPart:match("^[^,]+")
			end
		end
	end
	if ev and isInMatch() then
		local gSlot = ev:FindFirstChild("GetSlotUnitsStats")
		if gSlot and gSlot:IsA("RemoteFunction") then
			local okS, sData = pcall(function() return gSlot:InvokeServer() end)
			if okS and type(sData) == "table" then
				local function ingestSlotTable(tbl)
					for k, v in pairs(tbl) do
						if type(v) == "table" then
							local uNm = (type(k) == "string" and k ~= "Units" and k ~= "Bosses" and k ~= "Slots" and k)
								or v.Name or v.UnitName or v.Unit
								or (type(k) == "number" and WaveBot.equippedSlots[k])
							local c = WaveBot.extractCostFromTable(v)
							local cd = WaveBot.extractCdFromTable(v)
							if type(uNm) == "string" and uNm ~= "" and uNm ~= "None" and (c ~= nil or cd ~= nil) then
								if c ~= nil then WaveBot.liveCost[uNm] = c end
								if cd ~= nil then WaveBot.unitMaxCd[uNm] = cd end
							elseif k == "Units" or k == "Bosses" or k == "Slots" then
								ingestSlotTable(v)
							end
						end
					end
				end
				ingestSlotTable(sData)
			end
		end
	end
	WaveBot.readCostsAndSlotsFromGui()
end

function WaveBot.refreshEquippedSlots(syncNow)
	if not WaveBot.statsLoaded then
		WaveBot.loadUnitCostsFromStats()
	end
	local now = os.clock()
	if syncNow then
		WaveBot.lastSlotsFetch = now
		WaveBot.doFetchSlotsRemote()
		return
	end
	-- Always update GUI slot labels cheaply (non-yielding!)
	WaveBot.readCostsAndSlotsFromGui()
	-- Only invoke remote slot fetch asynchronously in background, NEVER blocking WaveBot.tick()!
	if WaveBot.fetchingSlots then return end
	if next(WaveBot.equippedSlots) ~= nil and (now - WaveBot.lastSlotsFetch) < 25.0 then
		return
	end
	WaveBot.fetchingSlots = true
	WaveBot.lastSlotsFetch = now
	task.spawn(function()
		pcall(WaveBot.doFetchSlotsRemote)
		WaveBot.fetchingSlots = false
	end)
end

function WaveBot.resolveEquippedName(query)
	local qn = WaveBot.normKey(query)
	if qn == "" then return nil end
	local slotIdx = tonumber(qn:match("^slot(%d)$") or qn:match("^s(%d)$"))
	if slotIdx and WaveBot.equippedSlots[slotIdx] then
		return WaveBot.equippedSlots[slotIdx]
	end
	if (qn == "boss" or qn == "b1" or qn == "bossslot") and WaveBot.bossSlotUnit then
		return WaveBot.bossSlotUnit
	end
	for i = 1, 5 do
		local u = WaveBot.equippedSlots[i]
		if u and WaveBot.normKey(u) == qn then return u end
	end
	if WaveBot.bossSlotUnit and WaveBot.normKey(WaveBot.bossSlotUnit) == qn then
		return WaveBot.bossSlotUnit
	end
	for i = 1, 5 do
		local u = WaveBot.equippedSlots[i]
		if u and WaveBot.normKey(u):find(qn, 1, true) then return u end
	end
	if WaveBot.bossSlotUnit and WaveBot.normKey(WaveBot.bossSlotUnit):find(qn, 1, true) then
		return WaveBot.bossSlotUnit
	end
	return query
end

function WaveBot.waveCondMatches(condStr, curWave)
	local c = tostring(condStr or "*"):gsub("%s+", "")
	if c == "" or c == "*" or string.lower(c) == "all" then return true end
	local w = tonumber(curWave) or 1
	if string.lower(c) == "boss" then return w < 0 end
	local plus = tonumber(c:match("^(%-?%d+)%+$"))
	if plus then return w >= plus end
	local lo, hi = c:match("^(%-?%d+)%-(%-?%d+)$")
	if lo and hi then return w >= tonumber(lo) and w <= tonumber(hi) end
	local exact = tonumber(c)
	if exact then return w == exact end
	return false
end

function WaveBot.buildActiveWavePlan()
	local plan = {}
	local seen = {}
	local orderIdx = 0

	local function pushUnit(uName, quotaNum)
		if type(uName) ~= "string" or uName == "" or uName == "None" then return end
		if not quotaNum or quotaNum <= 0 then return end
		if seen[uName] then return end
		seen[uName] = true
		orderIdx = orderIdx + 1
		local q = (quotaNum >= 16) and 999 or math.floor(quotaNum)
		local knownCost, tier = WaveBot.getUnitCost(uName)
		plan[#plan + 1] = {
			unit = uName,
			quota = q,
			order = orderIdx,
			cost = (knownCost ~= nil) and knownCost or 1,
			costTier = tier, -- "live" | "base" | "unknown"
			maxCd = WaveBot.unitMaxCd[uName] or 0,
		}
	end

	local rawRules = tostring(Config.waveCustomRules or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if rawRules ~= "" then
		local matchedRuleStr = nil
		if rawRules:find(";", 1, true) or rawRules:find(":", 1, true) then
			for seg in string.gmatch(rawRules, "[^;]+") do
				local cond, body = seg:match("^%s*([^:]+):(.*)$")
				if cond and body then
					if WaveBot.waveCondMatches(cond, WaveBot.waveNum) then
						matchedRuleStr = body
					end
				else
					matchedRuleStr = seg
				end
			end
		else
			matchedRuleStr = rawRules
		end

		if matchedRuleStr then
			for item in string.gmatch(matchedRuleStr, "[^,]+") do
				local uRaw, qRaw = item:match("^%s*([^=:]+)[=:]([^=:]+)%s*$")
				if uRaw and qRaw then
					uRaw = uRaw:gsub("^%s+", ""):gsub("%s+$", "")
					qRaw = qRaw:gsub("^%s+", ""):gsub("%s+$", "")
					local resolved = WaveBot.resolveEquippedName(uRaw)
					local qVal = nil
					local ql = string.lower(qRaw)
					if qRaw == "*" or ql == "inf" or ql == "fill" or ql == "max" or qRaw == "∞" then
						qVal = 999
					else
						qVal = tonumber(qRaw)
					end
					if resolved and qVal and qVal > 0 then
						pushUnit(resolved, qVal)
					end
				end
			end
		end
	else
		local slotKeys = { "waveSlot1", "waveSlot2", "waveSlot3", "waveSlot4", "waveSlot5" }
		for i = 1, 5 do
			local q = tonumber(Config[slotKeys[i]]) or 0
			local u = WaveBot.equippedSlots[i]
			if u and q > 0 then
				pushUnit(u, q)
			end
		end
		local bq = tonumber(Config.waveBossSlot) or 0
		if WaveBot.bossSlotUnit and bq > 0 then
			pushUnit(WaveBot.bossSlotUnit, bq)
		end
	end
	return plan
end

function WaveBot.getEnergyValues()
	local pv = localPlayer and localPlayer:FindFirstChild("PlayerValues")
	local eObj = pv and pv:FindFirstChild("Energy")
	local mObj = pv and pv:FindFirstChild("MaxEnergy")
	local cur = (eObj and (eObj:IsA("IntValue") or eObj:IsA("NumberValue"))) and eObj.Value or 0
	local maxE = (mObj and (mObj:IsA("IntValue") or mObj:IsA("NumberValue"))) and mObj.Value or 10
	return cur, maxE
end

function WaveBot.disableNativeAutoSpawnIfNeeded()
	if not (Config.waveDisableNativeAuto and localPlayer) then return end
	local ev = getEvents()
	local setAuto = ev and ev:FindFirstChild("SetAutoSpawnSlot")
	if not (setAuto and setAuto:IsA("RemoteEvent")) then return end
	for i = 1, 5 do
		if localPlayer:GetAttribute("AutoSpawn_" .. i) == true then
			pcall(function() setAuto:FireServer(i, false) end)
		end
	end
end

function WaveBot.describeStatus()
	WaveBot.refreshEquippedSlots(true)
	local curE, maxE = WaveBot.getEnergyValues()
	local parts = { string.format("E:%d/%d W%d", curE, maxE, WaveBot.waveNum or 1) }
	for i = 1, 5 do
		local u = WaveBot.equippedSlots[i]
		if u then
			local cVal, tier = WaveBot.getUnitCost(u)
			local cost = (cVal ~= nil) and tostring(cVal) or "?"
			local q = tonumber(Config["waveSlot" .. i]) or 0
			local qs = q == 0 and "Off" or (q >= 16 and "∞" or tostring(q))
			local sp = WaveBot.waveSpawned[u] or 0
			parts[#parts + 1] = string.format("S%d:%s(E=%s[%s],%d/%s)", i, u, cost, tier:sub(1, 1), sp, qs)
		end
	end
	if WaveBot.bossSlotUnit then
		local u = WaveBot.bossSlotUnit
		local cVal, tier = WaveBot.getUnitCost(u)
		local cost = (cVal ~= nil) and tostring(cVal) or "?"
		local q = tonumber(Config.waveBossSlot) or 0
		local qs = q == 0 and "Off" or (q >= 16 and "∞" or tostring(q))
		local sp = WaveBot.waveSpawned[u] or 0
		parts[#parts + 1] = string.format("Boss:%s(E=%s[%s],%d/%s)", u, cost, tier:sub(1, 1), sp, qs)
	end
	if tostring(Config.waveCustomRules or ""):gsub("%s+", "") ~= "" then
		parts[#parts + 1] = "Custom=[" .. tostring(Config.waveCustomRules) .. "]"
	end
	return table.concat(parts, " | ")
end

function WaveBot.isUnitOffCooldown(uName, now)
	local cdEnd = WaveBot.unitCdUntil[uName] or 0
	if now >= cdEnd then return true end
	-- Fail-safe: if UpdateUnitCooldownGui stopped ticking near 0 (e.g. missed 0 packet at 2x speed), unlock cleanly
	local lastPing = WaveBot.unitCdLastPing[uName] or 0
	if lastPing > 0 and (cdEnd - lastPing) <= 0.35 and (now - lastPing) >= 0.45 then
		WaveBot.unitCdUntil[uName] = 0
		return true
	end
	return false
end

function WaveBot.tick()
	if not (Config.waveSpawnerEnabled and isInMatch()) then return end
	local now = os.clock()
	if (now - WaveBot.lastTick) < 0.10 then return end
	WaveBot.lastTick = now

	local ev = getEvents()
	local spawnRem = ev and ev:FindFirstChild("SpawnUnit")
	if not (spawnRem and spawnRem:IsA("RemoteEvent")) then return end

	WaveBot.disableNativeAutoSpawnIfNeeded()
	WaveBot.refreshEquippedSlots(false)

	local plan = WaveBot.buildActiveWavePlan()
	if #plan == 0 then return end

	local curEnergy, maxEnergy = WaveBot.getEnergyValues()
	if curEnergy ~= WaveBot.lastObservedEnergy then
		WaveBot.lastObservedEnergy = curEnergy
		table.clear(WaveBot.failedAtEnergy)
	end

	-- Resolve timed-out unconfirmed probes (if server didn't confirm within 0.50s -> not enough energy at that level)
	for uName, info in pairs(WaveBot.tryCheck) do
		if (now - info.t) >= 0.50 then
			WaveBot.failedAtEnergy[uName] = info.e
			WaveBot.tryCheck[uName] = nil
		end
	end

	local freeReadyList = {}
	local quotaList = {}
	local fillerList = {}
	local unknownZeroProbeList = {}
	local reservedEnergy = 0

	for _, entry in ipairs(plan) do
		local spawned = WaveBot.waveSpawned[entry.unit] or 0
		local isPending = (WaveBot.pendingSpawnUntil[entry.unit] or 0) > now
		local effectiveSpawned = spawned + (isPending and 1 or 0)
		local isFree = (entry.costTier ~= "unknown") and (entry.cost <= 0)
		if entry.quota < 999 then
			local rem = entry.quota - effectiveSpawned
			if rem > 0 then
				reservedEnergy = reservedEnergy + (rem * math.max(entry.cost, 0))
				if not isPending then
					if isFree then
						freeReadyList[#freeReadyList + 1] = entry
					else
						quotaList[#quotaList + 1] = entry
						if entry.costTier == "unknown" then
							unknownZeroProbeList[#unknownZeroProbeList + 1] = entry
						end
					end
				end
			end
		else
			if not isPending then
				if isFree then
					freeReadyList[#freeReadyList + 1] = entry
				else
					fillerList[#fillerList + 1] = entry
					if entry.costTier == "unknown" then
						unknownZeroProbeList[#unknownZeroProbeList + 1] = entry
					end
				end
			end
		end
	end

	local firedThisTick = 0
	local simEnergy = curEnergy

	local function fireSpawn(entry, isProbe)
		local uName = entry.unit
		firedThisTick = firedThisTick + 1
		local isolated = (firedThisTick == 1) and ((now - (WaveBot.lastAnyFireAt or 0)) >= 0.45)
		WaveBot.pendingSpawnUntil[uName] = now + 0.42
		WaveBot.preSpawnEnergy[uName] = { e = curEnergy, t = now, isolated = isolated }
		if isProbe then
			WaveBot.tryCheck[uName] = { e = curEnergy, t = now }
		end
		WaveBot.lastAnyFireAt = now
		WaveBot.lastFiredUnit = uName
		pcall(function() spawnRem:FireServer(uName) end)
	end

	-- 0. INDEPENDENTLY spawn EVERY ready 0-cost unit immediately (NO return — a fast 0-cost unit NEVER waits for a slow one!)
	for _, entry in ipairs(freeReadyList) do
		if WaveBot.isUnitOffCooldown(entry.unit, now) then
			fireSpawn(entry, false)
		end
	end

	-- 1. INDEPENDENTLY spawn EVERY ready paid Quota unit that fits in remaining energy (NO waiting for another unit's CD!)
	-- Sort only determines priority when two quota units are BOTH ready on the exact same frame.
	table.sort(quotaList, function(a, b)
		if a.maxCd ~= b.maxCd then return a.maxCd > b.maxCd end
		if a.cost ~= b.cost then return a.cost > b.cost end
		return a.order < b.order
	end)

	for _, entry in ipairs(quotaList) do
		if WaveBot.isUnitOffCooldown(entry.unit, now) then
			if simEnergy >= entry.cost then
				fireSpawn(entry, false)
				simEnergy = math.max(0, simEnergy - entry.cost)
			elseif simEnergy > 0 and entry.costTier ~= "live" and WaveBot.failedAtEnergy[entry.unit] ~= curEnergy then
				-- Base cost from UnitStats may be discounted by runes/skill tree: try once at this energy level!
				fireSpawn(entry, true)
				simEnergy = 0
			end
		end
	end

	-- 2. Spawn paid Filler (∞) units using surplus energy above reservedEnergy
	local effReserve = Config.waveReserveEnergy and math.min(reservedEnergy, maxEnergy) or 0
	for _, entry in ipairs(fillerList) do
		if WaveBot.isUnitOffCooldown(entry.unit, now) then
			if simEnergy >= entry.cost and (simEnergy - entry.cost) >= effReserve then
				fireSpawn(entry, false)
				simEnergy = math.max(0, simEnergy - entry.cost)
			end
		end
	end

	-- 3. If a planned unit STILL has completely unknown cost (e.g. GUI/Stats didn't report it), probe it ONCE at 0 energy to auto-detect 0-cost units!
	if curEnergy <= 0 and #unknownZeroProbeList > 0 then
		for _, entry in ipairs(unknownZeroProbeList) do
			if WaveBot.isUnitOffCooldown(entry.unit, now) and WaveBot.failedAtEnergy[entry.unit] ~= 0 then
				fireSpawn(entry, true)
			end
		end
	end
end

-- Hook WaveBot to exact server wave, spawn-confirm & cooldown events!
do
	local ev = getEvents()
	if ev then
		local swEv = ev:FindFirstChild("StartWave")
		if swEv and swEv:IsA("RemoteEvent") then
			addConn(swEv.OnClientEvent:Connect(function(waveNum)
				if State.unloaded then return end
				local wn = tonumber(waveNum)
				WaveBot.waveNum = wn or (WaveBot.waveNum + 1)
				table.clear(WaveBot.waveSpawned)
				table.clear(WaveBot.pendingSpawnUntil)
				table.clear(WaveBot.tryCheck)
				table.clear(WaveBot.failedAtEnergy)
				if wn == 1 then
					State.matchStartedAt = os.clock()
					State.retryPulseActive = false
					State.retryDecided = false
					WaveBot.refreshEquippedSlots(false)
				end
			end))
		end
		local confEv = ev:FindFirstChild("UnitSpawnConfirmed")
		if confEv and confEv:IsA("RemoteEvent") then
			addConn(confEv.OnClientEvent:Connect(function(unitName)
				if State.unloaded or type(unitName) ~= "string" then return end
				WaveBot.waveSpawned[unitName] = (WaveBot.waveSpawned[unitName] or 0) + 1
				WaveBot.pendingSpawnUntil[unitName] = nil
				WaveBot.tryCheck[unitName] = nil
				WaveBot.failedAtEnergy[unitName] = nil

				local pre = WaveBot.preSpawnEnergy[unitName]
				if pre and (os.clock() - pre.t) <= 1.5 then
					WaveBot.preSpawnEnergy[unitName] = nil
					-- Spawned at 0 Energy -> 100% mathematically proven 0-cost unit!
					if pre.e <= 0 then
						WaveBot.liveCost[unitName] = 0
					else
						local firedAt = pre.t
						task.delay(0.08, function()
							if State.unloaded then return end
							local curE, maxE = WaveBot.getEnergyValues()
							local delta = pre.e - curE
							if delta < 0 or delta > maxE then return end
							-- Safe learning:
							-- 1) If delta == 0 (even with concurrent spawns!), unit is GUARANTEED 0-cost!
							-- 2) If isolated (no other spawn right before/after), exact real cost = delta!
							-- 3) Downward correction is always safe (unit can never cost MORE than delta)!
							local prevKnown = WaveBot.liveCost[unitName]
							if delta == 0 then
								WaveBot.liveCost[unitName] = 0
							elseif pre.isolated and WaveBot.lastFiredUnit == unitName and WaveBot.lastAnyFireAt == firedAt then
								WaveBot.liveCost[unitName] = delta
							elseif prevKnown ~= nil and delta < prevKnown then
								WaveBot.liveCost[unitName] = delta
							end
						end)
					end
				end
			end))
		end
		local cdEv = ev:FindFirstChild("UpdateUnitCooldownGui")
		if cdEv and cdEv:IsA("RemoteEvent") then
			addConn(cdEv.OnClientEvent:Connect(function(unitName, remCd, kind, maxCd)
				if State.unloaded or type(unitName) ~= "string" then return end
				local kl = string.lower(tostring(kind or ""))
				if kl == "unit" or kl == "boss" or kl == "" then
					local sec = tonumber(remCd) or 0
					local now = os.clock()
					if sec > 0 then
						WaveBot.unitCdUntil[unitName] = now + sec
						WaveBot.unitCdLastPing[unitName] = now
					else
						WaveBot.unitCdUntil[unitName] = 0
						WaveBot.unitCdLastPing[unitName] = 0
					end
					local mc = tonumber(maxCd)
					if mc and mc > 0 then WaveBot.unitMaxCd[unitName] = mc end
				end
			end))
		end
		local restEv = ev:FindFirstChild("MatchRestarted")
		if restEv and restEv:IsA("RemoteEvent") then
			addConn(restEv.OnClientEvent:Connect(function()
				WaveBot.waveNum = 1
				table.clear(WaveBot.waveSpawned)
				table.clear(WaveBot.pendingSpawnUntil)
				table.clear(WaveBot.tryCheck)
				table.clear(WaveBot.failedAtEnergy)
				table.clear(WaveBot.unitCdUntil)
				table.clear(WaveBot.unitCdLastPing)
				State.matchId = State.matchId + 1
				State.matchStartedAt = os.clock()
				State.sawMainBaseAlive = false
				State.retryPulseActive = false
				State.retryDecided = false
				WaveBot.lastSlotsFetch = 0
			end))
		end

		-- === SAFE INSTANT VICTORY CUTSCENE SKIP + BACKGROUND AUTO-RETRY ===
		-- NEVER triggers from UpdateRetryText (which also fires on Wave 1 reset)!
		-- Triggers ONLY on true end-of-match (Main Base dead / Unit "Wiped") with >= 5s match-age guard & 1x-per-match lock!
		function WaveBot.isMainBaseAlive()
			for _, tw in ipairs(CollectionService:GetTagged("Tower")) do
				if tw and tw.Parent and tw:IsDescendantOf(Workspace) then
					local tv = (tw.Parent and tw.Parent:FindFirstChild("TowerValues")) or tw:FindFirstChild("TowerValues")
					local mb = tv and tv:FindFirstChild("IsMainBase")
					if mb and mb:IsA("BoolValue") and mb.Value == true then
						local hp = readTowerHp(tw)
						if hp == nil or hp > 0 then
							return true
						end
					end
				end
			end
			return false
		end

		State.rewardsInfoRemote = ev:FindFirstChild("GetRewardsInfo")
		State.endStatsRemote = ev:FindFirstChild("GetPlayerEndStatsInfo")

		function WaveBot.hasVisibleEndScreenGui()
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return false end
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "SpawnUnits" and g.Name ~= "MainGui" then
					local gl = string.lower(g.Name)
					if gl:find("end", 1, true) or gl:find("win", 1, true) or gl:find("vict", 1, true)
						or gl:find("reward", 1, true) or gl:find("result", 1, true) or gl:find("stat", 1, true)
						or gl:find("defeat", 1, true) or gl:find("lose", 1, true) or gl:find("over", 1, true) then
						for _, d in ipairs(g:GetDescendants()) do
							if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
								local bl = string.lower(d.Name .. " " .. (d:IsA("TextButton") and d.Text or ""))
								if bl:find("retry", 1, true) or bl:find("skip", 1, true) or bl:find("continue", 1, true) then
									return true
								end
							end
						end
					end
				end
			end
			return false
		end

		local function tryClickVictorySkipButtons()
			if not firesignal then return end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return end
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "SpawnUnits" and g.Name ~= "MainGui" then
					local gl = string.lower(g.Name)
					if gl:find("end", 1, true) or gl:find("win", 1, true) or gl:find("vict", 1, true)
						or gl:find("reward", 1, true) or gl:find("result", 1, true) or gl:find("stat", 1, true)
						or gl:find("defeat", 1, true) or gl:find("lose", 1, true) or gl:find("over", 1, true) then
						for _, d in ipairs(g:GetDescendants()) do
							if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
								local bl = string.lower(d.Name .. " " .. (d:IsA("TextButton") and d.Text or ""))
								if bl:find("skip", 1, true) or bl:find("continue", 1, true) or bl:find("retry", 1, true)
									or bl:find("click", 1, true) or bl:find("next", 1, true) or bl:find("close", 1, true)
									or d.Size.X.Scale >= 0.8 then
									pcall(firesignal, d.MouseButton1Click)
									pcall(firesignal, d.Activated)
								end
							end
						end
					end
				end
			end
		end

		function WaveBot.triggerInstantVictoryRetry(reason)
			if State.unloaded or not Config.skipVictoryAutoRetry or not isInMatch() then return end
			if State.retryPulseActive or State.retryDecided then return end
			local myMatchId = State.matchId
			if State.retryTriggeredMatchId == myMatchId then return end
			-- Hard safety guard: NEVER fire Retry within first 6 seconds of a match (prevents Wave-1 loop!)
			-- NOTE: Works for BOTH Victory (MainBase dead) AND Endless / Defeat (MainBase still alive)!
			if (os.clock() - (State.matchStartedAt or 0)) < 6.0 then return end
			if reason == "MainBaseDead" and WaveBot.isMainBaseAlive() then return end

			local retryEv = ev:FindFirstChild("Retry")
			if not (retryEv and retryEv:IsA("RemoteEvent")) then return end

			State.retryTriggeredMatchId = myMatchId
			State.retryPulseActive = true
			task.spawn(function()
				-- Brief pause so server finishes crediting Gold/SP/Crates before Retry fires
				task.wait(0.35)
				for attempt = 1, 8 do
					if State.unloaded or not Config.skipVictoryAutoRetry or not isInMatch() then break end
					if State.matchId ~= myMatchId or State.retryDecided then break end
					pcall(tryClickVictorySkipButtons)
					pcall(function() retryEv:FireServer() end)
					task.wait(attempt <= 2 and 0.65 or 0.90)
				end
				State.retryPulseActive = false
			end)
		end

		-- Genuine End-of-Match Trigger 1: server wipes all units with reason "Wiped" on victory/defeat
		local wipeHpEv = ev:FindFirstChild("UpdateUnitHp")
		if wipeHpEv and wipeHpEv:IsA("RemoteEvent") then
			addConn(wipeHpEv.OnClientEvent:Connect(function(_, _, _, _, reason)
				if State.unloaded or not Config.skipVictoryAutoRetry then return end
				if reason == "Wiped" then
					task.defer(WaveBot.triggerInstantVictoryRetry, "Wiped")
				end
			end))
		end

		local endDecEv = ev:FindFirstChild("EndVoteDecided")
		if endDecEv and endDecEv:IsA("RemoteEvent") then
			addConn(endDecEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					State.retryDecided = true
					State.retryPulseActive = false
				end
			end))
		end
	end
end

-- === FEATURE 8: AUTO-UPGRADE RUNES ===
local RuneUpg = {}

function RuneUpg.getKnownRuneSet()
	local set = {}
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local iiMod = mods and mods:FindFirstChild("ItemsInfo")
		if not (iiMod and iiMod:IsA("ModuleScript")) then return end
		local ii = require(iiMod)
		if type(ii) == "table" and type(ii.Info) == "table" then
			for itemName, info in pairs(ii.Info) do
				if type(info) == "table" and info.ItemType == "Rune" then
					set[tostring(itemName)] = true
				end
			end
		end
	end)
	return set
end

function RuneUpg.upgradeAllReadyRunes()
	if State.runeUpgradeRunning then return 0 end
	local ev = getEvents()
	local upgRem = ev and ev:FindFirstChild("UpgradeRune")
	if not (upgRem and upgRem:IsA("RemoteEvent")) then return 0 end

	State.runeUpgradeRunning = true
	local totalUpgraded = 0

	pcall(function()
		if Config.skipUpgradeCutscene then
			syncSkipUpgradeCutscene(true)
		end
		local knownRunes = RuneUpg.getKnownRuneSet()
		local getInv = ev:FindFirstChild("GetInventoryInfo")
		local getEqR = ev:FindFirstChild("GetRunesEquippedInfo")
		local getReq = ev:FindFirstChild("GetExpAndGoldNeededRunesInfo")
		local getGold = ev:FindFirstChild("GetGoldInfo")

		local invData, reqData, currentGold = nil, nil, nil
		if getInv and getInv:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getInv:InvokeServer() end)
			if ok and type(r) == "table" then invData = r end
		end
		if getReq and getReq:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getReq:InvokeServer() end)
			if ok and type(r) == "table" then reqData = r end
		end
		if getGold and getGold:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getGold:InvokeServer() end)
			if ok then currentGold = extractGoldAmount(r) end
		end

		local equippedSet = {}
		if getEqR and getEqR:IsA("RemoteFunction") then
			local ok, r = pcall(function() return getEqR:InvokeServer(localPlayer) end)
			if ok then collectUnitNamesFromEquippedTable(r, equippedSet) end
		end

		local candidates = {}
		local seen = {}
		local function addRune(entry)
			if not (entry and entry.name) or seen[entry.name] then return end
			if Config.upgradeEquippedRunesOnly and next(equippedSet) ~= nil and not equippedSet[entry.name] then
				return
			end
			seen[entry.name] = true
			candidates[#candidates + 1] = entry
		end

		if type(invData) == "table" then
			local buckets = {}
			if type(invData.Runes) == "table" then buckets[#buckets + 1] = invData.Runes end
			if type(invData.Items) == "table" then buckets[#buckets + 1] = invData.Items end
			if #buckets == 0 then buckets[1] = invData end
			for _, b in ipairs(buckets) do
				for k, v in pairs(b) do
					local nm = type(k) == "string" and k or (type(v) == "table" and (v.Name or v.Item or v.Rune))
					if type(nm) == "string" and (knownRunes[nm] or string.lower(nm):find("rune", 1, true)) then
						local parsed = parseUnitUpgradeEntry(nm, v, reqData, currentGold)
						if parsed then addRune(parsed) end
					end
				end
			end
		end

		if #candidates == 0 and next(equippedSet) ~= nil then
			for rName in pairs(equippedSet) do
				addRune({ name = rName })
			end
		end

		for _, c in ipairs(candidates) do
			if State.unloaded then break end
			for _ = 1, 6 do
				if State.unloaded then break end
				local beforeAck = State.upgradeAckCount
				pcall(function() upgRem:FireServer(c.name) end)
				local confirmed = false
				local t0 = os.clock()
				while (os.clock() - t0) < 0.28 do
					if State.upgradeAckCount > beforeAck then
						confirmed = true
						break
					end
					task.wait(0.03)
				end
				if confirmed then
					totalUpgraded = totalUpgraded + 1
					task.wait(0.08)
				else
					break
				end
			end
		end
	end)

	State.runeUpgradeRunning = false
	return totalUpgraded
end

-- === FEATURE 9: AUTO-BUY MERCHANT (EXACT ITEM FILTER — E.G. ONLY ATTACK RUNE!) ===
local MerchantBot = {
	ALL_RUNES = "All Runes (Все руны)",
	ALL_POTIONS = "All Potions (Все зелья)",
	ALL_ECHOES = "All Echoes (Все эхо)",
	itemTypes = nil,
}

function MerchantBot.loadCatalog()
	local types = {}
	local runes, echoes, potions, others = {}, {}, {}, {}
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local iiMod = mods and mods:FindFirstChild("ItemsInfo")
		if not (iiMod and iiMod:IsA("ModuleScript")) then return end
		local ii = require(iiMod)
		if type(ii) ~= "table" or type(ii.Info) ~= "table" then return end
		for name, info in pairs(ii.Info) do
			if type(info) == "table" then
				local it = tostring(info.ItemType or "")
				types[tostring(name)] = it
				if it == "Rune" then
					runes[#runes + 1] = tostring(name)
				elseif it == "Echo" then
					echoes[#echoes + 1] = tostring(name)
				elseif it == "Potion" then
					potions[#potions + 1] = tostring(name)
				elseif info.Merchant ~= nil and it ~= "MusicNote" then
					others[#others + 1] = tostring(name)
				end
			end
		end
	end)
	table.sort(runes)
	table.sort(echoes)
	table.sort(potions)
	table.sort(others)
	MerchantBot.itemTypes = types
	local values = { MerchantBot.ALL_RUNES, MerchantBot.ALL_ECHOES, MerchantBot.ALL_POTIONS }
	for _, n in ipairs(runes) do values[#values + 1] = n end
	for _, n in ipairs(echoes) do values[#values + 1] = n end
	for _, n in ipairs(potions) do values[#values + 1] = n end
	for _, n in ipairs(others) do values[#values + 1] = n end
	return values
end

function MerchantBot.isItemWanted(itemName)
	if type(itemName) ~= "string" or itemName == "" then return false end
	local wl = Config.merchantWhitelist
	if type(wl) ~= "table" or next(wl) == nil then return false end
	if wl[itemName] == true then return true end
	if not MerchantBot.itemTypes then MerchantBot.loadCatalog() end
	local it = MerchantBot.itemTypes and MerchantBot.itemTypes[itemName] or ""
	local low = string.lower(itemName)
	if wl[MerchantBot.ALL_RUNES] and (it == "Rune" or low:find("rune", 1, true)) then return true end
	if wl[MerchantBot.ALL_POTIONS] and (it == "Potion" or low:find("potion", 1, true)) then return true end
	if wl[MerchantBot.ALL_ECHOES] and (it == "Echo" or low:find("echo", 1, true)) then return true end
	for k, active in pairs(wl) do
		if active == true and type(k) == "string" and string.lower(k) == low then
			return true
		end
	end
	return false
end

function MerchantBot.isBuySuccess(res)
	if res == true then return true end
	if type(res) == "number" and res > 0 then return true end
	if type(res) == "table" then
		if res.Success == false or res.Ok == false or res.Error ~= nil then return false end
		if res.Success == true or res.Ok == true or res.Bought == true or res.Purchased == true then return true end
		return next(res) ~= nil
	end
	if type(res) == "string" and res ~= "" then
		local l = string.lower(res)
		return not (l:find("fail", 1, true) or l:find("not enough", 1, true) or l:find("sold", 1, true) or l:find("err", 1, true) or l:find("invalid", 1, true))
	end
	return false
end

function MerchantBot.buySelectedOffers()
	if State.merchantRunning then return 0, {} end
	if type(Config.merchantWhitelist) ~= "table" or next(Config.merchantWhitelist) == nil then
		return -1, {}
	end
	local ev = getEvents()
	local getOff = ev and ev:FindFirstChild("GetMerchantOffers")
	local buyOff = ev and ev:FindFirstChild("BuyMerchantOffer")
	if not (getOff and getOff:IsA("RemoteFunction") and buyOff and buyOff:IsA("RemoteFunction")) then
		return 0, {}
	end

	State.merchantRunning = true
	local boughtCount = 0
	local boughtNames = {}

	pcall(function()
		local okO, rawOffers = pcall(function() return getOff:InvokeServer() end)
		if not (okO and type(rawOffers) == "table") then return end

		local currentGold = nil
		local getGold = ev:FindFirstChild("GetGoldInfo")
		if getGold and getGold:IsA("RemoteFunction") then
			local okG, rG = pcall(function() return getGold:InvokeServer() end)
			if okG then currentGold = extractGoldAmount(rG) end
		end
		local minReserve = tonumber(Config.merchantMinGold) or 0

		local offerList = type(rawOffers.Offers) == "table" and rawOffers.Offers or rawOffers
		for k, offer in pairs(offerList) do
			if State.unloaded then break end
			if type(offer) == "table" then
				local itemName = offer.Item or offer.ItemName or offer.Name or offer.Reward or (type(k) == "string" and k or nil)
				if type(itemName) == "string" and MerchantBot.isItemWanted(itemName) then
					local soldOut = (offer.SoldOut == true) or (offer.Purchased == true) or (offer.Bought == true)
					local stock = tonumber(offer.Stock or offer.Remaining or offer.Left or offer.AmountLeft or offer.MaxPurchases)
					local boughtAlready = tonumber(offer.PurchasedCount or offer.BoughtCount) or 0
					if stock ~= nil and offer.MaxPurchases ~= nil and offer.Remaining == nil and offer.Stock == nil then
						stock = stock - boughtAlready
					end
					if not soldOut and (stock == nil or stock > 0) then
						local price = tonumber(offer.Price or offer.Cost or offer.Gold or offer.GoldCost) or 0
						local attempts = math.clamp(stock or 1, 1, 10)
						local keysToTry = {}
						local seenK = {}
						local function addK(v)
							if v ~= nil and not seenK[v] then seenK[v] = true keysToTry[#keysToTry + 1] = v end
						end
						addK(offer.Id)
						addK(offer.OfferId)
						addK(offer.Index)
						addK(k)
						addK(itemName)

						for _ = 1, attempts do
							if State.unloaded then break end
							if currentGold ~= nil and price > 0 and (currentGold - price) < minReserve then
								break
							end
							local okThis = false
							for _, keyArg in ipairs(keysToTry) do
								local okB, resB = pcall(function() return buyOff:InvokeServer(keyArg) end)
								if okB and MerchantBot.isBuySuccess(resB) then
									okThis = true
									keysToTry = { keyArg }
									break
								end
							end
							if okThis then
								boughtCount = boughtCount + 1
								boughtNames[#boughtNames + 1] = itemName
								if currentGold ~= nil and price > 0 then currentGold = currentGold - price end
								task.wait(0.12)
							else
								break
							end
						end
					end
				end
			end
		end
	end)

	State.merchantRunning = false
	return boughtCount, boughtNames
end

-- === FEATURE 10: AUTO-UPGRADE SKILL TREE (REMEMBERS TARGET/LAST SKILL & AUTO-SPENDS SP!) ===
local SkillBot = {}

function SkillBot.loadSkillList()
	local list = {}
	local seen = {}
	local function addS(nm)
		if type(nm) == "string" and nm ~= "" and not seen[nm] then
			seen[nm] = true
			list[#list + 1] = nm
		end
	end
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local stMod = mods and mods:FindFirstChild("SkillTreeInfo")
		if not (stMod and stMod:IsA("ModuleScript")) then return end
		local st = require(stMod)
		if type(st) ~= "table" then return end
		if type(st.Info) == "table" then
			for k, v in pairs(st.Info) do
				if type(k) == "string" then addS(k)
				elseif type(v) == "table" and type(v.Name) == "string" then addS(v.Name) end
			end
		end
		if type(st.Config) == "table" then
			if type(st.Config.MaxEnergyUpgrade) == "string" then addS(st.Config.MaxEnergyUpgrade) end
			if type(st.Config.SlotUpgrades) == "table" then
				for _, v in pairs(st.Config.SlotUpgrades) do addS(v) end
			end
			if type(st.Config.SlotBoosts) == "table" then
				for k in pairs(st.Config.SlotBoosts) do addS(k) end
			end
		end
	end)
	table.sort(list)
	table.insert(list, 1, "None")
	return list
end

function SkillBot.getAvailableSP()
	local ev = getEvents()
	local spRf = ev and ev:FindFirstChild("GetSPInfo")
	if spRf and spRf:IsA("RemoteFunction") then
		local ok, r = pcall(function() return spRf:InvokeServer() end)
		if ok then
			if type(r) == "number" then return r end
			if type(r) == "table" then return tonumber(r.SP or r.Sp or r.Points or r.Amount or r[1]) or 0 end
		end
	end
	return nil
end

function SkillBot.trySpendOnce(skillName)
	if type(skillName) ~= "string" or skillName == "" or skillName == "None" then return false end
	local ev = getEvents()
	local upgSt = ev and ev:FindFirstChild("UpgradeSkillTreeUpgrade")
	if not (upgSt and upgSt:IsA("RemoteEvent")) then return false end
	local beforeAck = State.skillAckCount
	pcall(function() upgSt:FireServer(skillName) end)
	local t0 = os.clock()
	while (os.clock() - t0) < 0.35 do
		if State.skillAckCount > beforeAck then
			return true
		end
		task.wait(0.03)
	end
	return false
end

function SkillBot.spendAllAvailableSP()
	if State.skillUpgradeRunning then return 0 end
	local targets = {}
	if type(Config.skillTreeTarget) == "string" and Config.skillTreeTarget ~= "" and Config.skillTreeTarget ~= "None" then
		targets[#targets + 1] = Config.skillTreeTarget
	end
	if type(Config.skillTreeBackup) == "string" and Config.skillTreeBackup ~= "" and Config.skillTreeBackup ~= "None" and Config.skillTreeBackup ~= Config.skillTreeTarget then
		targets[#targets + 1] = Config.skillTreeBackup
	end
	if #targets == 0 then return 0 end

	State.skillUpgradeRunning = true
	local spent = 0
	pcall(function()
		local sp = SkillBot.getAvailableSP()
		if sp ~= nil and sp <= 0 then return end
		local maxTries = sp and math.min(sp, 10) or 5
		for _, skillName in ipairs(targets) do
			if State.unloaded then break end
			for _ = 1, maxTries do
				if State.unloaded then break end
				if SkillBot.trySpendOnce(skillName) then
					spent = spent + 1
					task.wait(0.10)
				else
					break
				end
			end
		end
	end)
	State.skillUpgradeRunning = false
	return spent
end

-- Hook SkillTree confirmation & SP gain + Merchant restock watcher!
do
	local ev = getEvents()
	if ev then
		State.skillUpgradeRemote = ev:FindFirstChild("UpgradeSkillTreeUpgrade")
		local upgStDone = ev:FindFirstChild("UpgradedSkillTreeUpgrade")
		if upgStDone and upgStDone:IsA("RemoteEvent") then
			addConn(upgStDone.OnClientEvent:Connect(function()
				if not State.unloaded then
					State.skillAckCount = State.skillAckCount + 1
				end
			end))
		end
		local spEv = ev:FindFirstChild("UpdatePlayerSP")
		if spEv and spEv:IsA("RemoteEvent") then
			addConn(spEv.OnClientEvent:Connect(function()
				if not State.unloaded and Config.autoUpgradeSkillTree then
					State.pendingSkillSpendAt = os.clock() + 0.5
				end
			end))
		end
		local invAfter = ev:FindFirstChild("UpdateInventoryAfterUpgrade")
		if invAfter and invAfter:IsA("RemoteEvent") then
			addConn(invAfter.OnClientEvent:Connect(function()
				if not State.unloaded then State.upgradeAckCount = State.upgradeAckCount + 1 end
			end))
		end
	end
	if localPlayer then
		addConn(localPlayer:GetAttributeChangedSignal("MerchantRestockAt"):Connect(function()
			if not State.unloaded and Config.autoBuyMerchant then
				State.pendingMerchantAt = os.clock() + 1.0
			end
		end))
		addConn(localPlayer:GetAttributeChangedSignal("Alert_Merchant"):Connect(function()
			if not State.unloaded and Config.autoBuyMerchant and localPlayer:GetAttribute("Alert_Merchant") == true then
				State.pendingMerchantAt = os.clock() + 0.8
			end
		end))
	end
end

-- Periodic gameplay, wave-spawner, auto-crate, auto-upgrade, merchant & skill-tree loop
task.spawn(function()
	local lastUpgradeAt = 0
	local lastRuneAt = 0
	local lastMerchantAt = 0
	local lastSkillAt = 0
	local lastHpTick = 0
	while not State.unloaded do
		local now = os.clock()

		if Config.waveSpawnerEnabled and isInMatch() then
			pcall(WaveBot.tick)
		end

		if (now - lastHpTick) >= 0.24 then
			lastHpTick = now
			if Config.exactTowerHp then
				pcall(refreshTowerHpLabels)
			elseif next(State.towerHpLabels) ~= nil then
				clearTowerHpLabels()
			end

			if Config.skipVictoryAutoRetry and isInMatch() then
				if State.pendingEndMatchReason then
					local rsn = State.pendingEndMatchReason
					State.pendingEndMatchReason = nil
					WaveBot.triggerInstantVictoryRetry(rsn)
				elseif WaveBot.isMainBaseAlive then
					local baseAlive = WaveBot.isMainBaseAlive()
					if baseAlive then
						State.sawMainBaseAlive = true
					elseif State.sawMainBaseAlive and not State.retryDecided and not State.retryPulseActive then
						WaveBot.triggerInstantVictoryRetry("MainBaseDead")
					end
				end
				if not State.retryDecided and not State.retryPulseActive and (now - (State.matchStartedAt or 0)) >= 8.0 and WaveBot.hasVisibleEndScreenGui and WaveBot.hasVisibleEndScreenGui() then
					WaveBot.triggerInstantVictoryRetry("EndScreenGui")
				end
			end

			if Config.autoAbilities and isInMatch() then
				pcall(runAutoAbilitiesTick)
			end

			if Config.autoUpgradeUnits and isInLobby() and not State.upgradeRunning then
				local dueCrate = (State.pendingUpgradeAfterCrateAt > 0 and now >= State.pendingUpgradeAfterCrateAt)
				if dueCrate or (now - lastUpgradeAt) >= 3.5 then
					if not Config.autoUpgradeRunes then State.pendingUpgradeAfterCrateAt = 0 end
					lastUpgradeAt = now
					task.spawn(upgradeAllReadyUnits)
				end
			end

			if Config.autoUpgradeRunes and isInLobby() and not State.runeUpgradeRunning then
				local dueCrate = (State.pendingUpgradeAfterCrateAt > 0 and now >= State.pendingUpgradeAfterCrateAt)
				if dueCrate or (now - lastRuneAt) >= 4.0 then
					State.pendingUpgradeAfterCrateAt = 0
					lastRuneAt = now
					task.spawn(RuneUpg.upgradeAllReadyRunes)
				end
			end

			if Config.autoBuyMerchant and isInLobby() and not State.merchantRunning then
				local dueMerch = (State.pendingMerchantAt > 0 and now >= State.pendingMerchantAt)
				if dueMerch or (now - lastMerchantAt) >= 8.0 then
					State.pendingMerchantAt = 0
					lastMerchantAt = now
					task.spawn(function()
						local cnt, names = MerchantBot.buySelectedOffers()
						if cnt > 0 then
							notifyUser("Merchant", T("merch_bought") .. table.concat(names, ", "), "shopping-bag", 4)
						end
					end)
				end
			end

			if Config.autoUpgradeSkillTree and not State.skillUpgradeRunning then
				local dueSp = (State.pendingSkillSpendAt > 0 and now >= State.pendingSkillSpendAt)
				if dueSp or (now - lastSkillAt) >= 6.0 then
					State.pendingSkillSpendAt = 0
					lastSkillAt = now
					task.spawn(function()
						local spent = SkillBot.spendAllAvailableSP()
						if spent > 0 then
							notifyUser("Skill Tree", T("skill_done") .. tostring(spent), "sparkles", 3.5)
						end
					end)
				end
			end
		end

		task.wait(0.08)
	end
end)

-- === TD-ORIENTED STATIC SNAPSHOT (SKIP EndStats + INSPECT LOBBY NOTES & TOWER HP!) ===
local DATA_MODULE_KEYWORDS = {
	"unit", "tower", "enemy", "mob", "wave", "map", "stage", "level", "shop", "banner",
	"gacha", "crate", "ability", "skill", "upgrade", "config", "data", "stat", "info",
	"catalog", "database", "setting", "reward", "quest", "mode", "difficult", "cost",
	"trait", "buff", "status", "effect", "perk", "deck", "loadout", "economy", "item",
}

local SKIP_MODULE_KEYWORDS = {
	"controller", "client", "handler", "manager", "ui", "gui", "vfx", "fx", "sound",
	"audio", "camera", "anim", "input", "knit", "promise", "trove", "signal", "maid",
	"janitor", "fusion", "roact", "react", "vide", "profile", "cmdr", "topbar", "endstats",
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

		add("=== [REVERSE TOWER DEFENSE SCANNER v2.6 | WindUI] ===")
		add(string.format("PlaceId=%d | GameId=%d | NcSpy=%s | FnSpy=%s | Players=%d",
			game.PlaceId, game.GameId, tostring(State.ncHookActive), tostring(State.fnHookActive), #Players:GetPlayers()))

		-- 1. PLAYER DATA
		add("\n=== 1. PLAYER DATA & ATTRIBUTES ===")
		if localPlayer then
			add("  LocalPlayer: " .. localPlayer.Name .. fmtAttrs(localPlayer))
			local lim = { n = 0 }
			dumpValueTree(localPlayer, "  ", 0, out, lim)
		end
		task.wait()

		-- 2. ALL REMOTES (RS + WS + PlayerGui)
		add("\n=== 2. REMOTES (RS + WS + PLAYERGUI) ===")
		local remotesList = {}
		local scanned = 0
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		for _, root in ipairs(pg and { ReplicatedStorage, Workspace, pg } or { ReplicatedStorage, Workspace }) do
			for _, d in ipairs(root:GetDescendants()) do
				scanned = scanned + 1
				if scanned % 350 == 0 then task.wait() end
				if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
					remotesList[#remotesList + 1] = string.format("  [%s] %s%s", d.ClassName, d:GetFullName(), fmtAttrs(d))
				end
			end
		end
		add(string.format("  Total Remotes Found: %d", #remotesList))
		table.sort(remotesList)
		for i = 1, math.min(#remotesList, 145) do add(remotesList[i]) end
		task.wait()

		-- 3. TD MODULE DATABASES
		add("\n=== 3. TD MODULE DATABASES ===")
		if Config.dumpModules then
			local dumped = 0
			for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
				if dumped >= 30 then break end
				if d:IsA("ModuleScript") and shouldSafeRequireModule(d) then
					local okR, res = pcall(require, d)
					if okR then
						dumped = dumped + 1
						add("  MOD " .. d:GetFullName() .. " -> " .. summarizeModuleTable(res))
					end
					if dumped % 5 == 0 then task.wait() end
				end
			end
		end
		task.wait()

		-- 4. FIRST TOWER & LOBBY NOTES AUDIT
		add("\n=== 4. TOWER HP & LOBBY NOTES AUDIT ===")
		local towers = CollectionService:GetTagged("Tower")
		add("  Tagged Towers: " .. tostring(#towers))
		if towers[1] then
			local tw = towers[1]
			add("  Sample Tower: " .. tw:GetFullName() .. fmtAttrs(tw))
			if tw.Parent then add("  Tower Parent: " .. tw.Parent:GetFullName() .. fmtAttrs(tw.Parent)) end
			local lim = { n = 0 }
			dumpValueTree(tw, "    ", 0, out, lim)
			if tw.Parent then dumpValueTree(tw.Parent, "    (P) ", 0, out, lim) end
		end
		-- Inspect SettingsInfo.CrateSpeedBig full Options & UnitStats abilities
		pcall(function()
			local mods = ReplicatedStorage:FindFirstChild("Modules")
			local siMod = mods and mods:FindFirstChild("SettingsInfo")
			if siMod and siMod:IsA("ModuleScript") then
				local si = require(siMod)
				if type(si) == "table" and type(si.ByName) == "table" and si.ByName.CrateSpeedBig then
					add("  SettingsInfo.CrateSpeedBig = " .. serializeVal(si.ByName.CrateSpeedBig, 0))
				end
			end
			local cat = loadUnitAbilityCatalog()
			local abDump = {}
			for un, lst in pairs(cat) do
				local names = {}
				for _, a in ipairs(lst) do
					names[#names + 1] = string.format("%s[%s r=%s]", a.ability, tostring(a.kind), tostring(getEffectiveAbilityRange(un, a)))
				end
				abDump[#abDump + 1] = un .. "={" .. table.concat(names, ",") .. "}"
			end
			table.sort(abDump)
			add("  UnitAbilities (" .. tostring(#abDump) .. "): " .. table.concat(abDump, " | "))
			-- Dump exact raw UnitStats for ability units so all range/CD field names are visible
			local usMod = mods and mods:FindFirstChild("UnitStats")
			if usMod and usMod:IsA("ModuleScript") then
				local us = require(usMod)
				local all = type(us) == "table" and type(us.GetAllStats) == "function" and us.GetAllStats()
				if type(all) == "table" then
					for un in pairs(cat) do
						if all[un] then
							add("    UnitStats[" .. un .. "] = " .. serializeVal(all[un], 0))
						end
					end
				end
			end
		end)
		-- Audit Upgrade & Gold schemas (helps verify Auto-Upgrade Units fields)
		pcall(function()
			local evS = getEvents()
			if not evS then return end
			local gGold = evS:FindFirstChild("GetGoldInfo")
			if gGold and gGold:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gGold:InvokeServer() end)
				if ok then add("  GetGoldInfo() = " .. serializeVal(r, 0)) end
			end
			local gEqU = evS:FindFirstChild("GetUnitsEquippedInfo")
			if gEqU and gEqU:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gEqU:InvokeServer() end)
				if ok then add("  GetUnitsEquippedInfo() = " .. serializeVal(r, 0)) end
			end
			local gAdv = evS:FindFirstChild("GetUnitsAdvancedInfo")
			if gAdv and gAdv:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gAdv:InvokeServer() end)
				if ok then add("  GetUnitsAdvancedInfo() = " .. serializeVal(r, 1)) end
			end
			local gReq = evS:FindFirstChild("GetExpAndGoldNeededUnitsInfo")
			if gReq and gReq:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gReq:InvokeServer() end)
				if ok then add("  GetExpAndGoldNeededUnitsInfo() = " .. serializeVal(r, 1)) end
			end
			local gMerch = evS:FindFirstChild("GetMerchantOffers")
			if gMerch and gMerch:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gMerch:InvokeServer() end)
				if ok then add("  GetMerchantOffers() = " .. serializeVal(r, 0)) end
			end
			local gRuneReq = evS:FindFirstChild("GetExpAndGoldNeededRunesInfo")
			if gRuneReq and gRuneReq:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gRuneReq:InvokeServer() end)
				if ok then add("  GetExpAndGoldNeededRunesInfo() = " .. serializeVal(r, 1)) end
			end
			local gSlotS = evS:FindFirstChild("GetSlotUnitsStats")
			if gSlotS and gSlotS:IsA("RemoteFunction") and isInMatch() then
				local ok, r = pcall(function() return gSlotS:InvokeServer() end)
				if ok then add("  GetSlotUnitsStats() = " .. serializeVal(r, 1)) end
			end
			add("  WaveBot Plan = " .. WaveBot.describeStatus())
			local gSp = evS:FindFirstChild("GetSPInfo")
			if gSp and gSp:IsA("RemoteFunction") then
				local ok, r = pcall(function() return gSp:InvokeServer() end)
				if ok then add("  GetSPInfo() = " .. serializeVal(r, 0)) end
			end
		end)
		local notes = findLobbyMusicNotes()
		add("  Lobby MusicNotes Found: " .. tostring(#notes))
		if #notes > 0 then
			add("  Sample Note: " .. notes[1]:GetFullName() .. fmtAttrs(notes[1]))
			for _, d in ipairs(notes[1]:GetDescendants()) do
				if d:IsA("TouchTransmitter") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("RemoteEvent") then
					add("    NoteInteract: " .. d.ClassName .. " on " .. d.Parent:GetFullName())
				end
			end
		end

		if #State.errorLog > 0 then
			add("\n=== 5. CONSOLE WARNINGS/ERRORS (" .. tostring(#State.errorLog) .. " unique) ===")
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
		parts[#parts + 1] = "=== [REVERSE TOWER DEFENSE LIVE LOG v2.6] ==="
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
	ScanUI.status.Text = string.format("Ready | Live: %d unique (%d dupes cut) | Nc=%s Fn=%s -> COPY LOG",
		#State.liveLogs, State.liveDupesTotal, tostring(State.ncHookActive), tostring(State.fnHookActive))
	return full
end

-- === WINDUI LOADER & BRIDGE (NO CURSOR/CAMERA LOCK!) ===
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
		warn("[Reverse TD] Failed to load WindUI:", tostring(err))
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

notifyUser = function(title, content, icon, duration)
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

-- Hotkeys for Quick Upgrades (works directly in-game without opening the menu!)
addConn(UIS.InputBegan:Connect(function(inp, gp)
	if gp or State.unloaded or UIS:GetFocusedTextBox() then return end
	if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if Config.upgradeUnitsKey and inp.KeyCode == Config.upgradeUnitsKey then
		task.spawn(function()
			local cnt = upgradeAllReadyUnits()
			notifyUser("Upgrade", cnt > 0 and (T("upg_done") .. tostring(cnt)) or T("upg_none"), cnt > 0 and "arrow-up-circle" or "info", 3)
		end)
	elseif Config.upgradeRunesKey and inp.KeyCode == Config.upgradeRunesKey then
		task.spawn(function()
			local cnt = RuneUpg.upgradeAllReadyRunes()
			notifyUser("Runes", cnt > 0 and (T("rune_done") .. tostring(cnt)) or T("rune_none"), cnt > 0 and "arrow-up-circle" or "info", 3)
		end)
	end
end))

-- Watch manual Skill Tree upgrades to auto-remember Target Skill!
addConn(RunService.Heartbeat:Connect(function()
	if State.unloaded then return end
	local remSkill = State.pendingRememberedSkill
	if remSkill then
		State.pendingRememberedSkill = nil
		if Config.skillTreeRememberLast and Config.skillTreeTarget ~= remSkill then
			Config.skillTreeTarget = remSkill
			syncWindUIFromConfig()
			notifyUser("Skill Tree", T("skill_rem_msg") .. remSkill, "sparkles", 3)
		end
	end
end))

local function isWindWindowOpen()
	local w = activeWindow
	if not w then return false end
	if type(w.Closed) == "boolean" then return not w.Closed end
	if type(w.Opened) == "boolean" then return w.Opened end
	local ui = w.UIElements
	local m = ui and (ui.Main or ui.MainFrame or ui.Window)
	if m and typeof(m) == "Instance" and m:IsA("GuiObject") then
		if not m.Visible then return false end
		if m:IsA("CanvasGroup") and m.GroupTransparency > 0.95 then return false end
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

-- Instant Crate Loot Toast (shows rolled drops cleanly when crate animation is skipped!)
do
	local function extractDropName(item)
		if type(item) == "string" then return item end
		if type(item) == "table" then
			return tostring(item.Name or item.Unit or item.UnitName or item.Item or item.ItemName or item.Reward or item[1] or "?")
		end
		return tostring(item)
	end

	State.ourCrateToastFn = function(...)
		if State.unloaded or not Config.skipCrateAnim then return end
		local args = { ... }
		local plr, drops, crateName, count = nil, nil, nil, nil
		for _, a in ipairs(args) do
			if typeof(a) == "Instance" and a:IsA("Player") then
				if plr == nil then plr = a end
			elseif type(a) == "table" and drops == nil then
				drops = a
			elseif type(a) == "string" and crateName == nil then
				crateName = a
			elseif type(a) == "number" and count == nil then
				count = a
			end
		end
		if plr ~= nil and plr ~= localPlayer then return end

		pcall(function()
			if localPlayer then
				localPlayer:SetAttribute("CrateOpeningBusy", false)
				localPlayer:SetAttribute("OwnCratesOpening", 0)
			end
		end)

		local summary = ""
		local totalDrops = 0
		if type(drops) == "table" then
			local counts = {}
			local order = {}
			if #drops > 0 then
				for _, item in ipairs(drops) do
					local nm = extractDropName(item)
					local qty = (type(item) == "table" and tonumber(item.Amount or item.Count or item.Quantity)) or 1
					if not counts[nm] then
						counts[nm] = qty
						order[#order + 1] = nm
					else
						counts[nm] = counts[nm] + qty
					end
					totalDrops = totalDrops + qty
				end
			else
				for k, v in pairs(drops) do
					local nm = type(k) == "string" and k or extractDropName(v)
					local qty = type(v) == "number" and v or ((type(v) == "table" and tonumber(v.Amount or v.Count or v.Quantity)) or 1)
					if not counts[nm] then
						counts[nm] = qty
						order[#order + 1] = nm
					else
						counts[nm] = counts[nm] + qty
					end
					totalDrops = totalDrops + qty
				end
			end
			local parts = {}
			for _, nm in ipairs(order) do
				parts[#parts + 1] = string.format("%dx %s", counts[nm], nm)
			end
			summary = table.concat(parts, ", ")
		end

		if summary == "" and crateName ~= nil then
			summary = tostring(crateName)
		end
		if summary ~= "" then
			local showCount = count or (totalDrops > 0 and totalDrops or 1)
			local title = string.format("%s x%s", tostring(crateName or "Crate"), tostring(showCount))
			notifyUser(title, summary, "box", 6.5)
			print("[Reverse TD Crate Drop] " .. title .. ": " .. summary)
		end
		if Config.autoUpgradeUnits or Config.autoUpgradeRunes then
			State.pendingUpgradeAfterCrateAt = os.clock() + 0.65
		end
	end
	State.ourProtectedFns[State.ourCrateToastFn] = true

	State.ourUpgradeToastFn = function(kind, targetName)
		if State.unloaded then return end
		State.upgradeAckCount = State.upgradeAckCount + 1
		if Config.skipUpgradeCutscene then
			local label = tostring(targetName or kind or "Unit")
			notifyUser("Upgrade", T("upg_upgraded") .. label, "arrow-up-circle", 3.5)
			print("[Reverse TD Upgrade] " .. tostring(kind) .. ": " .. label)
		end
	end
	State.ourProtectedFns[State.ourUpgradeToastFn] = true

	local ev = getEvents()
	local crateEv = ev and ev:FindFirstChild("CrateOpened")
	if crateEv and crateEv:IsA("RemoteEvent") then
		ensureOurCrateToastConnected(crateEv)
	end

	-- Upgrade confirmation tracker + Instant Upgrade Toast (when cutscene is skipped!)
	local statsUpgEv = ev and ev:FindFirstChild("UpdateStatsAfterUpgrade")
	if statsUpgEv and statsUpgEv:IsA("RemoteEvent") then
		addConn(statsUpgEv.OnClientEvent:Connect(function()
			if State.unloaded then return end
			State.upgradeAckCount = State.upgradeAckCount + 1
		end))
	end
	local upgCutEv = ev and ev:FindFirstChild("UpgradeCutscene")
	if upgCutEv and upgCutEv:IsA("RemoteEvent") then
		ensureOurUpgradeToastConnected(upgCutEv)
	end
end

-- === START LIVE TD REMOTE SPY ===
local function startLiveScanner()
	stopLiveScanner()
	clearLiveLogs()
	State.liveActive = true
	scanWin.Visible = true
	setScannerCompact(true)
	setMenuOpen(false)
	ScanUI.status.Text = "LIVE ON (Nc+Fn Spy + UI + Spawns) | RightShift -> COPY LOG"

	runTdSnapshotAsync(nil)

	local hookedRemotes = {}
	local function hookIncomingRemote(inst)
		if not (inst and inst:IsA("RemoteEvent")) or hookedRemotes[inst] then return end
		hookedRemotes[inst] = true
		local spyCb = function(...)
			if not (State.liveActive and Config.spyIncoming) then return end
			if checkRemoteSpam(inst, "IN") then return end
			local argc = select("#", ...)
			local argStr = formatArgsList({ ... }, argc)
			local ok, fn = pcall(function() return inst:GetFullName() end)
			local rName = ok and fn or inst.Name
			local sig = "IN_RE|" .. rName .. "|" .. argStr:gsub("%d+%.?%d*", "N")
			liveLog(string.format("[IN_RE] %s(%s)", rName, argStr), sig)
		end
		State.ourProtectedFns[spyCb] = true
		table.insert(State.liveConns, inst.OnClientEvent:Connect(spyCb))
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

	local hookedBtns = {}
	local function hookGuiButton(btn)
		if not (btn and (btn:IsA("TextButton") or btn:IsA("ImageButton"))) or hookedBtns[btn] then return end
		if btn:IsDescendantOf(screenGui) then return end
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
			if g.Name ~= GUI_NAME and g.Name ~= "WindUI" then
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
					or low:find("mob", 1, true) or low:find("map", 1, true) or low:find("diff", 1, true) then
					watchSpawnFolder(ch, "WS." .. ch.Name)
				end
			end
		end
	end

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

	task.spawn(function()
		local lastFlush = os.clock()
		while State.liveActive and not State.unloaded do
			ScanUI.status.Text = string.format("LIVE ON | Events: %d (Dupes cut: %d) | Nc=%s Fn=%s | COPY LOG",
				#State.liveLogs, State.liveDupesTotal, tostring(State.ncHookActive), tostring(State.fnHookActive))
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
	ScanUI.status.Text = "Scanning..."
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
		syncSkipCrateAnim(Config.skipCrateAnim)
		syncSkipUpgradeCutscene(Config.skipUpgradeCutscene)
		syncShiftLockGuard()
		if Config.exactTowerHp then refreshTowerHpLabels() else clearTowerHpLabels() end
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
				elseif k == "merchantWhitelist" and type(v) == "table" then
					local map = {}
					for mk, mv in pairs(v) do
						if mv == true then map[mk] = true
						elseif type(mv) == "string" then map[mv] = true end
					end
					Config.merchantWhitelist = map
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
		Size = UDim2.fromOffset(600, 430),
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
		Window:Tag({ Title = "v2.6 Public", Color = Color3.fromHex("#30ff6a") })
	end)

	-- 1. COMBAT & ABILITIES
	local tabCombat = Window:Tab({ Title = T("tab_combat"), Icon = "swords" })
	do
		local secWave = tabCombat:Section({ Title = T("sec_wave_spawner"), Opened = true })
		FnUI.bindToggle(secWave, T("opt_wave_enable"), "waveSpawnerEnabled", function(v)
			if v then
				WaveBot.refreshEquippedSlots(true)
				WaveBot.disableNativeAutoSpawnIfNeeded()
			end
		end)
		FnUI.bindToggle(secWave, T("opt_wave_reserve"), "waveReserveEnergy")
		FnUI.bindToggle(secWave, T("opt_wave_no_native"), "waveDisableNativeAuto")
		FnUI.bindToggle(secWave, T("opt_skip_victory"), "skipVictoryAutoRetry")
		for si = 1, 5 do
			FnUI.bindSlider(secWave, string.format(T("opt_wave_slot"), si), 1, 0, 16, "waveSlot" .. si)
		end
		FnUI.bindSlider(secWave, T("opt_wave_boss"), 1, 0, 16, "waveBossSlot")
		local inpWaveRules = secWave:Input({
			Title = T("opt_wave_custom"),
			Value = tostring(Config.waveCustomRules or ""),
			Placeholder = T("opt_wave_custom_ph"),
			Callback = function(txt)
				if isUiSyncGuarded() then return end
				Config.waveCustomRules = tostring(txt or "")
			end,
		})
		FnUI.regSync(function()
			if inpWaveRules and type(inpWaveRules.Set) == "function" then
				inpWaveRules:Set(tostring(Config.waveCustomRules or ""))
			end
		end)
		secWave:Button({
			Title = T("opt_wave_check"),
			Icon = "list",
			Callback = function()
				task.spawn(function()
					notifyUser("Wave Plan", WaveBot.describeStatus(), "list", 6)
				end)
			end,
		})

		local secAb = tabCombat:Section({ Title = T("sec_abilities"), Opened = false })
		FnUI.bindToggle(secAb, T("opt_auto_abilities"), "autoAbilities")
		FnUI.bindToggle(secAb, T("opt_smart_heal"), "smartHealMode")
		FnUI.bindSlider(secAb, T("opt_heal_pct"), 1, 5, 90, "healHpPct")
		FnUI.bindSlider(secAb, T("opt_status_stacks"), 1, 1, 80, "minStatusStacks")
		FnUI.bindToggle(secAb, T("opt_auto_offense"), "autoOffenseAbilities")

		local secHp = tabCombat:Section({ Title = T("sec_tower_hp"), Opened = true })
		FnUI.bindToggle(secHp, T("opt_exact_tower_hp"), "exactTowerHp", function(v)
			if v then refreshTowerHpLabels() else clearTowerHpLabels() end
		end)
		FnUI.bindToggle(secHp, T("opt_anti_afk"), "antiAfk")
	end

	-- 2. LOBBY & CRATES
	local tabLobby = Window:Tab({ Title = T("tab_lobby"), Icon = "package" })
	do
		local secNotes = tabLobby:Section({ Title = T("sec_notes"), Opened = true })
		secNotes:Button({
			Title = T("opt_collect_notes"),
			Icon = "music",
			Callback = function()
				task.spawn(function()
					local ok, msg = collectAllMusicNotes()
					notifyUser("Music Notes", msg, ok and "check" or "alert-triangle", 3.5)
				end)
			end,
		})

		local secCrates = tabLobby:Section({ Title = T("sec_crates"), Opened = true })
		FnUI.bindToggle(secCrates, T("opt_crate_skip_anim"), "skipCrateAnim", syncSkipCrateAnim)

		local secUpg = tabLobby:Section({ Title = T("sec_upgrades"), Opened = true })
		FnUI.bindToggle(secUpg, T("opt_upg_skip_cutscene"), "skipUpgradeCutscene", syncSkipUpgradeCutscene)
		FnUI.bindToggle(secUpg, T("opt_upg_equipped_only"), "upgradeEquippedOnly")
		secUpg:Button({
			Title = T("opt_upg_now"),
			Icon = "arrow-up-circle",
			Callback = function()
				task.spawn(function()
					local cnt = upgradeAllReadyUnits()
					notifyUser("Upgrade", cnt > 0 and (T("upg_done") .. tostring(cnt)) or T("upg_none"), cnt > 0 and "arrow-up-circle" or "info", 3.5)
				end)
			end,
		})
		local kbUpg = secUpg:Keybind({
			Title = T("opt_upg_key"),
			Value = Config.upgradeUnitsKey and Config.upgradeUnitsKey.Name or "None",
			Callback = function(v)
				if isUiSyncGuarded() then return end
				Config.upgradeUnitsKey = FnUI.parseKeybindArg(v)
			end,
		})
		FnUI.regSync(function()
			if kbUpg and type(kbUpg.Set) == "function" then
				kbUpg:Set(Config.upgradeUnitsKey and Config.upgradeUnitsKey.Name or "None")
			end
		end)
		FnUI.bindToggle(secUpg, T("opt_upg_auto"), "autoUpgradeUnits")
		FnUI.bindToggle(secUpg, T("opt_upg_runes_eq"), "upgradeEquippedRunesOnly")
		secUpg:Button({
			Title = T("opt_upg_runes_now"),
			Icon = "sparkles",
			Callback = function()
				task.spawn(function()
					local cnt = RuneUpg.upgradeAllReadyRunes()
					notifyUser("Runes", cnt > 0 and (T("rune_done") .. tostring(cnt)) or T("rune_none"), cnt > 0 and "sparkles" or "info", 3.5)
				end)
			end,
		})
		local kbRuneUpg = secUpg:Keybind({
			Title = T("opt_upg_runes_key"),
			Value = Config.upgradeRunesKey and Config.upgradeRunesKey.Name or "None",
			Callback = function(v)
				if isUiSyncGuarded() then return end
				Config.upgradeRunesKey = FnUI.parseKeybindArg(v)
			end,
		})
		FnUI.regSync(function()
			if kbRuneUpg and type(kbRuneUpg.Set) == "function" then
				kbRuneUpg:Set(Config.upgradeRunesKey and Config.upgradeRunesKey.Name or "None")
			end
		end)
		FnUI.bindToggle(secUpg, T("opt_upg_runes_auto"), "autoUpgradeRunes")

		local secMerch = tabLobby:Section({ Title = T("sec_merchant"), Opened = false })
		local merchCatalog = MerchantBot.loadCatalog()
		local function getMerchSelectedArr()
			local out = {}
			for k, v in pairs(Config.merchantWhitelist) do
				if v == true then out[#out + 1] = k end
			end
			table.sort(out)
			return out
		end
		FnUI.bindDropdown(secMerch, {
			Title = T("opt_merch_items"),
			Values = merchCatalog,
			Multi = true,
			AllowNone = true,
		}, getMerchSelectedArr, function(sel)
			Config.merchantWhitelist = {}
			if type(sel) == "table" then
				for k, v in pairs(sel) do
					if v == true then Config.merchantWhitelist[k] = true
					elseif type(v) == "string" then Config.merchantWhitelist[v] = true end
				end
			end
		end)
		FnUI.bindSlider(secMerch, T("opt_merch_mingold"), 250, 0, 50000, "merchantMinGold")
		secMerch:Button({
			Title = T("opt_merch_buy_now"),
			Icon = "shopping-bag",
			Callback = function()
				task.spawn(function()
					local cnt, names = MerchantBot.buySelectedOffers()
					if cnt == -1 then
						notifyUser("Merchant", T("merch_empty"), "alert-triangle", 3)
					elseif cnt > 0 then
						notifyUser("Merchant", T("merch_bought") .. table.concat(names, ", "), "shopping-bag", 4)
					else
						notifyUser("Merchant", T("merch_none"), "info", 3)
					end
				end)
			end,
		})
		FnUI.bindToggle(secMerch, T("opt_merch_auto"), "autoBuyMerchant")

		local secSkill = tabLobby:Section({ Title = T("sec_skilltree"), Opened = false })
		local skillChoices = SkillBot.loadSkillList()
		FnUI.bindDropdown(secSkill, { Title = T("opt_skill_target"), Values = skillChoices },
			function() return Config.skillTreeTarget or "None" end,
			function(val) Config.skillTreeTarget = tostring(val or "None") end)
		FnUI.bindDropdown(secSkill, { Title = T("opt_skill_backup"), Values = skillChoices },
			function() return Config.skillTreeBackup or "None" end,
			function(val) Config.skillTreeBackup = tostring(val or "None") end)
		FnUI.bindToggle(secSkill, T("opt_skill_remember"), "skillTreeRememberLast")
		secSkill:Button({
			Title = T("opt_skill_now"),
			Icon = "sparkles",
			Callback = function()
				task.spawn(function()
					local spent = SkillBot.spendAllAvailableSP()
					notifyUser("Skill Tree", spent > 0 and (T("skill_done") .. tostring(spent)) or T("skill_none"), spent > 0 and "sparkles" or "info", 3.5)
				end)
			end,
		})
		FnUI.bindToggle(secSkill, T("opt_skill_auto"), "autoUpgradeSkillTree")

		local secAch = tabLobby:Section({ Title = T("sec_achiev"), Opened = false })
		secAch:Button({
			Title = T("opt_claim_achiev"),
			Icon = "award",
			Callback = function()
				task.spawn(function()
					local cnt = claimAllReadyAchievements()
					notifyUser("Achievements", T("achiev_done") .. tostring(cnt), "award", 3)
				end)
			end,
		})
	end

	-- 3. SCANNER & REMOTE SPY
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

		local secFilt = tabScan:Section({ Title = T("sec_spy_filters"), Opened = false })
		FnUI.bindToggle(secFilt, T("opt_spy_out"), "spyOutgoing")
		FnUI.bindToggle(secFilt, T("opt_spy_in"), "spyIncoming")
		FnUI.bindToggle(secFilt, T("opt_spy_ui"), "spyUiClicks")
		FnUI.bindToggle(secFilt, T("opt_spy_spawn"), "spySpawns")
		FnUI.bindToggle(secFilt, T("opt_spy_stats"), "spyStats")
		FnUI.bindToggle(secFilt, T("opt_dump_modules"), "dumpModules")
		FnUI.bindToggle(secFilt, T("opt_ignore_spam"), "ignoreSpamRemotes")
	end

	-- 4. SETTINGS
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

	-- 5. CREDITS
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

	pcall(function() tabCombat:Select() end)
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
	ENV.__CsRtdFnHandler = nil
	stopLiveScanner()
	clearTowerHpLabels()
	if State.origBoundKeysObj and State.origBoundKeysObj.Parent and State.origBoundKeysVal ~= nil then
		pcall(function() State.origBoundKeysObj.Value = State.origBoundKeysVal end)
	end
	if State.ourCrateToastConn then pcall(function() State.ourCrateToastConn:Disconnect() end) State.ourCrateToastConn = nil end
	if State.ourUpgradeToastConn then pcall(function() State.ourUpgradeToastConn:Disconnect() end) State.ourUpgradeToastConn = nil end
	syncSkipCrateAnim(false)
	syncSkipUpgradeCutscene(false)


	for name in pairs(State.renderSteps) do
		pcall(function() RunService:UnbindFromRenderStep(name) end)
	end
	table.clear(State.renderSteps)

	if activeWindow then
		pcall(function() activeWindow:Destroy() end)
		activeWindow = nil
	end
	if screenGui and screenGui.Parent then screenGui:Destroy() end

	for _, c in ipairs(State.connections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(State.connections)
	table.clear(State.pendingNcQueue)
	table.clear(State.spamWindowStart)
	table.clear(State.spamWindowCount)
	table.clear(State.mutedSpamRemotes)
	table.clear(State.unitHpMap)
	table.clear(State.abilityCdUntil)
end

-- === STARTUP ===
do
	local autoName = CfgSys.getAuto()
	if autoName and autoName ~= "" then
		CfgSys.load(autoName, true, nil, true)
		print("[Reverse TD] Auto-loaded config:", autoName)
	end
	rebuildWindUI(false)
	task.defer(function()
		if not State.unloaded then
			CfgSys.applyAll()
		end
	end)
	task.delay(2.0, function()
		if not State.unloaded then
			if Config.skipCrateAnim then syncSkipCrateAnim(true) end
			if Config.skipUpgradeCutscene then syncSkipUpgradeCutscene(true) end
			syncShiftLockGuard()
		end
	end)
end

print("[Reverse TD v2.6 | WindUI] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
