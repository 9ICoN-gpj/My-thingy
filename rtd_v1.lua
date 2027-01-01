local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__CsRtdCleanup then
	pcall(ENV.__CsRtdCleanup)
end
if ENV.__CsRtdXmasCleanup then
	pcall(ENV.__CsRtdXmasCleanup)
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
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")

local LOBBY_PLACE_ID = 97517793711454

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)
local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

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
		tab_autofarm = "Автофарм и ТП",
		sec_autofarm = "Полный Автофарм и Auto-Rejoin",
		sec_teleports = "Телепорты в Лобби (1 клик)",
		sec_telegram = "Telegram Уведомления и Watchdog",

		opt_full_autofarm = "Включить Полный Автофарм (Лобби → Матч → Retry)",
		opt_af_map = "Карта для авто-входа",
		opt_af_diff = "Сложность для авто-входа",
		opt_af_private = "Создавать приватную комнату (Private / Соло)",
		opt_af_prompt_sec = "Таймер выбора в Лобби (ДА / НЕТ, сек)",
		opt_af_rejoin = "Auto-Rejoin при вылете / кике Roblox",
		opt_af_speed = "Авто-включать AutoReady и 2x скорость в матче",
		opt_af_enter_now = "Войти в выбранный матч сейчас",
		opt_af_show_prompt = "Показать окно «Автофарм ДА/НЕТ»",

		opt_tp_play = "ТП к выбору режимов (Play — свободный пад)",
		opt_tp_play_near = "ТП возле острова игр (без входа на пад)",
		opt_tp_merchant = "ТП к Торговцу (Merchant)",
		opt_tp_craft = "ТП к Крафту (Craft)",
		opt_tp_lb = "ТП к Таблице лидеров",
		opt_tp_well = "ТП к Колодцу желаний (Well)",

		opt_tg_enable = "Включить уведомления в Telegram",
		opt_tg_token = "Bot Token (от @BotFather)",
		opt_tg_token_ph = "123456789:AAH...",
		opt_tg_chatid = "Твой Chat ID (цифрами)",
		opt_tg_chatid_ph = "Например: 123456789",
		opt_tg_quiet = "Тихие обычные сообщения (звук ТОЛЬКО на тревоги, кики и итог)",
		opt_tg_notify_reports = "Показывать: периодические отчёты фарма (раз в N мин)",
		opt_tg_notify_stall = "Показывать: тревоги застоя (Фарм стоит / Анти-столб)",
		opt_tg_notify_disc = "Показывать: кик / вылет Roblox",
		opt_tg_notify_match = "Показывать: вход в Лобби и старт матча",
		opt_tg_notify_merchant = "Показывать: покупки у Торговца",
		opt_tg_notify_end = "Показывать: итоговый отчёт при выходе из игры / выгрузке",
		opt_tg_stall = "Тревога, если нет наград/волн (мин, 0=Выкл)",
		opt_tg_stall_max = "Анти-спам: макс. тревог за 1 застой (шт.)",
		opt_stall_rejoin = "Анти-столб: авто-перезаход при застое (мин, 0=Выкл)",
		opt_tg_report = "Отчёт фарма каждые (мин, 0=Выкл)",
		opt_hc_url = "Healthchecks.io Ping URL (контроль краша — ставь Period 1м / Grace 1м)",
		opt_hc_url_ph = "https://hc-ping.com/... (необязательно)",
		opt_tg_test = "Отправить тест в Telegram (проверить звук)",
		opt_tg_report_now = "Отправить точный отчёт фарма сейчас",
		opt_tg_reset_session = "Сбросить счётчик сессии (начать подсчёт с 0)",
		tg_session_reset = "Счётчик сессии фарма сброшен!",
		tg_test_msg = "🔔 Reverse TD v3.17 — Тест уведомления со звуком! Бот на связи.",
		tg_rep_title = "📊 Reverse TD — Отчёт фарма",
		tg_rep_manual = "📊 Reverse TD — Текущий отчёт",
		tg_rep_end = "🏁 Reverse TD — Итоги сессии",
		tg_lbl_match = "Матч",
		tg_lbl_lobby = "Лобби",
		tg_lbl_session = "Сессия",
		tg_lbl_idle = "Тишина",
		tg_lbl_min = "мин",
		tg_lbl_wave = "Волна",
		tg_lbl_matches = "Матчей",
		tg_lbl_endless_round = "Раунд",
		tg_lbl_rounds_cleared = "Пройдено кругов",
		tg_lbl_best = "рекорд",
		tg_lbl_gold = "Монеты",
		tg_lbl_total = "Всего",
		tg_lbl_crates = "Ящики локаций",
		tg_lbl_rune_crates = "Ящики рун",
		tg_lbl_echoes = "Эхо",
		tg_lbl_evo = "Эволюции",
		tg_lbl_snowballs = "Снежки",

		tab_xmas = "Ивент (Подарки)",
		sec_xmas_tp = "Новогодние подарки и ТП (Лобби)",
		sec_xmas_auto = "Авто-сбор подарков",
		sec_xmas_esp = "Подсветка подарков (ESP) и HUD",
		sec_xmas_info = "Сводка наград и Дамп",
		opt_xmas_move = "Способ перемещения к подаркам",
		opt_xmas_speed = "Скорость Safe Fly (st/s)",
		opt_xmas_sel = "Выбрать подарок из списка",
		btn_xmas_tp_near = "ТП к ближайшему подарку",
		btn_xmas_tp_sel = "ТП к выбранному подарку",
		btn_xmas_open_near = "Открыть ближайший (OpenChristmasGift)",
		btn_xmas_collect_all = "Собрать ВСЕ активные подарки",
		btn_xmas_test_rem = "Тест: открыть удалённо (без ТП)",
		btn_xmas_refresh = "Обновить список подарков",
		opt_xmas_auto = "Авто-сбор новых подарков в Лобби (AFK)",
		opt_xmas_before_match = "Забирать подарки перед авто-входом в матч",
		opt_xmas_inc_static = "Включать статичные (MerchantIsland)",
		opt_xmas_return = "Возвращаться обратно после сбора",
		opt_xmas_delay = "Пауза перед открытием (с)",
		opt_xmas_esp_on = "Включить ESP подарков",
		opt_xmas_esp_style = "Стиль ESP подарков",
		opt_xmas_esp_dist = "Показывать дистанцию до подарков",
		opt_xmas_esp_tracer = "Линия до ближайшего подарка",
		opt_xmas_col_rand = "Цвет рандомных подарков",
		opt_xmas_col_stat = "Цвет статичных подарков",
		opt_xmas_show_open = "Показывать открытые статичные",
		opt_xmas_hud_on = "Плавающий HUD подарков и снежков",
		opt_xmas_hud_lobby = "Показывать Xmas HUD только в Лобби",
		opt_xmas_hud_compact = "Компактный Xmas HUD",
		btn_xmas_hud_reset = "Сбросить позицию Xmas HUD",
		btn_xmas_dump = "Сделать полный дамп ивента (rtd_xmas_dump.txt)",
		xmas_lbl_snow = "СНЕЖКИ",
		xmas_lbl_wait = "ЖДУТ",
		xmas_lbl_stat = "СТАТ.",
		xmas_lbl_near = "БЛИЖАЙШИЙ",
		xmas_lbl_none = "нет подарков",
		xmas_lbl_open = "открыто",
		xmas_new_gift = "В Лобби появился новый подарок!",
		xmas_no_gifts = "Активных подарков сейчас нет",
		xmas_busy = "Уже идёт сбор подарков...",
		xmas_dump_ok = "Дамп сохранён в workspace/rtd_xmas_dump.txt и скопирован!",
		xmas_dir_n = "прямо", xmas_dir_ne = "спереди-справа", xmas_dir_e = "справа", xmas_dir_se = "сзади-справа",
		xmas_dir_s = "сзади", xmas_dir_sw = "сзади-слева", xmas_dir_w = "слева", xmas_dir_nw = "спереди-слева",
		tg_kick_title = "🚨 ВЫЛЕТ / КИК ИЗ ROBLOX!",
		tg_kick_reason = "Причина",
		tg_kick_rejoin_on = "🔄 Пробую Auto-Rejoin в Лобби...",
		tg_kick_rejoin_off = "Auto-Rejoin выключен.",
		tg_stall_title = "🚨 ФАРМ СТОИТ",
		tg_stall_rejoin_at = "Авто-реконнект на",
		tg_stall_lobby_retry = "🔄 Анти-столб: застрял в Лобби (%d мин) — пробую снова зайти в %s (%s)...",
		tg_stall_rejoining = "🔄 АНТИ-СТОЛБ: фарм стоит %d мин — перезахожу в игру (→ %s • %s)!",
		tg_lobby_loaded = "🏠 Загрузился в Лобби. Авто-вход в %s (%s) через %dс...",
		tg_match_active = "⚔️ В матче! Авто-фарм активен (%s • %s)",
		tg_launching = "🚀 Автофарм: запускаю %s → %s (%s)...",
		tg_launch_fail = "🚨 АВТОФАРМ: не удалось запустить %s (%s) из Лобби!",
		tg_priv_room = "приватную комнату",
		tg_pub_room = "публичную комнату",
		tg_merch_msg = "🛍️ Торговец: куплено %s",

		opt_wave_strict_first = "Сначала квота, потом добив (танки выходят первыми!)",
		opt_wave_profile = "Настраиваемая волна (Per-Wave автопилот)",
		opt_wave_prof_en = "Вкл. отдельное правило для этой волны",
		opt_wave_copy_def = "Скопировать настройки из Default в эту волну",
		opt_wave_reset_prof = "Сбросить слоты этой волны в 0",
		wf_def = "Все волны (По умолчанию)",
		wf_w1 = "Волна 1",
		wf_w2 = "Волна 2",
		wf_w3 = "Волна 3",
		wf_w4 = "Волна 4",
		wf_w5 = "Волна 5",
		wf_w6p = "Волны 6+ (Endless)",
		wf_boss = "Волна Босса (-1)",

		prompt_title = "ПОЛНЫЙ АВТОФАРМ",
		prompt_yes = "ДА • СТАРТ",
		prompt_no = "НЕТ • ОТМЕНА",
		prompt_wait = "Авто-вход через %dс...",
		prompt_cancelled = "Авто-вход отменён на этот заход в Лобби.",
		tp_ok = "Телепорт выполнен: ",
		tp_not_lobby = "Телепорты работают только в Лобби.",
		tg_test_ok = "Отправлено в Telegram!",
		tg_no_cfg = "Сначала введи Bot Token и Chat ID!",
		tab_combat = "Бой и Абилки",
		tab_lobby = "Лобби и Торговец",
		tab_scanner = "Сканер и Spy",
		tab_settings = "Настройки",
		tab_credits = "Авторы",

		sec_wave_spawner = "Сетап спавна по волнам (Авто-фарм)",
		sec_abilities = "Умные авто-абилки юнитов и босса",
		sec_tower_hp = "Точное HP башен и Anti-AFK",
		sec_notes = "Секретные ноты (Лобби)",
		sec_upgrades = "Авто-улучшение юнитов и рун",
		sec_merchant = "Торговец (Быстрая авто-скупка)",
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
		opt_auto_skip_end = "Авто-пропуск ожидания (Skip / клики в Endless, БЕЗ Next-сложности)",
		opt_skip_victory = "Авто-Retry на обычных сложностях (всегда Повтор, НЕ дальше)",
		opt_endless_defeat_retry = "В Endless: при Поражении/Сдаче → Retry / Лобби (бесконечный фарм)",
		opt_endless_target_rounds = "Умный Endless: кругов до авто-Surrender (0=Выкл, напр. 3)",
		opt_auto_abilities = "Включить авто-абилки",
		opt_smart_heal = "Умный хил (ждать раненых союзников в радиусе)",
		opt_heal_pct = "Порог HP для умного хила (%)",
		opt_status_stacks = "Мин. стаков статуса для абилок (Cursed Gaze и др.)",
		opt_auto_offense = "Умные атакующие и бафф-абилки (авто-дальность + стаки)",
		opt_exact_tower_hp = "Точное числовое HP над башнями (цифрами)",
		opt_anti_afk = "Anti-AFK (защита от кика за 20 мин)",

		opt_collect_notes = "Собрать все 10 музыкальных нот (1 клик)",
		opt_upg_skip_cutscene = "Пропуск катсцены улучшения (без UpgradeScene)",
		opt_upg_equipped_only = "Улучшать только экипированных юнитов и босса",
		opt_upg_now = "Улучшить всех готовых юнитов сейчас",
		opt_upg_key = "Клавиша быстрого улучшения юнитов",
		opt_upg_auto = "Авто-улучшение юнитов в Лобби",
		opt_upg_runes_eq = "Улучшать только экипированные руны",
		opt_upg_runes_now = "Улучшить все готовые руны сейчас",
		opt_upg_runes_key = "Клавиша быстрого улучшения рун",
		opt_upg_runes_auto = "Авто-улучшение рун в Лобби",
		opt_merch_items = "Что покупать у Торговца (точный выбор)",
		opt_merch_mingold = "Не тратить ниже запаса золота",
		opt_merch_buy_now = "Скупить выбранное у Торговца сейчас",
		opt_merch_auto = "Авто-скупка у Торговца (Лобби + Матч/Endless)",
		merch_all_items = "Все товары (Скупать всё)",
		merch_all_runes = "Все руны",
		merch_all_echoes = "Все эхо",
		merch_all_potions = "Все зелья",
		merch_all_evo = "Все материалы эволюций",
		merch_all_crates = "Все ящики",
		opt_auto_achiev_lobby = "Авто-забор достижений при входе в Лобби",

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
		cfg_import_ph = "Вставь JSON (или пусто → из буфера)...",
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

		lbl_none = "Нет",
		wind_loaded = "Reverse TD v3.17 загружен! Меню: ",
		scan_copied = "Лог скопирован и сохранён в workspace/rtd_diag.txt",
		scan_cleared = "Лог очищен.",
		notes_not_lobby = "Зайди в лобби, чтобы собрать 10 нот.",
		notes_done = "Сбор нот завершён! Обработано: ",
		achiev_done = "Авто-забрано достижений: ",
		upg_done = "Улучшение завершено. Прокачано: ",
		upg_none = "Нет юнитов, готовых к улучшению (или не хватает золота).",
		upg_upgraded = "Улучшено: ",
		rune_done = "Улучшение рун завершено. Прокачано: ",
		rune_none = "Нет рун, готовых к улучшению (или не хватает золота).",
		merch_bought = "Куплено у Торговца: ",
		merch_none = "У Торговца нет выбранных товаров в наличии (или не хватает золота).",
		merch_empty = "Сначала выбери нужные товары в списке Торговца.",

		cred_by = "Разработчик",
		cred_l1 = "Скрипт и TD-сканер для Reverse Tower Defense от 9icon.",
		cred_l2 = "Умный Endless, сетапы спавна по волнам, авто-абилки, авто-скупка у Торговца, точные отчёты в Telegram и Remote Spy.",
		cred_copy_tg = "Скопировать Telegram (@mi_sonik)",
		cred_copied = "Скопировано: ",
	},
	en = {
		tab_autofarm = "Auto-Farm & TP",
		sec_autofarm = "Full Auto-Farm & Auto-Rejoin",
		sec_teleports = "Lobby Teleports (1-Click)",
		sec_telegram = "Telegram Alerts & Watchdog",

		opt_full_autofarm = "Enable Full Auto-Farm (Lobby → Match → Retry)",
		opt_af_map = "Target Map for Auto-Join",
		opt_af_diff = "Target Difficulty for Auto-Join",
		opt_af_private = "Create Private Room (Solo / Private)",
		opt_af_prompt_sec = "Lobby Startup Prompt Countdown (YES / NO, sec)",
		opt_af_rejoin = "Auto-Rejoin on Roblox Kick / Disconnect",
		opt_af_speed = "Auto-Enable AutoReady & 2x Speed in Match",
		opt_af_enter_now = "Join Selected Match Now",
		opt_af_show_prompt = "Show 'Auto-Farm YES/NO' Prompt",

		opt_tp_play = "TP to Matchmaking (Play — Empty Pad)",
		opt_tp_play_near = "TP Near Play Island (No Pad Auto-Join)",
		opt_tp_merchant = "TP to Merchant",
		opt_tp_craft = "TP to Craft",
		opt_tp_lb = "TP to Leaderboards",
		opt_tp_well = "TP to Well of Wishes",

		opt_tg_enable = "Enable Telegram Notifications",
		opt_tg_token = "Bot Token (from @BotFather)",
		opt_tg_token_ph = "123456789:AAH...",
		opt_tg_chatid = "Your Chat ID (numbers)",
		opt_tg_chatid_ph = "Example: 123456789",
		opt_tg_quiet = "Silent Routine Messages (Sound ONLY on Alerts, Kicks & Summary)",
		opt_tg_notify_reports = "Send: Periodic Farm Reports (Every N min)",
		opt_tg_notify_stall = "Send: Stall Alerts (Farm Stuck / Anti-Stall)",
		opt_tg_notify_disc = "Send: Roblox Kick / Disconnect Alerts",
		opt_tg_notify_match = "Send: Lobby Return & Match Start Notices",
		opt_tg_notify_merchant = "Send: Merchant Purchase Notices",
		opt_tg_notify_end = "Send: Final Session Summary on Game Leave / Unload",
		opt_tg_stall = "Stall Alert If No Rewards/Waves (min, 0=Off)",
		opt_tg_stall_max = "Anti-Spam: Max Alerts per Stall Incident",
		opt_stall_rejoin = "Anti-Stall: Auto-Rejoin After Idle (min, 0=Off)",
		opt_tg_report = "Farm Report Every (min, 0=Off)",
		opt_hc_url = "Healthchecks.io Ping URL (Crash Watch — set Period 1m / Grace 1m)",
		opt_hc_url_ph = "https://hc-ping.com/... (optional)",
		opt_tg_test = "Send Test Message to Telegram (Check Sound)",
		opt_tg_report_now = "Send Exact Farm Report Now",
		opt_tg_reset_session = "Reset Session Counter (Start From 0)",
		tg_session_reset = "Farm session counter reset!",
		tg_test_msg = "🔔 Reverse TD v3.17 — Sound test notification! Bot is online.",
		tg_rep_title = "📊 Reverse TD — Farm Report",
		tg_rep_manual = "📊 Reverse TD — Live Report",
		tg_rep_end = "🏁 Reverse TD — Session Summary",
		tg_lbl_match = "Match",
		tg_lbl_lobby = "Lobby",
		tg_lbl_session = "Session",
		tg_lbl_idle = "Idle",
		tg_lbl_min = "min",
		tg_lbl_wave = "Wave",
		tg_lbl_matches = "Matches",
		tg_lbl_endless_round = "Round",
		tg_lbl_rounds_cleared = "Rounds cleared",
		tg_lbl_best = "best",
		tg_lbl_gold = "Gold",
		tg_lbl_total = "Total",
		tg_lbl_crates = "Map Crates",
		tg_lbl_rune_crates = "Rune Crates",
		tg_lbl_echoes = "Echoes",
		tg_lbl_evo = "Evo Items",
		tg_lbl_snowballs = "Snowballs",

		tab_xmas = "Christmas",
		sec_xmas_tp = "Christmas Gifts & TP (Lobby)",
		sec_xmas_auto = "Auto-Collect Gifts",
		sec_xmas_esp = "Gift ESP & Floating HUD",
		sec_xmas_info = "Rewards Summary & Dump",
		opt_xmas_move = "Movement Method",
		opt_xmas_speed = "Safe Fly Speed (st/s)",
		opt_xmas_sel = "Select Gift",
		btn_xmas_tp_near = "TP to Nearest Gift",
		btn_xmas_tp_sel = "TP to Selected Gift",
		btn_xmas_open_near = "Open Nearest (OpenChristmasGift)",
		btn_xmas_collect_all = "Collect ALL Active Gifts",
		btn_xmas_test_rem = "Test: Remote Open (No TP)",
		btn_xmas_refresh = "Refresh Gift List",
		opt_xmas_auto = "Auto-Collect New Gifts in Lobby (AFK)",
		opt_xmas_before_match = "Collect Gifts Before Auto-Farm Join",
		opt_xmas_inc_static = "Include Static Gifts (MerchantIsland)",
		opt_xmas_return = "Return to Start Position",
		opt_xmas_delay = "Delay Before Opening (sec)",
		opt_xmas_esp_on = "Enable Gift ESP",
		opt_xmas_esp_style = "Gift ESP Style",
		opt_xmas_esp_dist = "Show Distance",
		opt_xmas_esp_tracer = "Line to Nearest Gift",
		opt_xmas_col_rand = "Random Gift Color",
		opt_xmas_col_stat = "Static Gift Color",
		opt_xmas_show_open = "Show Opened Static Gifts",
		opt_xmas_hud_on = "Floating Xmas & Snowballs HUD",
		opt_xmas_hud_lobby = "Show Xmas HUD in Lobby Only",
		opt_xmas_hud_compact = "Compact Xmas HUD",
		btn_xmas_hud_reset = "Reset Xmas HUD Position",
		btn_xmas_dump = "Full Event Dump (rtd_xmas_dump.txt)",
		xmas_lbl_snow = "SNOWBALLS",
		xmas_lbl_wait = "WAITING",
		xmas_lbl_stat = "STATIC",
		xmas_lbl_near = "NEAREST",
		xmas_lbl_none = "no gifts",
		xmas_lbl_open = "opened",
		xmas_new_gift = "New gift spawned in Lobby!",
		xmas_no_gifts = "No active gifts right now",
		xmas_busy = "Already collecting gifts...",
		xmas_dump_ok = "Dump saved to workspace/rtd_xmas_dump.txt & copied!",
		xmas_dir_n = "ahead", xmas_dir_ne = "front-right", xmas_dir_e = "right", xmas_dir_se = "back-right",
		xmas_dir_s = "behind", xmas_dir_sw = "back-left", xmas_dir_w = "left", xmas_dir_nw = "front-left",
		tg_kick_title = "🚨 ROBLOX DISCONNECT / KICK!",
		tg_kick_reason = "Reason",
		tg_kick_rejoin_on = "🔄 Attempting Auto-Rejoin to Lobby...",
		tg_kick_rejoin_off = "Auto-Rejoin is disabled.",
		tg_stall_title = "🚨 FARM STALLED",
		tg_stall_rejoin_at = "Auto-rejoin at",
		tg_stall_lobby_retry = "🔄 Anti-Stall: stuck in Lobby (%d min) — retrying join to %s (%s)...",
		tg_stall_rejoining = "🔄 ANTI-STALL: stalled for %d min — rejoining game (→ %s • %s)!",
		tg_lobby_loaded = "🏠 Loaded in Lobby. Auto-joining %s (%s) in %ds...",
		tg_match_active = "⚔️ In Match! Auto-Farm active (%s • %s)",
		tg_launching = "🚀 Auto-Farm: launching %s → %s (%s)...",
		tg_launch_fail = "🚨 AUTO-FARM: failed to start %s (%s) from Lobby!",
		tg_priv_room = "private room",
		tg_pub_room = "public room",
		tg_merch_msg = "🛍️ Merchant: bought %s",

		opt_wave_strict_first = "Strict Quota First (Tanks Always Spawn Before Fill!)",
		opt_wave_profile = "Editing Wave Profile (Per-Wave Autopilot)",
		opt_wave_prof_en = "Enable Separate Rule for This Wave",
		opt_wave_copy_def = "Copy Default Slots Into This Wave",
		opt_wave_reset_prof = "Reset This Wave's Slots to 0",
		wf_def = "All Waves (Default)",
		wf_w1 = "Wave 1",
		wf_w2 = "Wave 2",
		wf_w3 = "Wave 3",
		wf_w4 = "Wave 4",
		wf_w5 = "Wave 5",
		wf_w6p = "Waves 6+ (Endless)",
		wf_boss = "Boss Wave (-1)",

		prompt_title = "FULL AUTO-FARM",
		prompt_yes = "YES • START",
		prompt_no = "NO • CANCEL",
		prompt_wait = "Auto-joining in %ds...",
		prompt_cancelled = "Auto-join cancelled for this Lobby visit.",
		tp_ok = "Teleported to: ",
		tp_not_lobby = "Teleports only work in the Lobby.",
		tg_test_ok = "Sent to Telegram!",
		tg_no_cfg = "Enter Bot Token and Chat ID first!",
		tab_combat = "Combat & Abilities",
		tab_lobby = "Lobby & Merchant",
		tab_scanner = "Scanner & Spy",
		tab_settings = "Settings",
		tab_credits = "Credits",

		sec_wave_spawner = "Wave Spawn Presets (Auto-Farm)",
		sec_abilities = "Smart Unit & Boss Auto-Abilities",
		sec_tower_hp = "Exact Tower HP & Anti-AFK",
		sec_notes = "Secret Music Notes (Lobby)",
		sec_upgrades = "Auto-Upgrade Units & Runes",
		sec_merchant = "Merchant Fast Auto-Buy",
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
		opt_auto_skip_end = "Auto-Skip End Wait (Skip / Endless Clicks — NEVER Next Difficulty)",
		opt_skip_victory = "Auto-Retry on Normal Modes (Always Repeat Same Difficulty)",
		opt_endless_defeat_retry = "Endless Mode: Auto-Retry / Lobby Re-Enter on Defeat or Surrender",
		opt_endless_target_rounds = "Smart Endless: Clear N Rounds then Auto-Surrender (0=Off, ex. 3)",
		opt_auto_abilities = "Enable Auto-Abilities",
		opt_smart_heal = "Smart Heal (Wait for Wounded Allies in Radius)",
		opt_heal_pct = "HP Threshold for Smart Heal (%)",
		opt_status_stacks = "Min Status Stacks for Abilities (Cursed Gaze, etc.)",
		opt_auto_offense = "Smart Offense & Buff Abilities (Auto-Range + Stacks)",
		opt_exact_tower_hp = "Exact Numeric HP Above Towers",
		opt_anti_afk = "Anti-AFK (Prevent 20m Idle Kick)",

		opt_collect_notes = "Collect All 10 Music Notes (1 Click)",
		opt_upg_skip_cutscene = "Skip Upgrade Cutscene (No UpgradeScene)",
		opt_upg_equipped_only = "Only Upgrade Equipped Units & Boss",
		opt_upg_now = "Upgrade All Ready Units Now",
		opt_upg_key = "Hotkey: Upgrade Ready Units",
		opt_upg_auto = "Auto-Upgrade Units in Lobby",
		opt_upg_runes_eq = "Only Upgrade Equipped Runes",
		opt_upg_runes_now = "Upgrade All Ready Runes Now",
		opt_upg_runes_key = "Hotkey: Upgrade Ready Runes",
		opt_upg_runes_auto = "Auto-Upgrade Runes in Lobby",
		opt_merch_items = "Merchant Buy List (Exact Items)",
		opt_merch_mingold = "Minimum Gold Reserve to Keep",
		opt_merch_buy_now = "Buy All Selected Merchant Offers Now",
		opt_merch_auto = "Auto-Buy Merchant (Lobby + In-Match/Endless)",
		merch_all_items = "All Items (Buy Everything)",
		merch_all_runes = "All Runes",
		merch_all_echoes = "All Echoes",
		merch_all_potions = "All Potions",
		merch_all_evo = "All Evo Items",
		merch_all_crates = "All Crates",
		opt_auto_achiev_lobby = "Auto-Claim Achievements on Lobby Join",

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
		cfg_import_ph = "Paste JSON (or leave blank → clipboard)...",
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

		lbl_none = "None",
		wind_loaded = "Reverse TD v3.17 loaded! Menu: ",
		scan_copied = "Log copied & saved to workspace/rtd_diag.txt",
		scan_cleared = "Log cleared.",
		notes_not_lobby = "Enter the lobby to collect all 10 notes.",
		notes_done = "Music notes sweep finished! Touched: ",
		achiev_done = "Auto-claimed achievements: ",
		upg_done = "Unit upgrade sweep finished. Upgraded: ",
		upg_none = "No units ready to upgrade (or not enough gold).",
		upg_upgraded = "Upgraded: ",
		rune_done = "Rune upgrade finished. Upgraded: ",
		rune_none = "No runes ready to upgrade (or not enough gold).",
		merch_bought = "Bought from Merchant: ",
		merch_none = "No selected Merchant items in stock (or not enough gold).",
		merch_empty = "Select at least one item in Merchant Buy List first.",

		cred_by = "Developer",
		cred_l1 = "Script & TD Remote Spy for Reverse Tower Defense by 9icon.",
		cred_l2 = "Smart Endless, wave spawn presets, auto-abilities, fast Merchant auto-buy, exact Telegram reports & Remote Spy.",
		cred_copy_tg = "Copy Telegram (@mi_sonik)",
		cred_copied = "Copied: ",
	},
	uk = {
		tab_autofarm = "Автофарм і ТП",
		sec_autofarm = "Повний Автофарм і Auto-Rejoin",
		sec_teleports = "Телепорти в Лобі (1 клік)",
		sec_telegram = "Telegram Сповіщення і Watchdog",

		opt_full_autofarm = "Увімкнути Повний Автофарм (Лобі → Матч → Retry)",
		opt_af_map = "Мапа для авто-входу",
		opt_af_diff = "Складність для авто-входу",
		opt_af_private = "Створювати приватну кімнату (Private / Соло)",
		opt_af_prompt_sec = "Таймер вибору в Лобі (ТАК / НІ, сек)",
		opt_af_rejoin = "Auto-Rejoin при вильоті / кіку Roblox",
		opt_af_speed = "Авто-вмикати AutoReady і 2x швидкість у матчі",
		opt_af_enter_now = "Увійти в обраний матч зараз",
		opt_af_show_prompt = "Показати вікно «Автофарм ТАК/НІ»",

		opt_tp_play = "ТП до вибору режимів (Play — вільний пад)",
		opt_tp_play_near = "ТП біля острова ігор (без входу на пад)",
		opt_tp_merchant = "ТП до Торговця (Merchant)",
		opt_tp_craft = "ТП до Крафту (Craft)",
		opt_tp_lb = "ТП до Таблиці лідерів",
		opt_tp_well = "ТП до Колодязя бажань (Well)",

		opt_tg_enable = "Увімкнути сповіщення в Telegram",
		opt_tg_token = "Bot Token (від @BotFather)",
		opt_tg_token_ph = "123456789:AAH...",
		opt_tg_chatid = "Твій Chat ID (цифрами)",
		opt_tg_chatid_ph = "Наприклад: 123456789",
		opt_tg_quiet = "Тихі звичайні повідомлення (звук ЛИШЕ на тривоги, кіки й підсумок)",
		opt_tg_notify_reports = "Показувати: періодичні звіти фарму (раз на N хв)",
		opt_tg_notify_stall = "Показувати: тривоги застою (Фарм стоїть / Анти-стовп)",
		opt_tg_notify_disc = "Показувати: кік / виліт Roblox",
		opt_tg_notify_match = "Показувати: вхід у Лобі та старт матчу",
		opt_tg_notify_merchant = "Показувати: покупки у Торговця",
		opt_tg_notify_end = "Показувати: підсумковий звіт при виході з гри / вивантаженні",
		opt_tg_stall = "Тривога, якщо немає нагород/хвиль (хв, 0=Вимк)",
		opt_tg_stall_max = "Анти-спам: макс. тривог за 1 застій (шт.)",
		opt_stall_rejoin = "Анти-стовп: авто-перезахід при застої (хв, 0=Вимк)",
		opt_tg_report = "Звіт фарму кожні (хв, 0=Вимк)",
		opt_hc_url = "Healthchecks.io Ping URL (контроль крашу — став Period 1хв / Grace 1хв)",
		opt_hc_url_ph = "https://hc-ping.com/... (необов'язково)",
		opt_tg_test = "Надіслати тест у Telegram (перевірити звук)",
		opt_tg_report_now = "Надіслати точний звіт фарму зараз",
		opt_tg_reset_session = "Скинути лічильник сесії (почати з 0)",
		tg_session_reset = "Лічильник сесії фарму скинуто!",
		tg_test_msg = "🔔 Reverse TD v3.17 — Тест сповіщення зі звуком! Бот на зв'язку.",
		tg_rep_title = "📊 Reverse TD — Звіт фарму",
		tg_rep_manual = "📊 Reverse TD — Поточний звіт",
		tg_rep_end = "🏁 Reverse TD — Підсумки сесії",
		tg_lbl_match = "Матч",
		tg_lbl_lobby = "Лобі",
		tg_lbl_session = "Сесія",
		tg_lbl_idle = "Тиша",
		tg_lbl_min = "хв",
		tg_lbl_wave = "Хвиля",
		tg_lbl_matches = "Матчів",
		tg_lbl_endless_round = "Раунд",
		tg_lbl_rounds_cleared = "Пройдено кіл",
		tg_lbl_best = "рекорд",
		tg_lbl_gold = "Монети",
		tg_lbl_total = "Усього",
		tg_lbl_crates = "Ящики локацій",
		tg_lbl_rune_crates = "Ящики рун",
		tg_lbl_echoes = "Ехо",
		tg_lbl_evo = "Еволюції",
		tg_lbl_snowballs = "Сніжки",

		tab_xmas = "Івент (Подарунки)",
		sec_xmas_tp = "Новорічні подарунки і ТП (Лобі)",
		sec_xmas_auto = "Авто-збір подарунків",
		sec_xmas_esp = "Підсвітка подарунків (ESP) і HUD",
		sec_xmas_info = "Зведення нагород і Дамп",
		opt_xmas_move = "Спосіб переміщення до подарунків",
		opt_xmas_speed = "Швидкість Safe Fly (st/s)",
		opt_xmas_sel = "Обрати подарунок зі списку",
		btn_xmas_tp_near = "ТП до найближчого подарунка",
		btn_xmas_tp_sel = "ТП до обраного подарунка",
		btn_xmas_open_near = "Відкрити найближчий (OpenChristmasGift)",
		btn_xmas_collect_all = "Зібрати ВСІ активні подарунки",
		btn_xmas_test_rem = "Тест: відкрити віддалено (без ТП)",
		btn_xmas_refresh = "Оновити список подарунків",
		opt_xmas_auto = "Авто-збір нових подарунків у Лобі (AFK)",
		opt_xmas_before_match = "Забирати подарунки перед авто-входом у матч",
		opt_xmas_inc_static = "Включати статичні (MerchantIsland)",
		opt_xmas_return = "Повертатися назад після збору",
		opt_xmas_delay = "Пауза перед відкриттям (с)",
		opt_xmas_esp_on = "Увімкнути ESP подарунків",
		opt_xmas_esp_style = "Стиль ESP подарунків",
		opt_xmas_esp_dist = "Показувати дистанцію до подарунків",
		opt_xmas_esp_tracer = "Лінія до найближчого подарунка",
		opt_xmas_col_rand = "Колір рандомних подарунків",
		opt_xmas_col_stat = "Колір статичних подарунків",
		opt_xmas_show_open = "Показувати відкриті статичні",
		opt_xmas_hud_on = "Плаваючий HUD подарунків і сніжків",
		opt_xmas_hud_lobby = "Показувати Xmas HUD лише в Лобі",
		opt_xmas_hud_compact = "Компактний Xmas HUD",
		btn_xmas_hud_reset = "Скинути позицію Xmas HUD",
		btn_xmas_dump = "Зробити повний дамп івенту (rtd_xmas_dump.txt)",
		xmas_lbl_snow = "СНІЖКИ",
		xmas_lbl_wait = "ЧЕКАЮТЬ",
		xmas_lbl_stat = "СТАТ.",
		xmas_lbl_near = "НАЙБЛИЖЧИЙ",
		xmas_lbl_none = "немає подарунків",
		xmas_lbl_open = "відкрито",
		xmas_new_gift = "У Лобі з'явився новий подарунок!",
		xmas_no_gifts = "Активних подарунків зараз немає",
		xmas_busy = "Уже йде збір подарунків...",
		xmas_dump_ok = "Дамп збережено у workspace/rtd_xmas_dump.txt і скопійовано!",
		xmas_dir_n = "прямо", xmas_dir_ne = "спереду-справа", xmas_dir_e = "справа", xmas_dir_se = "ззаду-справа",
		xmas_dir_s = "ззаду", xmas_dir_sw = "ззаду-зліва", xmas_dir_w = "зліва", xmas_dir_nw = "спереду-зліва",
		tg_kick_title = "🚨 ВИЛІТ / КІК ІЗ ROBLOX!",
		tg_kick_reason = "Причина",
		tg_kick_rejoin_on = "🔄 Пробую Auto-Rejoin у Лобі...",
		tg_kick_rejoin_off = "Auto-Rejoin вимкнено.",
		tg_stall_title = "🚨 ФАРМ СТОЇТЬ",
		tg_stall_rejoin_at = "Авто-реконект на",
		tg_stall_lobby_retry = "🔄 Анти-стовп: застряг у Лобі (%d хв) — пробую знову зайти в %s (%s)...",
		tg_stall_rejoining = "🔄 АНТИ-СТОВП: фарм стоїть %d хв — перезаходжу в гру (→ %s • %s)!",
		tg_lobby_loaded = "🏠 Завантажився в Лобі. Авто-вхід у %s (%s) через %dс...",
		tg_match_active = "⚔️ У матчі! Авто-фарм активний (%s • %s)",
		tg_launching = "🚀 Автофарм: запускаю %s → %s (%s)...",
		tg_launch_fail = "🚨 АВТОФАРМ: не вдалося запустити %s (%s) із Лобі!",
		tg_priv_room = "приватну кімнату",
		tg_pub_room = "публічну кімнату",
		tg_merch_msg = "🛍️ Торговець: куплено %s",

		opt_wave_strict_first = "Спочатку квота, потім добів (танки виходять першими!)",
		opt_wave_profile = "Хвиля для налаштування (Per-Wave автопілот)",
		opt_wave_prof_en = "Увімк. окреме правило для цієї хвилі",
		opt_wave_copy_def = "Скопіювати налаштування з Default у цю хвилю",
		opt_wave_reset_prof = "Скинути слоти цієї хвилі в 0",
		wf_def = "Усі хвилі (За замовчуванням)",
		wf_w1 = "Хвиля 1",
		wf_w2 = "Хвиля 2",
		wf_w3 = "Хвиля 3",
		wf_w4 = "Хвиля 4",
		wf_w5 = "Хвиля 5",
		wf_w6p = "Хвилі 6+ (Endless)",
		wf_boss = "Хвиля Боса (-1)",

		prompt_title = "ПОВНИЙ АВТОФАРМ",
		prompt_yes = "ТАК • СТАРТ",
		prompt_no = "НІ • СКАСУВАТИ",
		prompt_wait = "Авто-вхід через %dс...",
		prompt_cancelled = "Авто-вхід скасовано на цей захід у Лобі.",
		tp_ok = "Телепорт виконано: ",
		tp_not_lobby = "Телепорти працюють лише в Лобі.",
		tg_test_ok = "Надіслано в Telegram!",
		tg_no_cfg = "Спочатку введи Bot Token і Chat ID!",
		tab_combat = "Бій і Здібності",
		tab_lobby = "Лобі й Торговець",
		tab_scanner = "Сканер і Spy",
		tab_settings = "Налаштування",
		tab_credits = "Автори",

		sec_wave_spawner = "Сетап спавну по хвилях (Авто-фарм)",
		sec_abilities = "Розумні авто-здібності юнітів і боса",
		sec_tower_hp = "Точне HP веж і Anti-AFK",
		sec_notes = "Секретні ноти (Лобі)",
		sec_upgrades = "Авто-покращення юнітів і рун",
		sec_merchant = "Торговець (Швидка авто-скупка)",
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
		opt_auto_skip_end = "Авто-пропуск очікування (Skip / кліки в Endless, БЕЗ Next-складності)",
		opt_skip_victory = "Авто-Retry на звичайних складностях (завжди Повтор, НЕ далі)",
		opt_endless_defeat_retry = "В Endless: при Поразці/Здачі → Retry / Лобі (нескінченний фарм)",
		opt_endless_target_rounds = "Розумний Endless: кіл до авто-Surrender (0=Вимк, напр. 3)",
		opt_auto_abilities = "Увімкнути авто-здібності",
		opt_smart_heal = "Розумний хіл (чекати поранених союзників у радіусі)",
		opt_heal_pct = "Поріг HP для розумного хілу (%)",
		opt_status_stacks = "Мін. стаків статусу для здібностей (Cursed Gaze тощо)",
		opt_auto_offense = "Розумні атакувальні та баф-здібності (авто-дальність + стаки)",
		opt_exact_tower_hp = "Точне числове HP над вежами (цифрами)",
		opt_anti_afk = "Anti-AFK (захист від кіку за 20 хв)",

		opt_collect_notes = "Зібрати всі 10 музичних нот (1 клік)",
		opt_upg_skip_cutscene = "Пропуск катсцени покращення (без UpgradeScene)",
		opt_upg_equipped_only = "Покращувати лише екіпірованих юнітів і боса",
		opt_upg_now = "Покращити всіх готових юнітів зараз",
		opt_upg_key = "Клавіша швидкого покращення юнітів",
		opt_upg_auto = "Авто-покращення юнітів у Лобі",
		opt_upg_runes_eq = "Покращувати лише екіпіровані руни",
		opt_upg_runes_now = "Покращити всі готові руни зараз",
		opt_upg_runes_key = "Клавіша швидкого покращення рун",
		opt_upg_runes_auto = "Авто-покращення рун у Лобі",
		opt_merch_items = "Що купувати у Торговця (точний вибір)",
		opt_merch_mingold = "Не витрачати нижче запасу золота",
		opt_merch_buy_now = "Скупити обране у Торговця зараз",
		opt_merch_auto = "Авто-скупка у Торговця (Лобі + Матч/Endless)",
		merch_all_items = "Усі товари (Скуповувати все)",
		merch_all_runes = "Усі руни",
		merch_all_echoes = "Усі ехо",
		merch_all_potions = "Усі зілля",
		merch_all_evo = "Усі матеріали еволюцій",
		merch_all_crates = "Усі ящики",
		opt_auto_achiev_lobby = "Авто-збір досягнень при вході в Лобі",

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
		cfg_import_ph = "Встав JSON (або пусто → з буфера)...",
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

		lbl_none = "Нічого",
		wind_loaded = "Reverse TD v3.17 завантажено! Меню: ",
		scan_copied = "Лог скопійовано й збережено у workspace/rtd_diag.txt",
		scan_cleared = "Лог очищено.",
		notes_not_lobby = "Зайди в лобі, щоб зібрати 10 нот.",
		notes_done = "Збір нот завершено! Оброблено: ",
		achiev_done = "Авто-зібрано досягнень: ",
		upg_done = "Покращення завершено. Прокачано: ",
		upg_none = "Немає юнітів, готових до покращення (або замало золота).",
		upg_upgraded = "Покращено: ",
		rune_done = "Покращення рун завершено. Прокачано: ",
		rune_none = "Немає рун, готових до покращення (або замало золота).",
		merch_bought = "Куплено у Торговця: ",
		merch_none = "У Торговця немає обраних товарів у наявності (або замало золота).",
		merch_empty = "Спочатку обери потрібні товари у списку Торговця.",

		cred_by = "Розробник",
		cred_l1 = "Скрипт та TD-сканер для Reverse Tower Defense від 9icon.",
		cred_l2 = "Розумний Endless, сетапи спавну по хвилях, авто-здібності, швидка авто-скупка у Торговця, точні звіти в Telegram і Remote Spy.",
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
	fullAutoFarm = false,
	autoFarmMap = "Undead Fields",
	autoFarmDifficulty = "Intense",
	autoFarmPrivate = true,
	autoFarmPromptSec = 12,
	autoRejoinEnabled = true,
	autoMatchTimeSpeed = true,
	lobbyPlaceId = LOBBY_PLACE_ID,

	tgEnabled = false,
	tgBotToken = "",
	tgChatId = "",
	tgQuietReports = false,
	tgNotifyReports = true,
	tgNotifyStall = true,
	tgNotifyDisconnect = true,
	tgNotifyMatch = true,
	tgNotifyMerchant = false,
	tgNotifySessionEnd = true,
	tgStallAlertMin = 5,
	tgStallMaxAlerts = 2,
	stallAutoRejoinMin = 10,
	tgReportIntervalMin = 20,
	hcPingUrl = "",

	waveSpawnerEnabled = false,
	waveStrictQuotaFirst = true,
	waveReserveEnergy = true,
	waveDisableNativeAuto = true,
	waveSlot1 = 0,
	waveSlot2 = 0,
	waveSlot3 = 0,
	waveSlot4 = 0,
	waveSlot5 = 0,
	waveBossSlot = 0,
	waveProfiles = {
		w1   = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		w2   = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		w3   = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		w4   = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		w5   = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		w6p  = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
		boss = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 },
	},
	waveCustomRules = "",
	autoSkipEndPrompts = true,
	skipVictoryAutoRetry = false,
	endlessAutoRetryOnDefeat = true,
	endlessTargetRounds = 0,

	autoAbilities = false,
	smartHealMode = true,
	healHpPct = 35,
	minStatusStacks = 15,
	autoOffenseAbilities = true,
	exactTowerHp = false,
	antiAfk = true,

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
	autoClaimAchievementsLobby = false,

	xmasEspEnabled = true,
	xmasEspStyle = "Highlight+Tag",
	xmasEspShowDist = true,
	xmasEspTracer = true,
	xmasEspRandColor = "Gold",
	xmasEspStatColor = "Cyan",
	xmasEspShowOpened = false,
	xmasMoveMode = "Safe Fly (Tween)",
	xmasFlySpeed = 65,
	xmasOpenDelay = 0.35,
	xmasAutoCollect = false,
	xmasCollectBeforeMatch = false,
	xmasAutoIncludeStatic = false,
	xmasReturnAfter = true,
	xmasHudEnabled = true,
	xmasHudLobbyOnly = true,
	xmasHudCompact = false,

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
	disabledUpgradeConns = {},
	ourProtectedFns = {},
	ourUpgradeToastFn = nil,
	upgradeAckCount = 0,
	upgradeRunning = false,
	runeUpgradeRunning = false,
	merchantRunning = false,
	achievClaimRunning = false,
	pendingMerchantAt = 0,
	teleportingUntil = 0,
	exitSummarySent = false,
	matchId = 1,
	matchStartedAt = os.clock(),
	sawMainBaseAlive = false,
	retryTriggeredMatchId = 0,
	retryPulseActive = false,
	retryDecided = false,
	isEndlessMatch = false,
	endlessKnownNormal = false,
	endlessSkipBurstActive = false,
	endlessLastSkipBurstAt = 0,
	endlessSurrenderActive = false,
	endlessSurrenderMatchId = 0,
	endlessLastRound = 1,
	endlessRoundChangedAt = os.clock(),
	endlessLastIntermissionPulseAt = 0,
	resultsLastPulseAt = 0,
	gameFinishedAt = 0,
	resultsPreWaitSkippedAt = 0,
	endlessModCache = nil,
	endBtnCooldowns = {},
	isMenuOpenFn = nil,
	rejoinLobbyFn = nil,
	pendingEndMatchReason = nil,
	rewardsInfoRemote = nil,
	endStatsRemote = nil,
	origBoundKeysObj = nil,
	origBoundKeysVal = nil,
	waveEditKey = "default",
	unitSoulsMap = {},
	mmGuiOpen = false,
	mmStartAck = false,
	gameStartingAck = false,
	autoFarmCancelledLobby = false,
	autoFarmJoining = false,
	autoRejoinTriggered = false,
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

-- Detects Android / iOS touch devices so we NEVER send Keyboard/Mouse/Gamepad VIM events that disable TouchGui!
local function isMobileTouchDevice()
	if not UIS.TouchEnabled then return false end
	if not UIS.MouseEnabled then return true end
	local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
	return pg ~= nil and pg:FindFirstChild("TouchGui") ~= nil
end

local function sendTouchTapAt(cx, cy)
	if not VirtualInputManager then return false end
	local ok = pcall(function()
		VirtualInputManager:SendTouchEvent(9101, 0, cx, cy)
		task.wait(0.06)
		VirtualInputManager:SendTouchEvent(9101, 2, cx, cy)
	end)
	return ok
end

local function restoreMobileTouchControls()
	pcall(function()
		if GuiService.SelectedObject ~= nil then
			GuiService.SelectedObject = nil
		end
	end)
	if not isMobileTouchDevice() then return end
	pcall(function()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local tg = pg and pg:FindFirstChild("TouchGui")
		if tg and tg:IsA("ScreenGui") then
			if not tg.Enabled then tg.Enabled = true end
			local tcf = tg:FindFirstChild("TouchControlFrame")
			if tcf and tcf:IsA("GuiObject") and not tcf.Visible then
				tcf.Visible = true
			end
		end
	end)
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
ScanUI.status.Text = "[Reverse TD v3.17] Camera & RMB 100% free. Press SCAN NOW or START LIVE."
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
ScanUI.box.Text = "[Reverse TD v3.17] Ready."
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
	local out = { scanner = { xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset } }
	local xf = State.xmasHudFrameRef
	if xf and xf.Parent then
		local xp = xf.Position
		out.xmas = { xs = xp.X.Scale, xo = xp.X.Offset, ys = xp.Y.Scale, yo = xp.Y.Offset }
	elseif type(State.savedXmasLayout) == "table" then
		out.xmas = State.savedXmasLayout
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
	if type(tbl.scanner) == "table" then
		local d = tbl.scanner
		if type(d.xo) == "number" and type(d.yo) == "number" then
			scanWin.Position = UDim2.new(d.xs or 0, d.xo, d.ys or 0, d.yo)
		end
	end
	if type(tbl.xmas) == "table" then
		local xd = tbl.xmas
		if type(xd.xo) == "number" and type(xd.yo) == "number" then
			State.savedXmasLayout = xd
			local xf = State.xmasHudFrameRef
			if xf and xf.Parent then
				xf.Position = UDim2.new(xd.xs or 0, xd.xo, xd.ys or 0, xd.yo)
			end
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
	if (Config.skipVictoryAutoRetry or Config.autoSkipEndPrompts) and method == "InvokeServer" and (selfObj == State.rewardsInfoRemote or selfObj == State.endStatsRemote) then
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
	["Crimson Drain"] = true,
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
		EssenceCultist = { { ability = "Vital Pulse", kind = "heal", range = 40 } },
		["Crimson Cultist"] = { { ability = "Crimson Drain", kind = "heal", range = 40 } },
		["Grave Digger"] = { { ability = "Restless Grave", kind = "offense", range = 9 } },
		["Soul Harvester"] = { { ability = "Soul Release", kind = "offense", range = 25 } },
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
		local effEv = ev:FindFirstChild("UpdateUnitEffects")
		if effEv and effEv:IsA("RemoteEvent") then
			addConn(effEv.OnClientEvent:Connect(function(uBase, uNum, _, effTbl)
				if State.unloaded or type(effTbl) ~= "table" then return end
				local s = tonumber(effTbl.Souls or effTbl.Soul)
				if s ~= nil and type(uBase) == "string" and uNum ~= nil then
					State.unitSoulsMap[uBase .. tostring(uNum)] = s
				end
			end))
		end
		local restartEv = ev:FindFirstChild("MatchRestarted")
		if restartEv and restartEv:IsA("RemoteEvent") then
			addConn(restartEv.OnClientEvent:Connect(function()
				table.clear(State.unitHpMap)
				table.clear(State.abilityCdUntil)
				table.clear(State.unitChargeMap)
				table.clear(State.unitSoulsMap)
	table.clear(State.endBtnCooldowns)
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
	local isSoulRelease = lowAb:find("soul", 1, true) ~= nil and lowAb:find("release", 1, true) ~= nil
	local isRestlessGrave = lowAb:find("restless", 1, true) ~= nil or lowAb:find("grave", 1, true) ~= nil or lowAb:find("tombstone", 1, true) ~= nil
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
		elseif isSoulRelease then
			-- Soul Harvester (Soul Release, r=25, cd=10s, Souls.Max=20): cast when tower in 25 studs (respecting souls if tracked!)
			local inRange = false
			for _, tInfo in ipairs(towersInfo) do
				if flatDist(c.pos, tInfo.pos) <= effR then
					inRange = true
					break
				end
			end
			if inRange then
				local souls = State.unitSoulsMap[c.name] or State.unitChargeMap[c.name]
				if souls == nil then
					return true
				elseif souls >= math.min(minStacks, 12) or (c.hp and c.hp.pct <= 35 and souls >= 2) then
					return true
				end
			end
		elseif isRestlessGrave then
			-- Grave Digger (Restless Grave, r=9): trigger as soon as boss reaches melee range of a tower (<=13 studs)
			for _, tInfo in ipairs(towersInfo) do
				if flatDist(c.pos, tInfo.pos) <= math.max(effR, 13) then
					return true
				end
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

local function isProtectedCallback(conn)
	if not conn then return false end
	local okF, fn = pcall(function() return conn.Function end)
	if okF and fn and State.ourProtectedFns[fn] then return true end
	return false
end

-- === FEATURE 5: AUTO-CLAIM ACHIEVEMENTS (USES AchievementsInfo.List + MULTI-TIER LOOP!) ===
local KNOWN_ACHIEVEMENTS = {
	"Demolisher", "Alchemist", "Gold Digger", "Bob's Buddy", "Veteran",
	"Level Up", "Craftsman", "Loot Hunter",
	"Grassland Raider", "Sands Raider", "Shiverpeak Raider", "Undead Raider",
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

function WaveBot.ensureWaveProfile(key)
	if type(Config.waveProfiles) ~= "table" then Config.waveProfiles = {} end
	local p = Config.waveProfiles[key]
	if type(p) ~= "table" then
		p = { enabled = false, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, boss = 0 }
		Config.waveProfiles[key] = p
	end
	return p
end

function WaveBot.getActiveProfileKeyForWave(wNum)
	local w = tonumber(wNum) or 1
	local wp = Config.waveProfiles
	if type(wp) ~= "table" then return "default" end
	if w < 0 then
		if wp.boss and wp.boss.enabled then return "boss" end
		return "default"
	end
	if w >= 1 and w <= 5 then
		local k = "w" .. tostring(math.floor(w))
		if wp[k] and wp[k].enabled then return k end
	elseif w >= 6 then
		if wp.w6p and wp.w6p.enabled then return "w6p" end
	end
	return "default"
end

function WaveBot.getActiveProfileForWave(wNum)
	local k = WaveBot.getActiveProfileKeyForWave(wNum)
	if k == "default" then return nil end
	return Config.waveProfiles and Config.waveProfiles[k] or nil
end

function WaveBot.describeAllProfiles()
	local activeK = WaveBot.getActiveProfileKeyForWave(WaveBot.waveNum)
	local lines = { WaveBot.describeStatus() .. " [Active=" .. activeK .. "]" }
	local order = { { "w1", "W1" }, { "w2", "W2" }, { "w3", "W3" }, { "w4", "W4" }, { "w5", "W5" }, { "w6p", "W6+" }, { "boss", "Boss" } }
	for _, pair in ipairs(order) do
		local p = Config.waveProfiles and Config.waveProfiles[pair[1]]
		if p and p.enabled then
			local segs = {}
			for i = 1, 5 do
				local q = tonumber(p["s" .. i]) or 0
				if q > 0 then
					local u = WaveBot.equippedSlots[i] or ("S" .. i)
					segs[#segs + 1] = u .. "=" .. (q >= 16 and "∞" or tostring(q))
				end
			end
			if (tonumber(p.boss) or 0) > 0 then
				segs[#segs + 1] = (WaveBot.bossSlotUnit or "Boss") .. "=" .. (p.boss >= 16 and "∞" or tostring(p.boss))
			end
			lines[#lines + 1] = pair[2] .. ": " .. (#segs > 0 and table.concat(segs, ", ") or "0")
		end
	end
	return table.concat(lines, " | ")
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
		local prof = WaveBot.getActiveProfileForWave(WaveBot.waveNum)
		if prof then
			local keys = { "s1", "s2", "s3", "s4", "s5" }
			for i = 1, 5 do
				local q = tonumber(prof[keys[i]]) or 0
				local u = WaveBot.equippedSlots[i]
				if u and q > 0 then
					pushUnit(u, q)
				end
			end
			local bq = tonumber(prof.boss) or 0
			if WaveBot.bossSlotUnit and bq > 0 then
				pushUnit(WaveBot.bossSlotUnit, bq)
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
	local isEndl = isInMatch() and WaveBot.isEndlessMatch and WaveBot.isEndlessMatch()
	local rStr = ""
	if isEndl then
		local rCur = WaveBot.getCurrentRound and WaveBot.getCurrentRound() or 1
		local tgt = math.floor(tonumber(Config.endlessTargetRounds) or 0)
		rStr = tgt > 0 and string.format(" R%d [ENDLESS→Surr@%d]", rCur, tgt + 1) or string.format(" R%d [ENDLESS]", rCur)
	end
	local parts = { string.format("E:%d/%d W%d%s", curE, maxE, WaveBot.waveNum or 1, rStr) }
	for i = 1, 5 do
		local u = WaveBot.equippedSlots[i]
		if u then
			local cVal, tier = WaveBot.getUnitCost(u)
			local cost = (cVal ~= nil) and tostring(cVal) or "?"
			local actProf = WaveBot.getActiveProfileForWave(WaveBot.waveNum)
			local q = actProf and (tonumber(actProf["s" .. i]) or 0) or (tonumber(Config["waveSlot" .. i]) or 0)
			local qs = q == 0 and "Off" or (q >= 16 and "∞" or tostring(q))
			local sp = WaveBot.waveSpawned[u] or 0
			parts[#parts + 1] = string.format("S%d:%s(E=%s[%s],%d/%s)", i, u, cost, tier:sub(1, 1), sp, qs)
		end
	end
	if WaveBot.bossSlotUnit then
		local u = WaveBot.bossSlotUnit
		local cVal, tier = WaveBot.getUnitCost(u)
		local cost = (cVal ~= nil) and tostring(cVal) or "?"
		local actProfB = WaveBot.getActiveProfileForWave(WaveBot.waveNum)
		local q = actProfB and (tonumber(actProfB.boss) or 0) or (tonumber(Config.waveBossSlot) or 0)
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
	if State.endlessSurrenderActive then return end
	if WaveBot.isEndlessMatch and WaveBot.isEndlessMatch() then
		local tgt = math.floor(tonumber(Config.endlessTargetRounds) or 0)
		if tgt > 0 and WaveBot.getCurrentRound and WaveBot.getCurrentRound() >= (tgt + 1) then return end
	end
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

	-- 2. Spawn paid Filler (∞) units ONLY after finite quotas finish (if waveStrictQuotaFirst) OR with surplus above reservedEnergy
	local hasUnfinishedPaidQuota = (#quotaList > 0)
	local allowFillerNow = (not Config.waveStrictQuotaFirst) or (not hasUnfinishedPaidQuota)
	local effReserve = Config.waveReserveEnergy and math.min(reservedEnergy, maxEnergy) or 0
	if allowFillerNow then
		for _, entry in ipairs(fillerList) do
			if WaveBot.isUnitOffCooldown(entry.unit, now) then
				if simEnergy >= entry.cost and (simEnergy - entry.cost) >= effReserve then
					fireSpawn(entry, false)
					simEnergy = math.max(0, simEnergy - entry.cost)
				end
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
				State.endlessSkipBurstActive = false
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
				State.endlessSkipBurstActive = false
				State.endlessSurrenderActive = false
				State.endlessLastRound = 1
				State.endlessRoundChangedAt = os.clock()
				WaveBot.lastSlotsFetch = 0
			end))
		end

		-- === ENDLESS-AWARE SKIP + STRICT SAME-DIFFICULTY AUTO-RETRY (v3.17) ===
		-- Normal difficulties (Chill..Nightmare): NEVER clicks "Next" / "Next Difficulty" / "Continue"! Only skips cutscene & fires Retry (strict repeat!).
		-- Endless mode: NEVER fires Retry on round clears! Skips 10s wait via server+client Skip/Continue + safe screen clicks, stops on Curse GUI, and auto-restarts / re-enters via Lobby on true Defeat!
		local function isGuiDeepVisible(guiObj, stopAt)
			if not (guiObj and guiObj:IsA("GuiObject")) then return false end
			local sz = guiObj.AbsoluteSize
			if sz.X <= 4 or sz.Y <= 4 then return false end
			local cur = guiObj
			while cur and cur ~= stopAt do
				if cur:IsA("GuiObject") and not cur.Visible then return false
				elseif cur:IsA("ScreenGui") and not cur.Enabled then return false end
				cur = cur.Parent
			end
			if stopAt and stopAt:IsA("ScreenGui") and not stopAt.Enabled then return false end
			return true
		end

		local function clickEndBtnDirect(btn, allowServerAndVim)
			if not (btn and btn:IsA("GuiButton")) then return false end
			local fired = false
			-- 1. Server-replicated signal (works if the End/Skip/Retry button has a server-side MouseButton1Click handler!)
			if allowServerAndVim and type(replicatesignal) == "function" then
				local okR = pcall(replicatesignal, btn.MouseButton1Click)
				if okR then fired = true end
			end
			-- 2. Direct client connections
			if getconnections then
				for _, sig in ipairs({ btn.MouseButton1Click, btn.Activated }) do
					pcall(function()
						for _, c in ipairs(getconnections(sig)) do
							if c and c.Enabled ~= false and not isProtectedCallback(c) then
								local ok = false
								if c.Fire then ok = pcall(c.Fire, c) end
								if not ok and c.Function then ok = pcall(task.spawn, c.Function) end
								if ok then fired = true end
							end
						end
					end)
				end
			end
			if not fired and firesignal then
				pcall(function() firesignal(btn.MouseButton1Click) fired = true end)
				if not fired then pcall(function() firesignal(btn.Activated) fired = true end) end
			end
			-- 3. Physical VIM click on button center (only when WindUI & Scanner are closed)
			if allowServerAndVim and VirtualInputManager and (not (State.isMenuOpenFn and State.isMenuOpenFn())) and (not scanWin.Visible) then
				local pos, sz = btn.AbsolutePosition, btn.AbsoluteSize
				if sz.X > 6 and sz.Y > 6 then
					local ix, iy = 0, 0
					local sg = btn:FindFirstAncestorOfClass("ScreenGui")
					if not (sg and sg.IgnoreGuiInset) then
						local okI, ins = pcall(function() return GuiService:GetGuiInset() end)
						if okI and typeof(ins) == "Vector2" then ix, iy = ins.X, ins.Y end
					end
					local cx = math.max(4, math.floor(pos.X + sz.X * 0.5 + ix))
					local cy = math.max(4, math.floor(pos.Y + sz.Y * 0.5 + iy))
					local okV = false
					if isMobileTouchDevice() then
						okV = sendTouchTapAt(cx, cy)
					else
						okV = pcall(function()
							VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
							task.wait(0.02)
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
							task.wait(0.04)
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
						end)
					end
					if okV then fired = true end
				end
			end
			return fired
		end

		-- Returns: true (definitely Endless), false (definitely Normal 1..4), or nil (unknown)
		local function classifyDifficultyVal(keyName, val)
			local kl = string.lower(tostring(keyName or ""))
			if kl:find("endless", 1, true) then
				if val == true then return true end
				if type(val) == "number" and val >= 1 then return true end
				if type(val) == "string" then
					local vl = string.lower(val)
					if vl ~= "" and vl ~= "false" and vl ~= "0" and vl ~= "none" then return true end
				end
				return nil
			end
			if kl == "difficulty" or kl == "diff" or kl == "difficultyindex" or kl == "difficultyname" or kl == "mode" or kl == "gamemode" then
				if type(val) == "number" then
					if val >= 5 then return true end
					if val >= 1 and val <= 4 then return false end
				elseif type(val) == "string" then
					local vl = string.lower(val)
					if vl:find("endless", 1, true) then return true end
					if vl == "chill" or vl == "uneasy" or vl == "intense" or vl == "nightmare" then return false end
				end
				if type(val) == "number" or type(val) == "string" then
					local okM, isE = pcall(function()
						local mods = ReplicatedStorage:FindFirstChild("Modules")
						local criMod = mods and mods:FindFirstChild("CompletionRewardsInfo")
						if criMod and criMod:IsA("ModuleScript") then
							local cri = require(criMod)
							if type(cri) == "table" and type(cri.IsEndless) == "function" then
								return cri.IsEndless(val) == true
							end
						end
						return nil
					end)
					if okM and type(isE) == "boolean" then return isE end
				end
			end
			return nil
		end

		-- Returns: true (Endless), false (Normal), or nil (unknown)
		local function inspectContainerDiff(root)
			if not root then return nil end
			local sawFalse = false
			local okA, attrs = pcall(function() return root:GetAttributes() end)
			if okA and type(attrs) == "table" then
				for k, v in pairs(attrs) do
					local r = classifyDifficultyVal(k, v)
					if r == true then return true elseif r == false then sawFalse = true end
				end
			end
			if root:IsA("ModuleScript") then
				local okR, tbl = pcall(require, root)
				if okR and type(tbl) == "table" then
					for k, v in pairs(tbl) do
						local r = classifyDifficultyVal(k, v)
						if r == true then return true elseif r == false then sawFalse = true end
					end
				end
			end
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("ValueBase") then
					local r = classifyDifficultyVal(d.Name, d.Value)
					if r == true then return true elseif r == false then sawFalse = true end
				end
				local okDA, da = pcall(function() return d:GetAttributes() end)
				if okDA and type(da) == "table" then
					for k, v in pairs(da) do
						local r = classifyDifficultyVal(k, v)
						if r == true then return true elseif r == false then sawFalse = true end
					end
				end
			end
			return sawFalse and false or nil
		end

		function WaveBot.isCurseGui(g)
			if not (g and g:IsA("ScreenGui") and g.Enabled) then return false end
			if g.Name == GUI_NAME or g.Name == "WindUI" or g.Name == "SpawnUnits" then return false end
			local gl = string.lower(g.Name)
			if gl:find("curse", 1, true) or gl:find("modifier", 1, true) or gl:find("debuff", 1, true) or gl:find("perk", 1, true) then
				return true
			end
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and isGuiDeepVisible(d, g) then
					local tl = string.lower(tostring(d.Text):gsub("<[^>]+>", ""))
					if tl:find("choose a curse", 1, true) or tl:find("select a curse", 1, true) or tl:find("pick a curse", 1, true)
						or tl:find("choose curse", 1, true) or tl:find("select curse", 1, true) or tl:find("curse selection", 1, true)
						or tl:find("choose a modifier", 1, true) or tl:find("pick a modifier", 1, true) or tl:find("проклят", 1, true) then
						return true
					end
				end
			end
			return false
		end

		function WaveBot.hasCurseGuiOpen()
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return false end
			for _, g in ipairs(pg:GetChildren()) do
				if WaveBot.isCurseGui(g) then
					State.isEndlessMatch = true
					State.endlessKnownNormal = false
					return true
				end
			end
			return false
		end

		function WaveBot.isEndlessMatch()
			if not isInMatch() then
				State.isEndlessMatch = false
				State.endlessKnownNormal = false
				return false
			end
			if State.isEndlessMatch then return true end
			if State.endlessKnownNormal then return false end

			-- 1. Authoritative check: ReplicatedStorage.MapInfo (if explicitly Difficulty 1..4 -> lock Normal and NEVER false-positive on "Next: Endless"!)
			local miRes = inspectContainerDiff(ReplicatedStorage:FindFirstChild("MapInfo"))
			if miRes == true then
				State.isEndlessMatch = true
				return true
			elseif miRes == false then
				State.endlessKnownNormal = true
				return false
			end

			-- 2. Check ReplicatedStorage, Workspace & LocalPlayer attributes / value containers
			for _, obj in ipairs({ ReplicatedStorage, Workspace, localPlayer }) do
				if obj then
					local okA, attrs = pcall(function() return obj:GetAttributes() end)
					if okA and type(attrs) == "table" then
						for k, v in pairs(attrs) do
							local r = classifyDifficultyVal(k, v)
							if r == true then State.isEndlessMatch = true return true
							elseif r == false then State.endlessKnownNormal = true return false end
						end
					end
					for _, ch in ipairs(obj:GetChildren()) do
						if ch:IsA("ValueBase") then
							local r = classifyDifficultyVal(ch.Name, ch.Value)
							if r == true then State.isEndlessMatch = true return true
							elseif r == false then State.endlessKnownNormal = true return false end
						elseif (ch:IsA("Folder") or ch:IsA("Configuration")) then
							local cl = string.lower(ch.Name)
							if cl:find("map", 1, true) or cl:find("match", 1, true) or cl:find("game", 1, true) or cl:find("endless", 1, true) or cl:find("round", 1, true) then
								local r = inspectContainerDiff(ch)
								if r == true then State.isEndlessMatch = true return true
								elseif r == false then State.endlessKnownNormal = true return false end
							end
						end
					end
				end
			end

			-- 3. Fallback HUD check (strictly EXCLUDING End/Victory/Rewards buttons so "Next: Endless" NEVER triggers false positive!)
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if pg then
				for _, g in ipairs(pg:GetChildren()) do
					if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" and g.Name ~= "SpawnUnits" then
						local gl = string.lower(g.Name)
						if gl:find("endless", 1, true) or gl:find("curse", 1, true) then
							State.isEndlessMatch = true
							return true
						end
						if not (gl:find("end", 1, true) or gl:find("vict", 1, true) or gl:find("win", 1, true) or gl:find("reward", 1, true)) then
							for _, d in ipairs(g:GetDescendants()) do
								if d:IsA("TextLabel") and d.Text ~= "" and isGuiDeepVisible(d, g) and (not d:FindFirstAncestorWhichIsA("GuiButton")) then
									local tl = string.lower(tostring(d.Text):gsub("<[^>]+>", "")):gsub("^%s+", ""):gsub("%s+$", "")
									if tl == "endless" or tl:find("endless round", 1, true) or tl:find("choose a curse", 1, true) or tl:find("select a curse", 1, true) then
										State.isEndlessMatch = true
										return true
									end
								end
							end
						end
					end
				end
			end
			return false
		end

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

		local SKIP_GUI_IGNORE = {
			[GUI_NAME] = true, WindUI = true, SpawnUnits = true, Settings = true, Inventory = true,
			Shop = true, Merchant = true, Achievements = true, SkillTree = true, Craft = true,
			MatchmakingGui = true, Titles = true, Loadouts = true, Leaderboard = true,
			Tutorial = true, Chat = true, BubbleChat = true, Freecam = true, TopbarPlus = true,
		}

		local function isEndScreenName(nameLow)
			return nameLow:find("end", 1, true) ~= nil or nameLow:find("win", 1, true) ~= nil
				or nameLow:find("vict", 1, true) ~= nil or nameLow:find("reward", 1, true) ~= nil
				or nameLow:find("result", 1, true) ~= nil or nameLow:find("stat", 1, true) ~= nil
				or nameLow:find("defeat", 1, true) ~= nil or nameLow:find("lose", 1, true) ~= nil
				or nameLow:find("over", 1, true) ~= nil or nameLow:find("round", 1, true) ~= nil
				or nameLow:find("cutscene", 1, true) ~= nil or nameLow:find("summary", 1, true) ~= nil
				or nameLow:find("vote", 1, true) ~= nil or nameLow:find("finish", 1, true) ~= nil
				or nameLow:find("endless", 1, true) ~= nil
		end

		local function getBtnTextBundle(btn, gui)
			local parts = { string.lower(btn.Name) }
			if btn:IsA("TextButton") and btn.Text ~= "" then
				parts[#parts + 1] = string.lower(tostring(btn.Text):gsub("<[^>]+>", ""))
			end
			for _, d in ipairs(btn:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and isGuiDeepVisible(d, gui) then
					parts[#parts + 1] = string.lower(tostring(d.Text):gsub("<[^>]+>", ""))
				end
			end
			local bn = string.lower(btn.Name)
			local p = btn.Parent
			if p and p:IsA("GuiObject") and p ~= gui and (bn == "button" or bn == "textbutton" or bn == "imagebutton" or bn == "btn" or bn == "click" or bn == "hitbox") then
				local cam = Workspace.CurrentCamera
				local vp = cam and cam.ViewportSize
				local isSmallHolder = (not vp) or (p.AbsoluteSize.X < vp.X * 0.6 and p.AbsoluteSize.Y < vp.Y * 0.45)
				if isSmallHolder then
					parts[#parts + 1] = string.lower(p.Name)
					for _, sib in ipairs(p:GetChildren()) do
						if sib:IsA("TextLabel") and sib.Text ~= "" and isGuiDeepVisible(sib, gui) then
							parts[#parts + 1] = string.lower(tostring(sib.Text):gsub("<[^>]+>", ""))
						end
					end
				end
			end
			return table.concat(parts, " ")
		end

		local function hasExactSkipLabel(btn, gui, allowEndlessContinue)
			local texts = {}
			if btn:IsA("TextButton") and btn.Text ~= "" then
				texts[#texts + 1] = tostring(btn.Text)
			end
			for _, d in ipairs(btn:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and isGuiDeepVisible(d, gui) then
					texts[#texts + 1] = tostring(d.Text)
				end
			end
			local p = btn.Parent
			if p and p:IsA("GuiObject") and p ~= gui then
				for _, sib in ipairs(p:GetChildren()) do
					if sib:IsA("TextLabel") and sib.Text ~= "" and isGuiDeepVisible(sib, gui) then
						texts[#texts + 1] = tostring(sib.Text)
					end
				end
			end
			for _, raw in ipairs(texts) do
				local clean = string.lower(raw:gsub("<[^>]+>", "")):gsub("^%s+", ""):gsub("%s+$", "")
				if clean == "skip" or clean == "skip cutscene" or clean == "click to skip" or clean == "tap to skip"
					or clean == "click anywhere" or clean == "tap anywhere" or clean == "пропуск" or clean == "пропустить" then
					return true
				end
				if allowEndlessContinue and (clean == "continue" or clean == "next round" or clean == "click to continue"
					or clean == "tap to continue" or clean == "далее" or clean == "далі") then
					return true
				end
			end
			return false
		end

		local function hasEndAncestorInMainGui(btn, mainGui)
			local cur = btn.Parent
			while cur and cur ~= mainGui do
				local cl = string.lower(cur.Name)
				if isEndScreenName(cl) then return true end
				cur = cur.Parent
			end
			return false
		end

		-- Strictly separates: "retry" | "skip_only" | "continue_endless" | "lobby" | nil
		-- CRITICAL: "next" / "next difficulty" is NEVER classified as skip (preventing Nightmare -> Endless jump!)
		local function classifyEndButton(bundle)
			-- Hard safety blacklist: NEVER click Curse cards, Next Difficulty, Wave/Speed/Settings controls!
			for _, bad in ipairs({ "next diff", "next stage", "next map", "next level", "advance", "endless", "curse", "modifier", "debuff", "reroll", "shop", "setting", "cancel", "decline", "wave", "ready", "speed", "auto", "equip", "upgrade", "ability", "spawn" }) do
				if bundle:find(bad, 1, true) then return nil end
			end
			-- Lobby / Leave (tracked separately ONLY for Endless Defeat fallback!)
			if bundle:find("lobby", 1, true) or bundle:find("leave", 1, true) or bundle:find("return", 1, true) or bundle:find("exit", 1, true) or bundle:find("лобби", 1, true) or bundle:find("лобі", 1, true) then
				return "lobby"
			end
			-- Retry (strict repeat of SAME map & difficulty)
			if bundle:find("retry", 1, true) or bundle:find("restart", 1, true) or bundle:find("play again", 1, true) or bundle:find("replay", 1, true) or bundle:find("заново", 1, true) or bundle:find("повтор", 1, true) then
				return "retry"
			end
			-- Pure Cutscene/Wait Skip (NEVER matches "next"!)
			if bundle:find("skip", 1, true) or bundle:find("пропуск", 1, true) or bundle:find("пропуст", 1, true)
				or bundle:find("click anywhere", 1, true) or bundle:find("tap anywhere", 1, true)
				or bundle:find("click to skip", 1, true) or bundle:find("tap to skip", 1, true) then
				return "skip_only"
			end
			-- Continue / Next Round (ONLY allowed in Endless mode, NEVER on Normal Victory screen!)
			if bundle:find("continue", 1, true) or bundle:find("next round", 1, true)
				or bundle:find("далее", 1, true) or bundle:find("далі", 1, true) or bundle:find("продолж", 1, true) then
				return "continue_endless"
			end
			return nil
		end

		-- Returns: isDefeat (bool), retryBtn (GuiButton?), lobbyBtn (GuiButton?)
		function WaveBot.hasVisibleDefeatGui()
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return false, nil, nil end
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and not SKIP_GUI_IGNORE[g.Name] and not WaveBot.isCurseGui(g) then
					local sawDefeat = false
					local retryBtn, lobbyBtn = nil, nil
					local gl = string.lower(g.Name)
					if gl:find("defeat", 1, true) or gl:find("lose", 1, true) or gl:find("gameover", 1, true) then
						sawDefeat = true
					end
					for _, d in ipairs(g:GetDescendants()) do
						if d:IsA("TextLabel") and d.Text ~= "" and isGuiDeepVisible(d, g) then
							local tl = string.lower(tostring(d.Text):gsub("<[^>]+>", "")):gsub("^%s+", ""):gsub("%s+$", "")
							if tl == "defeat" or tl == "game over" or tl == "you lost" or tl == "run ended"
								or tl == "endless ended" or tl == "поражение" or tl == "поразка" then
								sawDefeat = true
							end
						elseif d:IsA("GuiButton") and isGuiDeepVisible(d, g) then
							local k = classifyEndButton(getBtnTextBundle(d, g))
							if k == "retry" then retryBtn = d
							elseif k == "lobby" then lobbyBtn = d end
						end
					end
					if sawDefeat and (retryBtn ~= nil or lobbyBtn ~= nil) then
						return true, retryBtn, lobbyBtn
					end
				end
			end
			return false, nil, nil
		end

		function WaveBot.hasVisibleEndScreenGui()
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return false end
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and not SKIP_GUI_IGNORE[g.Name] and not WaveBot.isCurseGui(g) then
					local isMain = (g.Name == "MainGui")
					if isMain or isEndScreenName(string.lower(g.Name)) then
						for _, d in ipairs(g:GetDescendants()) do
							if d:IsA("GuiButton") and isGuiDeepVisible(d, g) and (not isMain or hasEndAncestorInMainGui(d, g)) then
								local kind = classifyEndButton(getBtnTextBundle(d, g))
								if kind == "retry" or kind == "skip_only" then
									return true
								end
							end
						end
					end
				end
			end
			return false
		end

		-- opts = { allowRetry = bool, allowEndlessContinue = bool, allowOverlayTap = bool, allowServerAndVim = bool }
		function WaveBot.clickEndUiButtons(opts)
			if type(opts) == "boolean" then
				opts = { allowRetry = opts }
			end
			opts = opts or {}
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			if not pg then return 0 end
			local now = os.clock()
			local clicked = 0
			local allowSrv = opts.allowServerAndVim == true
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and not SKIP_GUI_IGNORE[g.Name] and not WaveBot.isCurseGui(g) then
					local isMain = (g.Name == "MainGui")
					local isEndGui = isEndScreenName(string.lower(g.Name))
					for _, d in ipairs(g:GetDescendants()) do
						if d:IsA("GuiButton") and isGuiDeepVisible(d, g) then
							local allowedScope = isEndGui or (isMain and hasEndAncestorInMainGui(d, g))
								or ((not isMain) and hasExactSkipLabel(d, g, opts.allowEndlessContinue == true))
							if allowedScope and now >= (State.endBtnCooldowns[d] or 0) then
								local bundle = getBtnTextBundle(d, g)
								local kind = classifyEndButton(bundle)
								local isBlankOverlay = opts.allowOverlayTap and isEndGui and (not isMain)
									and d.Size.X.Scale >= 0.70 and d.Size.Y.Scale >= 0.70 and kind == nil
									and (not bundle:find("leave", 1, true)) and (not bundle:find("lobby", 1, true))
									and (not bundle:find("retry", 1, true)) and (not bundle:find("next", 1, true))
									and (not bundle:find("curse", 1, true))
								local shouldClick = (kind == "skip_only")
									or (opts.allowEndlessContinue and kind == "continue_endless")
									or (opts.allowRetry and kind == "retry")
									or isBlankOverlay
								if shouldClick then
									State.endBtnCooldowns[d] = now + 0.55
									if clickEndBtnDirect(d, allowSrv) then
										clicked = clicked + 1
									end
								end
							end
						end
					end
				end
			end
			return clicked
		end

		-- Safe neutral screen tap (for UIS.InputBegan "click anywhere to skip" 10s Endless round transition!)
		local function trySafeScreenSkipTap()
			if not VirtualInputManager then return false end
			if WaveBot.hasCurseGuiOpen() or WaveBot.isMainBaseAlive() then return false end
			if (State.isMenuOpenFn and State.isMenuOpenFn()) or scanWin.Visible then return false end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local cam = Workspace.CurrentCamera
			local vp = cam and cam.ViewportSize
			if not (pg and vp and vp.X > 100 and vp.Y > 100) then return false end

			local probePoints = {
				{ math.floor(vp.X * 0.50), math.floor(vp.Y * 0.14) },
				{ math.floor(vp.X * 0.14), math.floor(vp.Y * 0.22) },
				{ math.floor(vp.X * 0.86), math.floor(vp.Y * 0.22) },
			}
			for _, pt in ipairs(probePoints) do
				local cx, cy = pt[1], pt[2]
				local safe = true
				local okG, objs = pcall(function() return pg:GetGuiObjectsAtPosition(cx, cy) end)
				if okG and type(objs) == "table" then
					for _, o in ipairs(objs) do
						local sg = o:FindFirstAncestorOfClass("ScreenGui")
						if sg and (sg.Name == GUI_NAME or sg.Name == "WindUI" or sg.Name == "SpawnUnits" or WaveBot.isCurseGui(sg)) then
							safe = false
							break
						end
						local btn = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
						if btn then
							local k = classifyEndButton(getBtnTextBundle(btn, sg or pg))
							if k == "lobby" or k == "retry" or (k == nil and btn.Size.X.Scale < 0.70) then
								safe = false
								break
							end
						end
					end
				end
				if safe then
					if isMobileTouchDevice() then
						sendTouchTapAt(cx, cy)
					else
						pcall(function()
							VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
							task.wait(0.02)
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
							task.wait(0.04)
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
						end)
					end
					return true
				end
			end
			return false
		end

		local function fireSafeCutsceneSkipRemotes()
			for _, ch in ipairs(ev:GetChildren()) do
				if ch:IsA("RemoteEvent") then
					local nl = string.lower(ch.Name)
					if nl:find("skip", 1, true) and (nl:find("cutscene", 1, true) or nl:find("reward", 1, true) or nl:find("victory", 1, true) or nl:find("end", 1, true) or nl:find("intermission", 1, true))
						and (not nl:find("wave", 1, true)) and (not nl:find("retry", 1, true)) and (not nl:find("next", 1, true)) then
						pcall(function() ch:FireServer() end)
					end
				end
			end
		end

		function WaveBot.getCurrentRound()
			local mi = ReplicatedStorage:FindFirstChild("MapInfo")
			local rv = mi and mi:FindFirstChild("Round")
			if rv and (rv:IsA("IntValue") or rv:IsA("NumberValue")) then
				return math.max(1, math.floor(tonumber(rv.Value) or 1))
			end
			local attrR = mi and tonumber(mi:GetAttribute("Round"))
			if attrR and attrR >= 1 then return math.floor(attrR) end
			return math.max(1, State.endlessLastRound or 1)
		end

		function WaveBot.isGameStarted()
			local gs = ReplicatedStorage:FindFirstChild("GameStarted")
			return gs ~= nil and gs:IsA("BoolValue") and gs.Value == true
		end

		function WaveBot.getGameFinished()
			local gf = ReplicatedStorage:FindFirstChild("GameFinished")
			return (gf and gf:IsA("StringValue")) and tostring(gf.Value or "") or ""
		end

		function WaveBot.isPlayerRetreated()
			local pv = localPlayer and localPlayer:FindFirstChild("PlayerValues")
			local pr = pv and pv:FindFirstChild("PlayerRetreated")
			return pr ~= nil and pr:IsA("BoolValue") and pr.Value == true
		end

		-- Exact mirror of InvasionGui/Waves u442.Allowed()!
		function WaveBot.isRetreatAllowedNow()
			if not WaveBot.isGameStarted() then return false end
			local gf = WaveBot.getGameFinished()
			if gf == "Victory" or gf == "Defeat" then return false end
			if WaveBot.isPlayerRetreated() then return false end
			return true
		end

		-- Authoritative check! EndlessLocal.Close() NEVER sets EndlessGui.Enabled = false; MUST check EndlessLocal.IsOpen() or Background transparency!
		function WaveBot.isEndlessIntermissionOpen()
			if State.endlessModCache == nil then
				State.endlessModCache = false
				pcall(function()
					local ps = localPlayer and localPlayer:FindFirstChildOfClass("PlayerScripts")
					local cm = ps and ps:FindFirstChild("ClientModules")
					local gm = cm and cm:FindFirstChild("Gui")
					local em = gm and gm:FindFirstChild("EndlessLocal")
					if em and em:IsA("ModuleScript") then
						local mod = require(em)
						if type(mod) == "table" and type(mod.IsOpen) == "function" then
							State.endlessModCache = mod
						end
					end
				end)
			end
			if type(State.endlessModCache) == "table" and type(State.endlessModCache.IsOpen) == "function" then
				local ok, open = pcall(State.endlessModCache.IsOpen)
				if ok then return open == true end
			end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local eg = pg and pg:FindFirstChild("EndlessGui")
			if not (eg and eg:IsA("ScreenGui") and eg.Enabled) then return false end
			local bg = eg:FindFirstChild("Background")
			if bg and bg:IsA("GuiObject") then
				if not bg.Visible then return false end
				if bg:IsA("CanvasGroup") and (bg.GroupTransparency or 0) >= 0.85 then return false end
				return true
			end
			return false
		end

		-- Exact native ResultsGui skipper: calls ResultsGui's UIS.InputBegan -> u612.SkipStep() (zero cursor, skips ALL Victory/Defeat/Rewards animations!)
		function WaveBot.pulseResultsGuiSkip(allowShortenPreWait)
			if State.unloaded or not isInMatch() then return false end
			if not (Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry) then return false end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local rg = pg and pg:FindFirstChild("ResultsGui")
			local rgOpen = rg ~= nil and rg:IsA("ScreenGui") and rg.Enabled == true
			local gf = WaveBot.getGameFinished()
			local isFinishing = rgOpen or (gf == "Victory" or gf == "Defeat") or WaveBot.isPlayerRetreated()
			if not isFinishing then return false end

			-- Stop pulsing once End Buttons are already on screen (u612.Listening is already false)
			if rgOpen then
				local btns = rg:FindFirstChild("Buttons")
				if btns and btns:IsA("GuiObject") and btns.Visible then return false end
			end

			local now = os.clock()
			if (now - (State.resultsLastPulseAt or 0)) < 0.12 then return false end
			State.resultsLastPulseAt = now

			local pulsed = false
			if getconnections then
				local okC, conns = pcall(getconnections, UIS.InputBegan)
				if okC and type(conns) == "table" then
					local fakeInp = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.ButtonA }
					local getUpv = (debug and debug.getupvalues) or getupvalues
					for _, c in ipairs(conns) do
						local fn = c and c.Enabled ~= false and c.Function
						if fn and not isProtectedCallback(c) then
							local srcName = (debug and debug.info) and tostring(debug.info(fn, "s") or "") or ""
							if srcName:find("ResultsGui", 1, true) then
								if rgOpen then
									if pcall(fn, fakeInp, false) then pulsed = true end
								elseif allowShortenPreWait and type(getUpv) == "function"
									and (State.gameFinishedAt or 0) > 0 and (now - State.gameFinishedAt) >= 0.70
									and (now - (State.resultsPreWaitSkippedAt or 0)) >= 3.0 then
									-- Shorten the initial 3.25s Victory fanfare wait (u612.Wait before u612.Reset(true)) down to 0.70s!
									local okU, ups = pcall(getUpv, fn)
									if okU and type(ups) == "table" then
										for _, u in pairs(ups) do
											if type(u) == "table" and type(u.SkipStep) == "function" and u.Listening == false and u.Active == false then
												State.resultsPreWaitSkippedAt = now
												if pcall(u.SkipStep) then pulsed = true end
												break
											end
										end
									end
								end
							end
						end
					end
				end
			end

			if not pulsed and rgOpen and VirtualInputManager and GuiService.SelectedObject == nil then
				if isMobileTouchDevice() then
					local cam = Workspace.CurrentCamera
					local vp = cam and cam.ViewportSize
					if vp and vp.X > 100 and vp.Y > 100 then
						if sendTouchTapAt(math.floor(vp.X * 0.12), math.floor(vp.Y * 0.16)) then pulsed = true end
					end
				else
					local okK = pcall(function()
						VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.ButtonA, false, game)
						task.wait(0.02)
						VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.ButtonA, false, game)
					end)
					if okK then pulsed = true end
				end
			end
			return pulsed
		end

		-- Exact native EndlessLocal skipper: calls EndlessLocal's UIS.InputBegan -> u337.SkipStep() with ZERO mouse movement!
		function WaveBot.pulseEndlessIntermissionSkip()
			if State.unloaded or not isInMatch() then return false end
			if not (Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry) then return false end
			if not WaveBot.isEndlessIntermissionOpen() then return false end
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local eg = pg and pg:FindFirstChild("EndlessGui")

			local now = os.clock()
			if (now - (State.endlessLastIntermissionPulseAt or 0)) < 0.14 then return false end
			State.endlessLastIntermissionPulseAt = now

			-- If player disabled game's auto-curse (SkipEndlessVote=false) AND ModifierCards are currently shown -> let player pick manually!
			local skipVoteOn = localPlayer and (localPlayer:GetAttribute("Setting_SkipEndlessVote") == true)
			if not skipVoteOn and eg then
				local mc = eg:FindFirstChild("ModifierCards")
				if mc then
					for _, ch in ipairs(mc:GetChildren()) do
						if ch:IsA("Frame") and ch.Visible then
							return false
						end
					end
				end
			end

			local pulsed = false
			if getconnections then
				local okC, conns = pcall(getconnections, UIS.InputBegan)
				if okC and type(conns) == "table" then
					local fakeInp = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.ButtonA }
					for _, c in ipairs(conns) do
						local fn = c and c.Enabled ~= false and c.Function
						if fn and not isProtectedCallback(c) then
							local srcName = (debug and debug.info) and tostring(debug.info(fn, "s") or "") or ""
							if srcName:find("EndlessLocal", 1, true) then
								if pcall(fn, fakeInp, false) then
									pulsed = true
								end
							end
						end
					end
				end
			end

			if not pulsed and VirtualInputManager and GuiService.SelectedObject == nil then
				if isMobileTouchDevice() then
					local cam = Workspace.CurrentCamera
					local vp = cam and cam.ViewportSize
					if vp and vp.X > 100 and vp.Y > 100 then
						if sendTouchTapAt(math.floor(vp.X * 0.12), math.floor(vp.Y * 0.16)) then pulsed = true end
					end
				else
					local okK = pcall(function()
						VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.ButtonA, false, game)
						task.wait(0.02)
						VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.ButtonA, false, game)
					end)
					if okK then pulsed = true end
				end
			end
			return pulsed
		end

		-- Fast-forwards the ~10s round-clear wait (BOTH ResultsGui & EndlessGui) WITHOUT EVER firing Retry or touching Curse cards!
		function WaveBot.runEndlessSkipBurst()
			if State.unloaded or State.endlessSkipBurstActive or not isInMatch() then return end
			if not (Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry) then return end
			local now = os.clock()
			if (now - (State.endlessLastSkipBurstAt or 0)) < 2.5 then return end

			State.endlessSkipBurstActive = true
			State.endlessLastSkipBurstAt = now
			if (State.gameFinishedAt or 0) <= 0 or (now - State.gameFinishedAt) > 15 then
				State.gameFinishedAt = now
			end
			task.spawn(function()
				fireSafeCutsceneSkipRemotes()
				local t0 = os.clock()
				while (os.clock() - t0) < 12.0 do
					if State.unloaded or not isInMatch() or not State.endlessSkipBurstActive then break end
					local rgPulsed = WaveBot.pulseResultsGuiSkip(true)
					local egOpen = WaveBot.isEndlessIntermissionOpen()
					if egOpen then
						WaveBot.pulseEndlessIntermissionSkip()
					end
					-- Stop burst cleanly once next round has actually started
					if (not rgPulsed) and (not egOpen) and WaveBot.isGameStarted() and WaveBot.getGameFinished() ~= "Victory" and (os.clock() - t0) >= 1.5 then
						break
					end
					task.wait(0.14)
				end
				State.endlessSkipBurstActive = false
			end)
		end

		local function clickExactInvasionRetreatGui()
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local ig = pg and pg:FindFirstChild("InvasionGui")
			if not ig then return false end
			local retF = ig:FindFirstChild("Retreat")
			local retBtn = retF and retF:FindFirstChild("Button")
			if retBtn and retBtn:IsA("GuiButton") then
				clickEndBtnDirect(retBtn, false)
				task.wait(0.15)
			end
			local conf = ig:FindFirstChild("ConfirmRetreatFrame")
			local yesBtn = conf and conf:FindFirstChild("YesButton")
			if yesBtn and yesBtn:IsA("GuiButton") then
				return clickEndBtnDirect(yesBtn, false)
			end
			return false
		end

		local function clickExactResultsButton(btnName)
			local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local rg = pg and pg:FindFirstChild("ResultsGui")
			local btns = rg and rg:FindFirstChild("Buttons")
			local holder = btns and btns:FindFirstChild(btnName)
			local btn = holder and (holder:FindFirstChild("Button") or holder:FindFirstChildWhichIsA("GuiButton", true))
			if btn and btn:IsA("GuiButton") then
				return clickEndBtnDirect(btn, false)
			end
			return false
		end

		-- Smart Endless: after clearing Config.endlessTargetRounds full rounds, instantly Retreat on Round (N+1) Wave 1 -> Skip Defeat -> In-Place Retry(0)!
		function WaveBot.triggerEndlessSurrender(curRound)
			if State.unloaded or not isInMatch() or State.endlessSurrenderActive then return end
			local myMatchId = State.matchId
			if State.endlessSurrenderMatchId == myMatchId then return end

			State.endlessSurrenderMatchId = myMatchId
			State.endlessSurrenderActive = true
			State.retryPulseActive = true
			State.gameFinishedAt = os.clock()

			local clearedRounds = math.max(1, (curRound or 2) - 1)
			notifyUser("Smart Endless", string.format("Cleared %d rounds → Retreat & Instant Retry!", clearedRounds), "flag", 4)

			task.spawn(function()
				local retreatRem = ev:FindFirstChild("RetreatRemote")
				local retreatBind = ev:FindFirstChild("RetreatBindable")
				local retryEv = ev:FindFirstChild("Retry")
				local leaveEv = ev:FindFirstChild("Leave")

				-- Step 1: Wait briefly if GameStarted is still transitioning, then fire exact InvasionGui Retreat sequence!
				local tWaitStart = os.clock()
				while (os.clock() - tWaitStart) < 4.0 do
					if State.unloaded or not isInMatch() or State.matchId ~= myMatchId then break end
					if WaveBot.isRetreatAllowedNow() or WaveBot.isPlayerRetreated() then break end
					task.wait(0.10)
				end

				for sTry = 1, 3 do
					if State.unloaded or not isInMatch() or State.matchId ~= myMatchId or State.retryDecided then break end
					if WaveBot.isPlayerRetreated() or WaveBot.getGameFinished() == "Defeat" then break end
					if sTry == 1 then
						-- Exact client protocol from InvasionGui/Waves L891-892
						if retreatRem and retreatRem:IsA("RemoteEvent") then
							pcall(function() retreatRem:FireServer() end)
						end
						if retreatBind and retreatBind:IsA("BindableEvent") then
							pcall(function() retreatBind:Fire() end)
						end
					else
						clickExactInvasionRetreatGui()
						if retreatRem and retreatRem:IsA("RemoteEvent") then
							pcall(function() retreatRem:FireServer() end)
						end
					end
					local tWaitRet = os.clock()
					while (os.clock() - tWaitRet) < 0.90 do
						if WaveBot.isPlayerRetreated() or WaveBot.getGameFinished() == "Defeat" then break end
						task.wait(0.08)
					end
				end

				-- Step 2: Zip through Defeat ResultsGui AND fire Retry:FireServer(0) (exact ResultsGui L1283 protocol — restarts Round 1 IN-PLACE!)
				State.gameFinishedAt = os.clock()
				for attempt = 1, 10 do
					if State.unloaded or not isInMatch() or State.matchId ~= myMatchId or State.retryDecided then break end
					WaveBot.pulseResultsGuiSkip(true)
					if attempt >= 2 then
						if retryEv and retryEv:IsA("RemoteEvent") then
							pcall(function() retryEv:FireServer(0) end)
						end
						clickExactResultsButton("Retry")
					end
					task.wait(attempt <= 4 and 0.35 or 0.65)
				end

				-- Step 3: Fallback ONLY if server rejected in-place Retry -> Leave to Lobby so Full Auto-Farm re-enters Endless!
				if not State.unloaded and isInMatch() and State.matchId == myMatchId and not State.retryDecided then
					for _ = 1, 4 do
						if State.unloaded or not isInMatch() or State.matchId ~= myMatchId then break end
						clickExactResultsButton("Leave")
						if leaveEv and leaveEv:IsA("RemoteEvent") then
							State.teleportingUntil = os.clock() + 25
							pcall(function() leaveEv:FireServer() end)
						end
						task.wait(0.90)
					end
					if not State.unloaded and isInMatch() and State.matchId == myMatchId and Config.fullAutoFarm and State.rejoinLobbyFn then
						State.rejoinLobbyFn(0.5)
					end
				end

				State.retryPulseActive = false
				if State.matchId == myMatchId then
					task.delay(5.0, function()
						if State.matchId == myMatchId then
							State.endlessSurrenderActive = false
							State.endlessSurrenderMatchId = 0
						end
					end)
				end
			end)
		end

		function WaveBot.triggerInstantVictoryRetry(reason)
			if State.unloaded or not isInMatch() then return end
			local endless = WaveBot.isEndlessMatch() or WaveBot.hasCurseGuiOpen()
			if endless then
				-- ENDLESS ROUND CLEAR (MainBase DEAD): NEVER fire Retry! Run Skip burst so you don't wait 10s before Curse selection!
				if not WaveBot.isMainBaseAlive() then
					if Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry then
						WaveBot.runEndlessSkipBurst()
					end
					return
				end
				-- ENDLESS DEFEAT (MainBase STILL ALIVE): only auto-retry / return to Lobby when enabled and not on Curse GUI!
				local isDefeat, defRetryBtn, defLobbyBtn = WaveBot.hasVisibleDefeatGui()
				local validDefeat = isDefeat or (reason == "Wiped" or reason == "UnitWipeEffect" or reason == "EndStatsScreen")
				if not (Config.endlessAutoRetryOnDefeat and validDefeat and not WaveBot.hasCurseGuiOpen() and WaveBot.isMainBaseAlive()) then
					return
				end
				if State.retryPulseActive or State.retryDecided then return end
				local myMatchId = State.matchId
				if State.retryTriggeredMatchId == myMatchId then return end
				if (os.clock() - (State.matchStartedAt or 0)) < 8.0 then return end

				local retryEv = ev:FindFirstChild("Retry")
				State.retryTriggeredMatchId = myMatchId
				State.retryPulseActive = true
				task.spawn(function()
					task.wait(0.45)
					-- Phase 1: Try Retry first (in case Endless Defeat supports Retry)
					for attempt = 1, 4 do
						if State.unloaded or not isInMatch() or State.matchId ~= myMatchId or State.retryDecided then break end
						if not Config.endlessAutoRetryOnDefeat or WaveBot.hasCurseGuiOpen() or not WaveBot.isMainBaseAlive() then break end
						pcall(WaveBot.pulseResultsGuiSkip, true)
						clickExactResultsButton("Retry")
						local _, liveRetry = WaveBot.hasVisibleDefeatGui()
						if liveRetry then pcall(clickEndBtnDirect, liveRetry, true) end
						if retryEv and retryEv:IsA("RemoteEvent") then pcall(function() retryEv:FireServer(0) end) end
						task.wait(0.75)
					end
					-- Phase 2: If still on Endless Defeat (no Retry in Endless -> only Return to Lobby), fire Leave / click Lobby so Full Auto-Farm starts a new Endless run!
					if not State.unloaded and isInMatch() and State.matchId == myMatchId and not State.retryDecided
						and Config.endlessAutoRetryOnDefeat and not WaveBot.hasCurseGuiOpen() and WaveBot.isMainBaseAlive() then
						local leaveEv = ev:FindFirstChild("Leave")
						for _ = 1, 4 do
							if State.unloaded or not isInMatch() or State.matchId ~= myMatchId then break end
							local isDef2, _, liveLobby = WaveBot.hasVisibleDefeatGui()
							if liveLobby then
								pcall(clickEndBtnDirect, liveLobby, true)
							end
							if leaveEv and leaveEv:IsA("RemoteEvent") then
								State.teleportingUntil = os.clock() + 25
								pcall(function() leaveEv:FireServer() end)
							elseif not isDef2 then
								break
							end
							task.wait(0.85)
						end
						if not State.unloaded and isInMatch() and State.matchId == myMatchId and Config.fullAutoFarm
							and WaveBot.hasVisibleDefeatGui() and State.rejoinLobbyFn then
							State.rejoinLobbyFn(0.5)
						end
					end
					State.retryPulseActive = false
				end)
				return
			end

			-- NORMAL MODES (Chill / Uneasy / Intense / Nightmare): STRICT SAME-DIFFICULTY RETRY (NEVER NEXT!)
			if not Config.skipVictoryAutoRetry then
				if Config.autoSkipEndPrompts then
					pcall(WaveBot.clickEndUiButtons, { allowRetry = false, allowEndlessContinue = false, allowOverlayTap = false, allowServerAndVim = true })
				end
				return
			end

			if State.retryPulseActive or State.retryDecided then return end
			local myMatchId = State.matchId
			if State.retryTriggeredMatchId == myMatchId then return end
			-- Hard safety guard: NEVER fire Retry within first 6 seconds of a match (prevents Wave-1 loop!)
			if (os.clock() - (State.matchStartedAt or 0)) < 6.0 then return end
			if reason == "MainBaseDead" and WaveBot.isMainBaseAlive() then return end

			local retryEv = ev:FindFirstChild("Retry")
			if not (retryEv and retryEv:IsA("RemoteEvent")) then return end

			State.retryTriggeredMatchId = myMatchId
			State.retryPulseActive = true
			task.spawn(function()
				-- Brief pause so server finishes crediting Gold/SP/Crates before Retry fires
				task.wait(0.28)
				for attempt = 1, 8 do
					if State.unloaded or not isInMatch() or not Config.skipVictoryAutoRetry then break end
					if State.matchId ~= myMatchId or State.retryDecided then break end
					if WaveBot.isEndlessMatch() or WaveBot.hasCurseGuiOpen() then break end
					-- Skip ResultsGui animation + Fire Retry(0) FIRST so server votes strictly for REPEAT (never Next Difficulty!)
					pcall(WaveBot.pulseResultsGuiSkip, true)
					pcall(function() retryEv:FireServer(0) end)
					clickExactResultsButton("Retry")
					pcall(WaveBot.clickEndUiButtons, {
						allowRetry = true,
						allowEndlessContinue = false,
						allowOverlayTap = false,
						allowServerAndVim = true,
					})
					task.wait(attempt <= 2 and 0.65 or 0.90)
				end
				State.retryPulseActive = false
			end)
		end

		-- Genuine End-of-Match Trigger 1: server wipes all units with reason "Wiped" on victory/defeat
		local wipeHpEv = ev:FindFirstChild("UpdateUnitHp")
		if wipeHpEv and wipeHpEv:IsA("RemoteEvent") then
			addConn(wipeHpEv.OnClientEvent:Connect(function(_, _, _, _, reason)
				if State.unloaded or not (Config.skipVictoryAutoRetry or Config.autoSkipEndPrompts) then return end
				if reason == "Wiped" then
					task.defer(WaveBot.triggerInstantVictoryRetry, "Wiped")
				end
			end))
		end

		addConn(Workspace.ChildAdded:Connect(function(ch)
			if State.unloaded or not (Config.skipVictoryAutoRetry or Config.autoSkipEndPrompts) or not isInMatch() then return end
			if ch and ch.Name == "UnitWipeEffect" then
				task.defer(WaveBot.triggerInstantVictoryRetry, "UnitWipeEffect")
			end
		end))

		local endDecEv = ev:FindFirstChild("EndVoteDecided")
		if endDecEv and endDecEv:IsA("RemoteEvent") then
			addConn(endDecEv.OnClientEvent:Connect(function(decision)
				if not State.unloaded then
					if decision == "Failed" then
						State.retryDecided = false
						State.retryPulseActive = false
					else
						State.retryDecided = true
						State.retryPulseActive = false
					end
				end
			end))
		end
		local gfVal = ReplicatedStorage:FindFirstChild("GameFinished")
		if gfVal and gfVal:IsA("StringValue") then
			addConn(gfVal.Changed:Connect(function(v)
				if State.unloaded or not isInMatch() then return end
				if v == "Victory" or v == "Defeat" then
					State.gameFinishedAt = os.clock()
					if WaveBot.isEndlessMatch() then
						if v == "Victory" then
							if Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry then
								task.defer(WaveBot.runEndlessSkipBurst)
							end
						elseif v == "Defeat" then
							if Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry then
								task.defer(WaveBot.pulseResultsGuiSkip, true)
							end
							if Config.endlessAutoRetryOnDefeat and not State.endlessSurrenderActive then
								task.defer(WaveBot.triggerInstantVictoryRetry, "EndlessDefeat")
							end
						end
					else
						if Config.skipVictoryAutoRetry then
							task.defer(WaveBot.triggerInstantVictoryRetry, v)
						elseif Config.autoSkipEndPrompts then
							task.defer(WaveBot.pulseResultsGuiSkip, true)
						end
					end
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

-- === FEATURE 9: FAST AUTO-BUY MERCHANT (LOBBY + IN-MATCH/ENDLESS + BULK PARALLEL BUY + LOCALIZED CATEGORIES!) ===
local MerchantBot = {
	ID_ALL_ITEMS = "__ALL_ITEMS__",
	ID_ALL_RUNES = "__ALL_RUNES__",
	ID_ALL_ECHOES = "__ALL_ECHOES__",
	ID_ALL_POTIONS = "__ALL_POTIONS__",
	ID_ALL_EVO = "__ALL_EVO__",
	ID_ALL_CRATES = "__ALL_CRATES__",
	itemTypes = nil,
	evoSet = nil,
	lastBuyAttemptAt = 0,
}

MerchantBot.LEGACY_MAP = {
	["All Runes (Все руны)"] = MerchantBot.ID_ALL_RUNES,
	["All Potions (Все зелья)"] = MerchantBot.ID_ALL_POTIONS,
	["All Echoes (Все эхо)"] = MerchantBot.ID_ALL_ECHOES,
	["Все руны"] = MerchantBot.ID_ALL_RUNES,
	["Все эхо"] = MerchantBot.ID_ALL_ECHOES,
	["Все зелья"] = MerchantBot.ID_ALL_POTIONS,
	["All Runes"] = MerchantBot.ID_ALL_RUNES,
	["All Echoes"] = MerchantBot.ID_ALL_ECHOES,
	["All Potions"] = MerchantBot.ID_ALL_POTIONS,
	["All Items"] = MerchantBot.ID_ALL_ITEMS,
	["All Evo Items"] = MerchantBot.ID_ALL_EVO,
	["All Crates"] = MerchantBot.ID_ALL_CRATES,
}

function MerchantBot.getSpecialList()
	return {
		{ id = MerchantBot.ID_ALL_ITEMS,   label = T("merch_all_items") },
		{ id = MerchantBot.ID_ALL_RUNES,   label = T("merch_all_runes") },
		{ id = MerchantBot.ID_ALL_ECHOES,  label = T("merch_all_echoes") },
		{ id = MerchantBot.ID_ALL_POTIONS, label = T("merch_all_potions") },
		{ id = MerchantBot.ID_ALL_EVO,     label = T("merch_all_evo") },
		{ id = MerchantBot.ID_ALL_CRATES,  label = T("merch_all_crates") },
	}
end

function MerchantBot.labelToId(lbl)
	if type(lbl) ~= "string" then return nil end
	if MerchantBot.LEGACY_MAP[lbl] then return MerchantBot.LEGACY_MAP[lbl] end
	for _, sp in ipairs(MerchantBot.getSpecialList()) do
		if sp.label == lbl or sp.id == lbl then return sp.id end
	end
	return lbl
end

function MerchantBot.idToLabel(id)
	if type(id) ~= "string" then return nil end
	local norm = MerchantBot.LEGACY_MAP[id] or id
	for _, sp in ipairs(MerchantBot.getSpecialList()) do
		if sp.id == norm then return sp.label end
	end
	return norm
end

function MerchantBot.loadCatalog()
	local types = {}
	local evoSet = {}
	local seen = {}
	local runes, echoes, potions, evos, crates, others = {}, {}, {}, {}, {}, {}

	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local evoMod = mods and mods:FindFirstChild("EvolutionsInfo")
		if evoMod and evoMod:IsA("ModuleScript") then
			local evo = require(evoMod)
			if type(evo) == "table" and type(evo.BaseOfItem) == "table" then
				for itemNm in pairs(evo.BaseOfItem) do
					evoSet[tostring(itemNm)] = true
				end
			end
		end
		local iiMod = mods and mods:FindFirstChild("ItemsInfo")
		if not (iiMod and iiMod:IsA("ModuleScript")) then return end
		local ii = require(iiMod)
		if type(ii) ~= "table" or type(ii.Info) ~= "table" then return end
		for name, info in pairs(ii.Info) do
			if type(info) == "table" then
				local nm = tostring(name)
				local it = tostring(info.ItemType or "")
				types[nm] = it
				if it ~= "MusicNote" and not seen[nm] then
					seen[nm] = true
					local low = string.lower(nm)
					if it == "Rune" then
						runes[#runes + 1] = nm
					elseif it == "Echo" then
						echoes[#echoes + 1] = nm
					elseif it == "Potion" then
						potions[#potions + 1] = nm
					elseif evoSet[nm] or it == "Evo" or it == "EvoItem" or it == "Evolution" then
						evoSet[nm] = true
						evos[#evos + 1] = nm
					elseif it == "Crate" or low:find("crate", 1, true) then
						crates[#crates + 1] = nm
					else
						others[#others + 1] = nm
					end
				end
			end
		end
	end)
	for evoNm in pairs(evoSet) do
		if not seen[evoNm] then
			seen[evoNm] = true
			evos[#evos + 1] = evoNm
		end
	end

	table.sort(runes)
	table.sort(echoes)
	table.sort(potions)
	table.sort(evos)
	table.sort(crates)
	table.sort(others)
	MerchantBot.itemTypes = types
	MerchantBot.evoSet = evoSet

	local values = {}
	for _, sp in ipairs(MerchantBot.getSpecialList()) do
		values[#values + 1] = sp.label
	end
	for _, n in ipairs(runes) do values[#values + 1] = n end
	for _, n in ipairs(echoes) do values[#values + 1] = n end
	for _, n in ipairs(potions) do values[#values + 1] = n end
	for _, n in ipairs(evos) do values[#values + 1] = n end
	for _, n in ipairs(crates) do values[#values + 1] = n end
	for _, n in ipairs(others) do values[#values + 1] = n end
	return values
end

function MerchantBot.isItemWanted(itemName)
	if type(itemName) ~= "string" or itemName == "" then return false end
	local wl = Config.merchantWhitelist
	if type(wl) ~= "table" or next(wl) == nil then return false end
	if wl[MerchantBot.ID_ALL_ITEMS] == true then return true end
	if wl[itemName] == true then return true end
	if not MerchantBot.itemTypes then MerchantBot.loadCatalog() end
	local it = MerchantBot.itemTypes and MerchantBot.itemTypes[itemName] or ""
	local isEvo = (MerchantBot.evoSet and MerchantBot.evoSet[itemName] == true) or it == "Evo" or it == "EvoItem" or it == "Evolution"
	local low = string.lower(itemName)
	if wl[MerchantBot.ID_ALL_RUNES] and (it == "Rune" or (low:find("rune", 1, true) and not low:find("crate", 1, true))) then return true end
	if wl[MerchantBot.ID_ALL_POTIONS] and (it == "Potion" or (low:find("potion", 1, true) and not low:find("crate", 1, true))) then return true end
	if wl[MerchantBot.ID_ALL_ECHOES] and (it == "Echo" or low:find("echo", 1, true)) then return true end
	if wl[MerchantBot.ID_ALL_EVO] and isEvo then return true end
	if wl[MerchantBot.ID_ALL_CRATES] and (it == "Crate" or low:find("crate", 1, true)) then return true end
	for k, active in pairs(wl) do
		if active == true and type(k) == "string" then
			local norm = MerchantBot.LEGACY_MAP[k] or k
			if norm == MerchantBot.ID_ALL_ITEMS then return true
			elseif norm == MerchantBot.ID_ALL_RUNES and (it == "Rune" or (low:find("rune", 1, true) and not low:find("crate", 1, true))) then return true
			elseif norm == MerchantBot.ID_ALL_POTIONS and (it == "Potion" or (low:find("potion", 1, true) and not low:find("crate", 1, true))) then return true
			elseif norm == MerchantBot.ID_ALL_ECHOES and (it == "Echo" or low:find("echo", 1, true)) then return true
			elseif norm == MerchantBot.ID_ALL_EVO and isEvo then return true
			elseif norm == MerchantBot.ID_ALL_CRATES and (it == "Crate" or low:find("crate", 1, true)) then return true
			elseif string.lower(k) == low then return true end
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

function MerchantBot.isMerchantAvailableNow()
	if isInLobby() then return true end
	if isInMatch() then
		local mi = ReplicatedStorage:FindFirstChild("MapInfo")
		if mi and mi:GetAttribute("MerchantHere") == true then return true end
		if Workspace:FindFirstChild("MerchantVisit") ~= nil then return true end
	end
	return false
end

function MerchantBot.formatBoughtSummary(countsMap, orderList)
	local parts = {}
	for _, nm in ipairs(orderList) do
		local c = countsMap[nm] or 0
		if c > 0 then
			parts[#parts + 1] = c > 1 and (tostring(c) .. "x " .. nm) or nm
		end
	end
	return table.concat(parts, ", ")
end

-- High-speed bulk + parallel-burst Merchant buyer (eats ALL wanted stock in <0.5s, works in Lobby AND brief Endless visits!)
function MerchantBot.buySelectedOffers()
	if State.merchantRunning then return 0, "" end
	if type(Config.merchantWhitelist) ~= "table" or next(Config.merchantWhitelist) == nil then
		return -1, ""
	end
	local ev = getEvents()
	local getOff = ev and ev:FindFirstChild("GetMerchantOffers")
	local buyOff = ev and ev:FindFirstChild("BuyMerchantOffer")
	if not (getOff and getOff:IsA("RemoteFunction") and buyOff and buyOff:IsA("RemoteFunction")) then
		return 0, ""
	end

	State.merchantRunning = true
	MerchantBot.lastBuyAttemptAt = os.clock()
	local totalBought = 0
	local boughtCounts = {}
	local boughtOrder = {}

	local function recordBuy(itemName, qty)
		qty = math.max(1, math.floor(tonumber(qty) or 1))
		totalBought = totalBought + qty
		if not boughtCounts[itemName] then
			boughtCounts[itemName] = qty
			boughtOrder[#boughtOrder + 1] = itemName
		else
			boughtCounts[itemName] = boughtCounts[itemName] + qty
		end
	end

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

		-- Gather all wanted & in-stock offers
		local plan = {}
		local allOffersWanted = true
		for k, offer in pairs(offerList) do
			if type(offer) == "table" then
				local itemName = offer.Item or offer.ItemName or offer.Name or offer.Reward or (type(k) == "string" and k or nil)
				if type(itemName) == "string" and itemName ~= "" then
					local soldOut = (offer.SoldOut == true) or (offer.Purchased == true) or (offer.Bought == true)
					local stock = tonumber(offer.Stock or offer.Remaining or offer.Left or offer.AmountLeft or offer.MaxPurchases)
					local boughtAlready = tonumber(offer.PurchasedCount or offer.BoughtCount) or 0
					if stock ~= nil and offer.MaxPurchases ~= nil and offer.Remaining == nil and offer.Stock == nil then
						stock = stock - boughtAlready
					end
					if not soldOut and (stock == nil or stock > 0) then
						if MerchantBot.isItemWanted(itemName) then
							local price = tonumber(offer.Price or offer.Cost or offer.Gold or offer.GoldCost) or 0
							plan[#plan + 1] = {
								k = k,
								offer = offer,
								itemName = itemName,
								idxArg = tonumber(offer.Index or offer.Id or k) or k,
								stock = math.clamp(stock or 1, 1, 250),
								price = price,
							}
						else
							allOffersWanted = false
						end
					end
				end
			end
		end
		if #plan == 0 then return end

		-- Fast-path 1: If user wants ALL in-stock offers & has no gold reserve floor, try BuyAllMerchant first!
		local buyAllRf = ev:FindFirstChild("BuyAllMerchant")
		if allOffersWanted and minReserve <= 0 and buyAllRf and buyAllRf:IsA("RemoteFunction") then
			local okAll, resAll = pcall(function()
				if rawOffers.Period ~= nil then return buyAllRf:InvokeServer(rawOffers.Period) end
				return buyAllRf:InvokeServer()
			end)
			if okAll and MerchantBot.isBuySuccess(resAll) then
				for _, p in ipairs(plan) do
					recordBuy(p.itemName, p.stock)
				end
				return
			end
		end

		-- Fast-path 2: Per-offer bulk quantity invoke, with parallel batch-8 burst fallback!
		local singleJobs = {}
		for _, p in ipairs(plan) do
			if State.unloaded then break end
			local availGold = currentGold ~= nil and math.max(0, currentGold - minReserve) or nil
			local qty = p.stock
			if availGold ~= nil and p.price > 0 then
				qty = math.min(qty, math.floor(availGold / p.price))
			end
			if qty > 0 then
				local boughtBulk = false
				if rawOffers.Period ~= nil and qty > 1 then
					-- Try native bulk qty call (total price first, then unit price)
					local okB1, resB1 = pcall(function()
						return buyOff:InvokeServer(p.idxArg, p.itemName, rawOffers.Period, qty, p.price * qty)
					end)
					if okB1 and MerchantBot.isBuySuccess(resB1) then
						boughtBulk = true
					else
						local okB2, resB2 = pcall(function()
							return buyOff:InvokeServer(p.idxArg, p.itemName, rawOffers.Period, qty, p.price)
						end)
						if okB2 and MerchantBot.isBuySuccess(resB2) then
							boughtBulk = true
						end
					end
					if boughtBulk then
						recordBuy(p.itemName, qty)
						if currentGold ~= nil and p.price > 0 then
							currentGold = math.max(0, currentGold - p.price * qty)
						end
					end
				end
				if not boughtBulk then
					-- Reserve gold budget and enqueue parallel qty=1 invokes
					if currentGold ~= nil and p.price > 0 then
						currentGold = math.max(0, currentGold - p.price * qty)
					end
					for _ = 1, qty do
						singleJobs[#singleJobs + 1] = p
					end
				end
			end
		end

		-- Execute queued single buys in fast parallel waves (8 concurrent invokes per wave -> ~0.3s for 20+ items!)
		if #singleJobs > 0 then
			local BATCH = 8
			local periodVal = rawOffers.Period
			local i = 1
			while i <= #singleJobs and not State.unloaded do
				local waveEnd = math.min(#singleJobs, i + BATCH - 1)
				local pending = waveEnd - i + 1
				for j = i, waveEnd do
					local job = singleJobs[j]
					task.spawn(function()
						local okThis = false
						if periodVal ~= nil then
							local ok5, res5 = pcall(function()
								return buyOff:InvokeServer(job.idxArg, job.itemName, periodVal, 1, job.price)
							end)
							if ok5 and MerchantBot.isBuySuccess(res5) then
								okThis = true
							end
						end
						if not okThis then
							for _, keyArg in ipairs({ job.offer.Id, job.offer.OfferId, job.offer.Index, job.k, job.itemName }) do
								if keyArg ~= nil then
									local okB, resB = pcall(function() return buyOff:InvokeServer(keyArg) end)
									if okB and MerchantBot.isBuySuccess(resB) then
										okThis = true
										break
									end
								end
							end
						end
						if okThis then
							recordBuy(job.itemName, 1)
						end
						pending = pending - 1
					end)
				end
				local tW = os.clock()
				while pending > 0 and (os.clock() - tW) < 2.2 and not State.unloaded do
					task.wait(0.02)
				end
				i = waveEnd + 1
			end
		end
	end)

	State.merchantRunning = false
	local summaryStr = MerchantBot.formatBoughtSummary(boughtCounts, boughtOrder)
	return totalBought, summaryStr
end

local function runAutoMerchantPurchase(fromMatchVisit)
	if State.unloaded or not Config.autoBuyMerchant or State.merchantRunning then return end
	if not MerchantBot.isMerchantAvailableNow() then return end
	task.spawn(function()
		local cnt, summary = MerchantBot.buySelectedOffers()
		if cnt > 0 and summary ~= "" then
			notifyUser("Merchant", T("merch_bought") .. summary, "shopping-bag", 4)
			if Config.tgEnabled and Config.tgNotifyMerchant and State.tgSendFn then
				State.tgSendFn(string.format(T("tg_merch_msg"), summary), false, false, false)
			end
			if State.farmRefreshFn then State.farmRefreshFn() end
		elseif fromMatchVisit and cnt == 0 then
			-- Brief retry 0.45s later in case server populated match Merchant offers right after MerchantVisit spawned
			task.wait(0.45)
			if not State.unloaded and Config.autoBuyMerchant and MerchantBot.isMerchantAvailableNow() then
				local cnt2, summary2 = MerchantBot.buySelectedOffers()
				if cnt2 > 0 and summary2 ~= "" then
					notifyUser("Merchant", T("merch_bought") .. summary2, "shopping-bag", 4)
					if Config.tgEnabled and Config.tgNotifyMerchant and State.tgSendFn then
						State.tgSendFn(string.format(T("tg_merch_msg"), summary2), false, false, false)
					end
					if State.farmRefreshFn then State.farmRefreshFn() end
				end
			end
		end
	end)
end

local function runAutoClaimAchievementsInLobby()
	if State.unloaded or not Config.autoClaimAchievementsLobby or not isInLobby() or State.achievClaimRunning then return end
	State.achievClaimRunning = true
	task.spawn(function()
		local cnt = claimAllReadyAchievements()
		if cnt > 0 then
			notifyUser(T("sec_achiev"), T("achiev_done") .. tostring(cnt), "award", 3.5)
			if State.farmRefreshFn then State.farmRefreshFn() end
		end
		State.achievClaimRunning = false
	end)
end

-- Hook upgrade confirmation, Lobby Merchant restock, In-Match MerchantVisit/MerchantHere, and Lobby Achievements auto-claim!
do
	local ev = getEvents()
	if ev then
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
				State.pendingMerchantAt = os.clock() + 0.35
			end
		end))
		addConn(localPlayer:GetAttributeChangedSignal("Alert_Merchant"):Connect(function()
			if not State.unloaded and Config.autoBuyMerchant and localPlayer:GetAttribute("Alert_Merchant") == true then
				State.pendingMerchantAt = os.clock() + 0.25
			end
		end))
		addConn(localPlayer:GetAttributeChangedSignal("AchievementsClaimable"):Connect(function()
			if not State.unloaded and Config.autoClaimAchievementsLobby and isInLobby() then
				local val = tonumber(localPlayer:GetAttribute("AchievementsClaimable")) or 0
				if val > 0 then
					task.delay(0.5, runAutoClaimAchievementsInLobby)
				end
			end
		end))
	end
	-- Instant In-Match Merchant hooks (fires the millisecond Merchant appears between rounds even with AutoReady!)
	local miMerch = ReplicatedStorage:FindFirstChild("MapInfo")
	if miMerch then
		addConn(miMerch:GetAttributeChangedSignal("MerchantHere"):Connect(function()
			if not State.unloaded and Config.autoBuyMerchant and miMerch:GetAttribute("MerchantHere") == true then
				runAutoMerchantPurchase(true)
			end
		end))
	end
	addConn(Workspace.ChildAdded:Connect(function(ch)
		if not State.unloaded and Config.autoBuyMerchant and ch and ch.Name == "MerchantVisit" then
			runAutoMerchantPurchase(true)
		end
	end))
end

-- Periodic gameplay, wave-spawner, auto-upgrade & merchant loop
task.spawn(function()
	local lastUpgradeAt = 0
	local lastRuneAt = 0
	local lastMerchantAt = 0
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

			if isInMatch() then
				-- Native ResultsGui Skip works in ALL modes (Endless + Normal + Retreat) with zero cursor impact!
				if (Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry) and WaveBot.pulseResultsGuiSkip then
					pcall(WaveBot.pulseResultsGuiSkip, true)
				end

				local isEndless = WaveBot.isEndlessMatch and WaveBot.isEndlessMatch() or false
				if isEndless then
					-- ENDLESS MODE: Native ResultsGui + EndlessLocal skip + Smart Endless Auto-Retreat -> In-Place Retry(0)!
					local endReason = State.pendingEndMatchReason
					State.pendingEndMatchReason = nil
					local curRound = WaveBot.getCurrentRound and WaveBot.getCurrentRound() or 1
					if curRound ~= (State.endlessLastRound or 1) then
						State.endlessLastRound = curRound
						State.endlessRoundChangedAt = now
					end

					local intermissionOpen = WaveBot.isEndlessIntermissionOpen and WaveBot.isEndlessIntermissionOpen() or false
					if intermissionOpen then
						if Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry then
							pcall(WaveBot.pulseEndlessIntermissionSkip)
						end
					end

					-- Smart Endless: fire Retreat the EXACT instant Round (N+1) becomes active (GameStarted == true)!
					local tgtRounds = math.floor(tonumber(Config.endlessTargetRounds) or 0)
					if tgtRounds > 0 and curRound >= (tgtRounds + 1) and (not intermissionOpen)
						and (not State.endlessSurrenderActive) and (not State.retryDecided) then
						if WaveBot.isRetreatAllowedNow and WaveBot.isRetreatAllowedNow() then
							WaveBot.triggerEndlessSurrender(curRound)
						end
					end

					local baseAlive = WaveBot.isMainBaseAlive and WaveBot.isMainBaseAlive() or false
					if baseAlive then
						State.sawMainBaseAlive = true
						if Config.endlessAutoRetryOnDefeat and not State.endlessSurrenderActive and not State.retryDecided and not State.retryPulseActive
							and (now - (State.matchStartedAt or 0)) >= 8.0 then
							local gfNow = WaveBot.getGameFinished and WaveBot.getGameFinished() or ""
							local isDef = (gfNow == "Defeat") or (WaveBot.hasVisibleDefeatGui and WaveBot.hasVisibleDefeatGui())
							if isDef or endReason == "EndStatsScreen" then
								WaveBot.triggerInstantVictoryRetry(isDef and "EndlessDefeat" or endReason)
							end
						end
					else
						-- Endless round cleared (MainBase dead) -> trigger fast-skip burst!
						if State.sawMainBaseAlive or endReason ~= nil then
							State.sawMainBaseAlive = false
							if (Config.autoSkipEndPrompts or Config.skipVictoryAutoRetry) and WaveBot.runEndlessSkipBurst then
								WaveBot.runEndlessSkipBurst()
							end
						end
					end
				else
					-- NORMAL MODES (Chill..Nightmare): ONLY pure cutscene Skip + STRICT Retry (NEVER clicks Next/Continue!)
					if Config.autoSkipEndPrompts and not Config.skipVictoryAutoRetry and WaveBot.clickEndUiButtons then
						pcall(WaveBot.clickEndUiButtons, {
							allowRetry = false,
							allowEndlessContinue = false,
							allowOverlayTap = false,
							allowServerAndVim = true,
						})
					end
					if Config.skipVictoryAutoRetry then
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
				end
			else
				State.isEndlessMatch = false
				State.endlessKnownNormal = false
				State.endlessSkipBurstActive = false
				State.endlessSurrenderActive = false
				State.endlessSurrenderMatchId = 0
			end

			if Config.autoAbilities and isInMatch() then
				pcall(runAutoAbilitiesTick)
			end

			if Config.autoUpgradeUnits and isInLobby() and not State.upgradeRunning then
				if (now - lastUpgradeAt) >= 3.5 then
					lastUpgradeAt = now
					task.spawn(upgradeAllReadyUnits)
				end
			end

			if Config.autoUpgradeRunes and isInLobby() and not State.runeUpgradeRunning then
				if (now - lastRuneAt) >= 4.0 then
					lastRuneAt = now
					task.spawn(RuneUpg.upgradeAllReadyRunes)
				end
			end

			-- Merchant Auto-Buy works in BOTH Lobby AND In-Match whenever MerchantHere / MerchantVisit is active!
			if Config.autoBuyMerchant and not State.merchantRunning and MerchantBot.isMerchantAvailableNow() then
				local dueMerch = (State.pendingMerchantAt > 0 and now >= State.pendingMerchantAt)
				local minInterval = isInMatch() and 2.0 or 6.0
				if dueMerch or (now - lastMerchantAt) >= minInterval then
					State.pendingMerchantAt = 0
					lastMerchantAt = now
					runAutoMerchantPurchase(isInMatch())
				end
			end
		end

		task.wait(0.08)
	end
end)


-- === FEATURE 11: LOBBY TELEPORTS (DYNAMIC FLOOR-SAFE RAYCAST + EXACT VERIFIED POINTS) ===
local LobbyTP = {}

function LobbyTP.getFloorPos(x, refY, z)
	local lobby = Workspace:FindFirstChild("Lobby")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = lobby and { lobby } or { Workspace }
	local origin = Vector3.new(x, math.max(refY or 25, 28), z)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -90, 0), rp)
	if hit and hit.Position then
		return Vector3.new(x, hit.Position.Y + 3.2, z)
	end
	return Vector3.new(x, math.clamp((refY or 8) - 2, 4, 18), z)
end

function LobbyTP.pivotSafe(pos)
	local char = localPlayer and localPlayer.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if not (char and hrp) then return false end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(CFrame.new(pos))
		hrp.CFrame = CFrame.new(pos)
	end)
	return true
end

function LobbyTP.findBillboardPos(keyword, fallbackVec)
	local lobby = Workspace:FindFirstChild("Lobby")
	local mb = lobby and lobby:FindFirstChild("MainBillboards")
	local kw = string.lower(keyword)
	if mb then
		for _, d in ipairs(mb:GetDescendants()) do
			if d:IsA("TextLabel") and string.lower(tostring(d.Text or "")):find(kw, 1, true) then
				local bp = d:FindFirstAncestorWhichIsA("BasePart")
				if bp then return bp.Position end
				local bg = d:FindFirstAncestorOfClass("BillboardGui")
				if bg and bg.Adornee and bg.Adornee:IsA("BasePart") then return bg.Adornee.Position end
			end
		end
	end
	return fallbackVec
end

function LobbyTP.findEmptyJoinArea()
	local lobby = Workspace:FindFirstChild("Lobby")
	local pi = lobby and lobby:FindFirstChild("PlayIsland")
	local ja = pi and pi:FindFirstChild("JoinAreas")
	if not ja then return nil, nil end
	local emptyPads, anyPads = {}, {}
	for _, area in ipairs(ja:GetChildren()) do
		local isEmpty = false
		local padPos = nil
		local touchPart = nil
		for _, d in ipairs(area:GetDescendants()) do
			if d:IsA("TextLabel") then
				local txt = tostring(d.Text or ""):gsub("%s+", "")
				if txt == "0/4" then isEmpty = true end
			elseif d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") then
				touchPart = d.Parent
			end
		end
		if touchPart then
			padPos = touchPart.Position + Vector3.new(0, 3.0, 0)
		else
			local bp = area:FindFirstChild("BillboardPart") or area:FindFirstChildWhichIsA("BasePart", true)
			if bp then
				padPos = LobbyTP.getFloorPos(bp.Position.X, bp.Position.Y, bp.Position.Z)
			end
		end
		if padPos then
			local rec = { area = area, pos = padPos, touchPart = touchPart }
			anyPads[#anyPads + 1] = rec
			if isEmpty then emptyPads[#emptyPads + 1] = rec end
		end
	end
	if #emptyPads > 0 then
		return emptyPads[math.random(1, #emptyPads)], emptyPads
	end
	if #anyPads > 0 then
		return anyPads[1], anyPads
	end
	return nil, nil
end

function LobbyTP.getApproachPosForPad(padPos)
	-- Step ~8.5 studs inward toward PlayIsland center (0, y, 88) so we always start on solid floor just OUTSIDE the dome!
	local anchor = Vector3.new(-0.4, padPos.Y, 88.0)
	local toIn = Vector3.new(anchor.X - padPos.X, 0, anchor.Z - padPos.Z)
	local dir = toIn.Magnitude > 1.0 and toIn.Unit or Vector3.new(0, 0, -1)
	local rawOut = padPos + dir * 8.5
	return LobbyTP.getFloorPos(rawOut.X, padPos.Y + 6, rawOut.Z)
end

function LobbyTP.pulsePadTouch(rec)
	if not (rec and rec.touchPart and firetouchinterest) then return end
	local char = localPlayer and localPlayer.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if not hrp then return end
	pcall(firetouchinterest, hrp, rec.touchPart, 0)
	task.delay(0.08, function()
		if hrp and hrp.Parent and rec.touchPart and rec.touchPart.Parent then
			pcall(firetouchinterest, hrp, rec.touchPart, 1)
		end
	end)
end

-- Physically crosses the JoinArea dome boundary (pivot just outside -> MoveTo inside + micro-hop), guaranteeing server .Touched even on Android!
function LobbyTP.walkIntoPlayPad(rec, stopWhenFn)
	if not rec or not rec.pos then return false end
	local char = localPlayer and localPlayer.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and hrp) then return false end

	local padPos = rec.pos
	local approachPos = LobbyTP.getApproachPosForPad(padPos)
	-- Step A: Land cleanly just outside the dome first so server sees a real outside -> inside crossing
	LobbyTP.pivotSafe(approachPos)
	task.wait(0.16)
	if State.unloaded or (stopWhenFn and stopWhenFn()) then return true end

	-- Step B: Physically walk straight into the dome center!
	if hum and hum.Health > 0 then
		pcall(function() hum:MoveTo(padPos) end)
	else
		LobbyTP.pivotSafe(padPos)
	end
	LobbyTP.pulsePadTouch(rec)

	local tWalk = os.clock()
	local nudgedJump = false
	while (os.clock() - tWalk) < 1.35 do
		if State.unloaded or (stopWhenFn and stopWhenFn()) then
			if hum and hrp and hrp.Parent then pcall(function() hum:MoveTo(hrp.Position) end) end
			return true
		end
		if (hrp.Position - padPos).Magnitude <= 3.2 and not nudgedJump then
			nudgedJump = true
			LobbyTP.pulsePadTouch(rec)
			if hum and hum.Health > 0 then pcall(function() hum.Jump = true end) end
		end
		task.wait(0.08)
	end

	-- Step C: If character was blocked by geometry while walking in, step directly onto pad + active walk/jump nudge
	if not (stopWhenFn and stopWhenFn()) then
		if (hrp.Position - padPos).Magnitude > 4.5 then
			LobbyTP.pivotSafe(padPos + Vector3.new(0, 1.0, 0))
			task.wait(0.08)
		end
		LobbyTP.pulsePadTouch(rec)
		if hum and hum.Health > 0 then
			pcall(function()
				hum.Jump = true
				hum:MoveTo(padPos + Vector3.new(2.2, 0, 0))
			end)
		end
	end
	return true
end

function LobbyTP.toTarget(kind)
	if not isInLobby() then return false, T("tp_not_lobby") end
	if kind == "play_pad" then
		local rec = LobbyTP.findEmptyJoinArea()
		if rec then
			task.spawn(function()
				LobbyTP.walkIntoPlayPad(rec, function() return State.mmGuiOpen == true end)
			end)
			return true, T("tp_ok") .. "Play (0/4)"
		end
		LobbyTP.pivotSafe(LobbyTP.getFloorPos(-0.4, 8.1, 123.8))
		return true, T("tp_ok") .. "Play"
	elseif kind == "play_near" then
		LobbyTP.pivotSafe(LobbyTP.getFloorPos(-0.4, 15, 82.0))
		return true, T("tp_ok") .. "Play Island"
	elseif kind == "merchant" then
		local bp = LobbyTP.findBillboardPos("merchant", Vector3.new(101.8, 10.2, -22.5))
		LobbyTP.pivotSafe(LobbyTP.getFloorPos(bp.X, bp.Y, bp.Z))
		return true, T("tp_ok") .. "Merchant"
	elseif kind == "craft" then
		local bp = LobbyTP.findBillboardPos("craft", Vector3.new(-103.5, 10.2, -22.5))
		LobbyTP.pivotSafe(LobbyTP.getFloorPos(bp.X, bp.Y, bp.Z))
		return true, T("tp_ok") .. "Craft"
	elseif kind == "leaderboards" then
		local bp = LobbyTP.findBillboardPos("leaderboard", Vector3.new(0, 10.2, -126.1))
		LobbyTP.pivotSafe(LobbyTP.getFloorPos(bp.X, bp.Y, bp.Z))
		return true, T("tp_ok") .. "Leaderboards"
	elseif kind == "well" then
		local lobby = Workspace:FindFirstChild("Lobby")
		if lobby then
			for _, d in ipairs(lobby:GetDescendants()) do
				local dl = string.lower(d.Name)
				if (d:IsA("Model") or d:IsA("BasePart")) and (dl:find("well", 1, true) or dl:find("wish", 1, true)) then
					local p = d:IsA("BasePart") and d.Position or (d:IsA("Model") and d:GetPivot().Position)
					if p then
						LobbyTP.pivotSafe(LobbyTP.getFloorPos(p.X, p.Y + 6, p.Z))
						return true, T("tp_ok") .. "Well of Wishes"
					end
				end
			end
		end
		return false, "Well of Wishes not found in Lobby"
	end
	return false, "Unknown TP"
end

-- === FEATURE 11B: CHRISTMAS GIFTS & SNOWBALLS HELPER (INTEGRATED INTO RTD v3.17) ===
local XmasBot = (function()
	local ANCHOR_FOLDER_NAME = "__CsRtdXmasAnchors"
	local DUMP_FILE = "rtd_xmas_dump.txt"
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

	local X = {
		COLOR_NAMES = COLOR_NAMES,
		ESP_STYLES = ESP_STYLES,
		MOVE_MODES = MOVE_MODES,
		espEntries = {},
		activeGifts = {},
		nearestGift = nil,
		tracerLine = nil,
		tracerConn = nil,
		isCollecting = false,
		lastHudText = "",
		startSnowballs = localPlayer and (tonumber(localPlayer:GetAttribute("Snowballs")) or 0) or 0,
		openedSession = 0,
		lastWaitingCount = -1,
		giftMod = nil,
		snowMod = nil,
		openRemote = nil,
		selectedGiftKey = nil,
		dropdownRef = nil,
	}

	local espRootFolder = Instance.new("Folder")
	espRootFolder.Name = "CsRtdXmasEspStore"
	espRootFolder.Parent = screenGui

	local oldAnch = Workspace:FindFirstChild(ANCHOR_FOLDER_NAME)
	if oldAnch then pcall(function() oldAnch:Destroy() end) end
	local anchorFolder = Instance.new("Folder")
	anchorFolder.Name = ANCHOR_FOLDER_NAME
	anchorFolder.Parent = Workspace

	-- Floating Xmas HUD inside existing screenGui
	local hudFrame = Instance.new("Frame")
	hudFrame.Name = "RtdXmasHud"
	hudFrame.Size = UDim2.fromOffset(296, 122)
	hudFrame.Position = UDim2.fromOffset(18, 92)
	hudFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	hudFrame.BackgroundTransparency = 0.14
	hudFrame.BorderSizePixel = 0
	hudFrame.Active = true
	hudFrame.Visible = false
	hudFrame.ZIndex = 120
	hudFrame.Parent = screenGui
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
	hudHeader.Text = "RTD XMAS • v3.17"
	hudHeader.ZIndex = 121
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
	btnMin.ZIndex = 122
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
	hudBody.ZIndex = 121
	hudBody.Parent = hudFrame

	local defaultHudPos = hudFrame.Position
	State.xmasHudFrameRef = hudFrame
	if type(State.savedXmasLayout) == "table" then
		local xd = State.savedXmasLayout
		if type(xd.xo) == "number" and type(xd.yo) == "number" then
			hudFrame.Position = UDim2.new(xd.xs or 0, xd.xo, xd.ys or 0, xd.yo)
		end
	end

	function X.applyHudCompact()
		if Config.xmasHudCompact then
			hudFrame.Size = UDim2.fromOffset(248, 60)
			hudBody.TextSize = 11
		else
			hudFrame.Size = UDim2.fromOffset(296, 122)
			hudBody.TextSize = 12
		end
	end
	X.applyHudCompact()

	function X.resetHudPosition()
		hudFrame.Position = defaultHudPos
		saveHudLayout()
	end

	do
		local dragging, activeInp, dragStart, startPos, moved = false, nil, nil, nil, false
		addConn(hudFrame.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging, activeInp, dragStart, startPos, moved = true, inp, inp.Position, hudFrame.Position, false
			end
		end))
		addConn(UIS.InputChanged:Connect(function(inp)
			if not dragging then return end
			if inp == activeInp or (activeInp and activeInp.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement) then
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

	addConn(btnMin.MouseButton1Click:Connect(function()
		Config.xmasHudCompact = not Config.xmasHudCompact
		X.applyHudCompact()
		if State.syncWindFn then pcall(State.syncWindFn) end
	end))

	local function loadModules()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		if mods then
			if not X.giftMod then
				local gm = mods:FindFirstChild("ChristmasGiftsInfo")
				if gm and gm:IsA("ModuleScript") then
					local ok, res = pcall(require, gm)
					if ok and type(res) == "table" then X.giftMod = res end
				end
			end
			if not X.snowMod then
				local sm = mods:FindFirstChild("SnowballsInfo")
				if sm and sm:IsA("ModuleScript") then
					local ok, res = pcall(require, sm)
					if ok and type(res) == "table" then X.snowMod = res end
				end
			end
		end
		local evs = getEvents()
		if evs then
			local og = evs:FindFirstChild("OpenChristmasGift")
			if og and og:IsA("RemoteFunction") then X.openRemote = og end
		end
	end
	loadModules()

	local function getGiftCfg()
		return X.giftMod and type(X.giftMod.Config) == "table" and X.giftMod.Config or nil
	end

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
		if math.abs(ang) <= 22.5 then return "↑", T("xmas_dir_n")
		elseif ang > 22.5 and ang <= 67.5 then return "↗", T("xmas_dir_ne")
		elseif ang > 67.5 and ang <= 112.5 then return "→", T("xmas_dir_e")
		elseif ang > 112.5 and ang <= 157.5 then return "↘", T("xmas_dir_se")
		elseif ang > 157.5 or ang < -157.5 then return "↓", T("xmas_dir_s")
		elseif ang >= -157.5 and ang < -112.5 then return "↙", T("xmas_dir_sw")
		elseif ang >= -112.5 and ang < -67.5 then return "←", T("xmas_dir_w")
		else return "↖", T("xmas_dir_nw") end
	end

	local function dumpValue(val, depth, maxDepth, seen)
		depth = depth or 0
		maxDepth = maxDepth or 6
		seen = seen or {}
		local tv = typeof(val)
		if tv == "string" then return string.format("%q", val)
		elseif tv == "number" then
			if math.floor(val) == val then return tostring(val) end
			return string.format("%.3f", val)
		elseif tv == "boolean" or tv == "nil" then return tostring(val)
		elseif tv == "Vector3" then return string.format("V3(%.2f, %.2f, %.2f)", val.X, val.Y, val.Z)
		elseif tv == "CFrame" then return string.format("CF(%.2f, %.2f, %.2f)", val.X, val.Y, val.Z)
		elseif tv == "Instance" then return val:GetFullName() .. " [" .. val.ClassName .. "]"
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
			if #keys == 0 then seen[val] = nil return "{}" end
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

	local function getOpenedSet()
		local cfg = getGiftCfg()
		local attrName = (cfg and cfg.OpenedAttribute) or "ChristmasGiftsOpened"
		local out = {}
		if X.giftMod and type(X.giftMod.GetOpened) == "function" then
			local ok, res = pcall(X.giftMod.GetOpened, localPlayer)
			if ok and type(res) == "table" then
				for k, v in pairs(res) do
					if type(k) == "string" and v then out[k] = true
					elseif type(v) == "string" and v ~= "" then out[v] = true end
				end
			end
		end
		local raw = localPlayer and localPlayer:GetAttribute(attrName)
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

	function X.scanActiveGifts()
		if not isInLobby() then
			table.clear(X.activeGifts)
			X.nearestGift = nil
			return X.activeGifts
		end
		local cfg = getGiftCfg()
		local idAttr = (cfg and cfg.IdAttribute) or "GiftId"
		local waitAttr = (cfg and cfg.Random and cfg.Random.WaitingAttribute) or "ChristmasGiftsWaiting"
		local openedSet = getOpenedSet()
		local myPos = getMyPos()

		local physModels = {}
		local gf = findWorkspaceGiftFolder()
		if gf then
			for _, ch in ipairs(gf:GetChildren()) do
				if ch:IsA("Model") or ch:IsA("BasePart") then
					local p = getObjPos(ch)
					local gid = ch:GetAttribute(idAttr) or ch:GetAttribute("GiftId")
					if (type(gid) ~= "string" or gid == "") and X.giftMod and type(X.giftMod.GetId) == "function" then
						local okI, resI = pcall(X.giftMod.GetId, ch)
						if okI and type(resI) == "string" and resI ~= "" then gid = resI end
					end
					if type(gid) ~= "string" or gid == "" then gid = ch.Name end
					if p then physModels[#physModels + 1] = { obj = ch, id = gid, pos = p } end
				end
			end
		end

		local result = {}
		local usedPhys = {}
		local waitRaw = localPlayer and localPlayer:GetAttribute(waitAttr)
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

		for idx, pm in ipairs(physModels) do
			if not usedPhys[idx] then
				local isRand = parseVec3String(pm.id) ~= nil
				local isOpened = (not isRand) and (openedSet[pm.id] == true)
				if not isOpened or Config.xmasEspShowOpened then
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

		X.activeGifts = result
		X.nearestGift = nil
		for _, g in ipairs(result) do
			if not g.opened then X.nearestGift = g break end
		end
		return result
	end

	local function removeEspEntry(key)
		local e = X.espEntries[key]
		if not e then return end
		if e.hl and e.hl.Parent then pcall(function() e.hl:Destroy() end) end
		if e.bb and e.bb.Parent then pcall(function() e.bb:Destroy() end) end
		if e.anchor and e.anchor.Parent then pcall(function() e.anchor:Destroy() end) end
		X.espEntries[key] = nil
	end

	function X.clearAllEsp()
		for k in pairs(X.espEntries) do removeEspEntry(k) end
	end

	local function ensureGiftEsp(g)
		local e = X.espEntries[g.key]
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

			e = { key = g.key, anchor = anchor, hl = nil, bb = bb, dot = dot, lbl = lbl, lastStyle = "", lastText = "", lastCol = nil }
			X.espEntries[g.key] = e
		else
			if targetPart and e.bb.Adornee ~= targetPart then
				e.bb.Adornee = targetPart
				if e.anchor and e.anchor.Parent then pcall(function() e.anchor:Destroy() end); e.anchor = nil end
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

		local style = Config.xmasEspStyle or "Highlight+Tag"
		local useHl = (style == "Highlight+Tag" or style == "Highlight") and (g.obj ~= nil and g.obj.Parent ~= nil)
		local useTag = (style == "Highlight+Tag" or style == "Tag" or style == "Dot+Tag")
		local useDot = (style == "Dot" or style == "Dot+Tag") or (style == "Highlight" and not useHl)

		local col = (g.kind == "static")
			and (COLOR_MAP[Config.xmasEspStatColor] or COLOR_MAP.Cyan)
			or (COLOR_MAP[Config.xmasEspRandColor] or COLOR_MAP.Gold)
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
			if e.lastCol ~= col then e.hl.FillColor = col; e.hl.OutlineColor = col end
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
			if Config.xmasEspShowDist then txt = txt .. string.format(" %.0fm", g.dist) end
			if e.lastText ~= txt then e.lbl.Text = txt; e.lastText = txt end
			if e.lastCol ~= col then e.lbl.TextColor3 = col end
		end
		e.lastStyle = style
		e.lastCol = col
	end

	pcall(function()
		if type(Drawing) == "table" and type(Drawing.new) == "function" then
			local ln = Drawing.new("Line")
			ln.Thickness = 1.6
			ln.Transparency = 0.88
			ln.Visible = false
			X.tracerLine = ln
		end
	end)

	function X.syncTracerLoop()
		local want = (not State.unloaded) and isInLobby() and X.tracerLine ~= nil and Config.xmasEspEnabled and Config.xmasEspTracer
		if want and not X.tracerConn then
			X.tracerConn = RunService.RenderStepped:Connect(function()
				local ln = X.tracerLine
				local ng = X.nearestGift
				if not ln or not ng or State.unloaded or not isInLobby() then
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
						and (COLOR_MAP[Config.xmasEspStatColor] or COLOR_MAP.Cyan)
						or (COLOR_MAP[Config.xmasEspRandColor] or COLOR_MAP.Gold)
					ln.Visible = true
				else
					ln.Visible = false
				end
			end)
		elseif not want and X.tracerConn then
			pcall(function() X.tracerConn:Disconnect() end)
			X.tracerConn = nil
			if X.tracerLine then X.tracerLine.Visible = false end
		end
	end

	function X.moveToPosition(targetPos)
		local char, hrp, hum = getMyCharParts()
		if not (char and hrp) then return false, "No character" end
		local dest = targetPos + Vector3.new(0, 3.2, 0)
		if Config.xmasMoveMode == "Instant TP" then
			return LobbyTP.pivotSafe(dest)
		end
		local speed = math.clamp(tonumber(Config.xmasFlySpeed) or 65, 20, 200)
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

	local function invokeOpenGift(gift)
		if not gift then return false, "No gift" end
		if not X.openRemote then loadModules() end
		if not X.openRemote then return false, "OpenChristmasGift remote missing" end
		local ok, r1, r2 = pcall(function() return X.openRemote:InvokeServer(gift.id) end)
		if ok then return true, r1, r2 end
		return false, tostring(r1)
	end

	function X.refreshDropdown()
		local dd = X.dropdownRef
		if not dd then return end
		local vals = {}
		for _, g in ipairs(X.activeGifts) do vals[#vals + 1] = g.label end
		if #vals == 0 then vals = { T("xmas_lbl_none") } end
		if type(dd.Refresh) == "function" then pcall(function() dd:Refresh(vals) end) end
	end

	function X.collectSingle(g, allowMove)
		if not g or not isInLobby() then return false, "Not in lobby" end
		if allowMove and Config.xmasMoveMode ~= "Remote Only (No TP)" then
			X.moveToPosition(g.pos)
			task.wait(math.clamp(tonumber(Config.xmasOpenDelay) or 0.35, 0.05, 3.0))
		end
		local beforeSnow = tonumber(localPlayer:GetAttribute("Snowballs")) or 0
		local ok, r1, r2 = invokeOpenGift(g)
		if not ok and g.obj and g.obj.Parent then
			local pp = g.obj:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pp and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pp) end
		end
		task.wait(0.22)
		local afterSnow = tonumber(localPlayer:GetAttribute("Snowballs")) or 0
		local gain = math.max(0, afterSnow - beforeSnow)
		X.openedSession = X.openedSession + 1
		if State.farmRefreshFn then State.farmRefreshFn() end
		return ok, r1, r2, gain
	end

	function X.collectAllSync(includeStatic, silentNotif)
		if not isInLobby() then return 0, 0 end
		if X.isCollecting then
			if not silentNotif then notifyUser("Christmas", T("xmas_busy"), "clock", 2.0) end
			return 0, 0
		end
		X.scanActiveGifts()
		local targets = {}
		for _, g in ipairs(X.activeGifts) do
			if not g.opened and (g.kind == "random" or includeStatic) then
				targets[#targets + 1] = g
			end
		end
		if #targets == 0 then
			if not silentNotif then notifyUser("Christmas", T("xmas_no_gifts"), "info", 2.0) end
			return 0, 0
		end
		X.isCollecting = true
		local startPos = getMyPos()
		local collected, totalSnow = 0, 0
		for _, g in ipairs(targets) do
			if State.unloaded or not isInLobby() then break end
			local ok, _, _, gain = X.collectSingle(g, true)
			if ok then collected = collected + 1 end
			if type(gain) == "number" and gain > 0 then totalSnow = totalSnow + gain end
			task.wait(0.40)
		end
		if Config.xmasReturnAfter and Config.xmasMoveMode ~= "Remote Only (No TP)" and not State.unloaded and isInLobby() then
			X.moveToPosition(startPos - Vector3.new(0, 3.0, 0))
		end
		X.isCollecting = false
		X.scanActiveGifts()
		X.refreshDropdown()
		if not silentNotif then
			notifyUser("Christmas", string.format("Done: %d/%d | +%d Snowballs", collected, #targets, totalSnow), "gift", 3.0)
		end
		return collected, totalSnow
	end

	function X.buildSummaryText()
		loadModules()
		local out = {}
		local gcfg = getGiftCfg()
		if gcfg then
			local rnd = gcfg.Random or {}
			out[#out + 1] = string.format("Gifts: New every %ds | MaxWaiting=%s | PerDay=%s",
				tonumber(rnd.NewAfter) or 600, tostring(rnd.MaxWaiting or 3), tostring(rnd.PerDay or 10))
			if type(rnd.Rewards) == "table" then
				local parts = {}
				for _, r in ipairs(rnd.Rewards) do
					if type(r) == "table" then
						local nm = r.Item or r.Title or r.Kind or "?"
						local amt = (r.Min and r.Max) and (tostring(r.Min) .. "-" .. tostring(r.Max)) or nil
						local s = tostring(nm) .. (amt and (" " .. amt) or "") .. string.format(" (%.1f%%)", tonumber(r.Chance) or 0)
						parts[#parts + 1] = s
					end
				end
				if #parts > 0 then out[#out + 1] = "Drops: " .. table.concat(parts, " | ") end
			end
		end
		local scfg = X.snowMod and X.snowMod.Config
		if scfg then
			out[#out + 1] = string.format("Snowballs/Tower: Normal=%s | Endless=%s | SpecialEndless=%s",
				tostring(scfg.PerTower), tostring(scfg.PerEndlessTower), tostring(scfg.PerSpecialEndlessTower))
		end
		return #out > 0 and table.concat(out, "\n") or "ChristmasGiftsInfo / SnowballsInfo not found"
	end

	function X.runFullDump()
		loadModules()
		local out = { "=== RTD CHRISTMAS FULL DUMP (v3.17) ===" }
		out[#out + 1] = string.format("PlaceId=%d | Snowballs=%s | Opened=%q | Waiting=%q",
			game.PlaceId,
			tostring(localPlayer and localPlayer:GetAttribute("Snowballs")),
			tostring(localPlayer and localPlayer:GetAttribute("ChristmasGiftsOpened") or ""),
			tostring(localPlayer and localPlayer:GetAttribute("ChristmasGiftsWaiting") or ""))
		if X.giftMod then
			out[#out + 1] = "\n--- ChristmasGiftsInfo.Config ---"
			out[#out + 1] = dumpValue(X.giftMod.Config, 0, 6)
		end
		if X.snowMod then
			out[#out + 1] = "\n--- SnowballsInfo.Config ---"
			out[#out + 1] = dumpValue(X.snowMod.Config, 0, 6)
		end
		local gf = findWorkspaceGiftFolder()
		out[#out + 1] = "\n--- Workspace Gift Folder: " .. (gf and gf:GetFullName() or "nil") .. " ---"
		if gf then
			for _, ch in ipairs(gf:GetChildren()) do
				local p = getObjPos(ch)
				out[#out + 1] = string.format("  %s [%s] pos=%s%s",
					ch:GetFullName(), ch.ClassName,
					p and string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z) or "nil", fmtAttrs(ch))
			end
		end
		local txt = table.concat(out, "\n")
		if writefile then pcall(writefile, DUMP_FILE, txt) end
		local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		if clip then pcall(clip, txt) end
		return txt
	end

	function X.tick()
		if State.unloaded then return end
		local inLob = isInLobby()
		if not inLob then
			if next(X.espEntries) ~= nil then X.clearAllEsp() end
			if X.tracerLine and X.tracerLine.Visible then X.tracerLine.Visible = false end
		end

		local gifts = inLob and X.scanActiveGifts() or {}
		local seenKeys = {}
		local randCnt, statAvailCnt = 0, 0
		for _, g in ipairs(gifts) do
			if g.kind == "random" then randCnt = randCnt + 1
			elseif not g.opened then statAvailCnt = statAvailCnt + 1 end
			if inLob and Config.xmasEspEnabled then
				seenKeys[g.key] = true
				ensureGiftEsp(g)
			end
		end
		for k in pairs(X.espEntries) do
			if not seenKeys[k] then removeEspEntry(k) end
		end

		if inLob then
			if X.lastWaitingCount ~= -1 and randCnt > X.lastWaitingCount then
				notifyUser("Christmas", T("xmas_new_gift") .. " (" .. tostring(randCnt) .. "/3)", "gift", 3.0)
				X.refreshDropdown()
			elseif X.lastWaitingCount ~= randCnt then
				X.refreshDropdown()
			end
			X.lastWaitingCount = randCnt

			-- Auto-collect AFK in Lobby (never conflicts with AutoFarm.enterMatchNow!)
			if Config.xmasAutoCollect and not X.isCollecting and not State.autoFarmJoining then
				local hasTarget = false
				for _, g in ipairs(gifts) do
					if not g.opened and (g.kind == "random" or Config.xmasAutoIncludeStatic) then
						hasTarget = true
						break
					end
				end
				if hasTarget then
					task.spawn(X.collectAllSync, Config.xmasAutoIncludeStatic, false)
				end
			end
		end

		local showHud = Config.xmasHudEnabled and (inLob or not Config.xmasHudLobbyOnly)
		if hudFrame.Visible ~= showHud then hudFrame.Visible = showHud end
		if showHud then
			local curSnow = tonumber(localPlayer and localPlayer:GetAttribute("Snowballs")) or 0
			local deltaSnow = curSnow - X.startSnowballs
			local deltaStr = (deltaSnow > 0) and string.format(" (+%d)", deltaSnow) or ""
			local lines = {}
			lines[#lines + 1] = string.format('<font color="#7ce8ff"><b>%s:</b> %d%s</font>', T("xmas_lbl_snow"), curSnow, deltaStr)
			if inLob and X.nearestGift then
				local arr, dir = getRelDir(X.nearestGift.pos)
				local col = (X.nearestGift.kind == "static") and "#46e1ff" or "#ffd24d"
				lines[#lines + 1] = string.format('<font color="%s"><b>%s:</b> %.0fm %s %s</font>',
					col, T("xmas_lbl_near"), X.nearestGift.dist, arr, dir)
			else
				lines[#lines + 1] = string.format('<font color="#9aa0ad"><b>%s:</b> %s</font>', T("xmas_lbl_near"), T("xmas_lbl_none"))
			end
			if not Config.xmasHudCompact then
				lines[#lines + 1] = string.format('<font color="#ffd24d"><b>%s:</b> %d/3</font>  <font color="#70e1ff"><b>%s:</b> %d</font>',
					T("xmas_lbl_wait"), randCnt, T("xmas_lbl_stat"), statAvailCnt)
				lines[#lines + 1] = string.format('<font color="#98f590"><b>%s:</b> %d | %s</font>',
					T("xmas_lbl_open"), X.openedSession, Config.xmasAutoCollect and "AFK: ON" or "AFK: OFF")
			end
			local newTxt = table.concat(lines, "\n")
			if newTxt ~= X.lastHudText then
				X.lastHudText = newTxt
				hudBody.Text = newTxt
			end
		end
	end

	function X.applyConfig()
		X.applyHudCompact()
		if not Config.xmasEspEnabled then X.clearAllEsp() end
		X.syncTracerLoop()
		pcall(X.tick)
	end

	function X.cleanup()
		X.isCollecting = false
		X.clearAllEsp()
		if X.tracerConn then pcall(function() X.tracerConn:Disconnect() end); X.tracerConn = nil end
		if X.tracerLine then pcall(function() X.tracerLine:Remove() end); X.tracerLine = nil end
		if anchorFolder and anchorFolder.Parent then pcall(function() anchorFolder:Destroy() end) end
		if espRootFolder and espRootFolder.Parent then pcall(function() espRootFolder:Destroy() end) end
		if hudFrame and hudFrame.Parent then pcall(function() hudFrame:Destroy() end) end
	end

	if localPlayer then
		for _, attr in ipairs({ "ChristmasGiftsWaiting", "ChristmasGiftsOpened", "Snowballs" }) do
			addConn(localPlayer:GetAttributeChangedSignal(attr):Connect(function()
				if not State.unloaded then task.defer(X.tick) end
			end))
		end
	end
	task.spawn(function()
		while not State.unloaded do
			pcall(X.tick)
			task.wait(0.40)
		end
	end)

	return X
end)()

-- === FEATURE 12: EXACT PERSISTENT FARM TRACKER + GRANULAR TELEGRAM BOT + HEALTHCHECKS.IO ===
local SESSION_FILE = PUBLIC_DIR .. "/_farm_session.json"

local FarmStats = {
	sessionStartUnix = os.time(),
	startGold = nil,
	curGold = nil,
	startSnowballs = nil,
	curSnowballs = nil,
	startInv = nil,
	curInv = {},
	matchesDone = 0,
	endlessRoundsCleared = 0,
	endlessBestRound = 0,
	lastTrackedRound = 1,
	lastActivityAt = os.clock(),
	lastReportAt = os.clock(),
	lastStallAlertAt = 0,
	stallAlertsSent = 0,
	stallRejoinTriggered = false,
	stallLobbyRetried = false,
	lastHcPingAt = 0,
	lastSaveAt = 0,
	lastRefreshAt = 0,
	refreshing = false,
	itemCatCache = nil,
}

function FarmStats.formatNum(n)
	local num = math.floor(tonumber(n) or 0)
	local neg = num < 0
	local s = tostring(math.abs(num))
	local res = s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
	return neg and ("-" .. res) or res
end

function FarmStats.formatDelta(d)
	local num = math.floor(tonumber(d) or 0)
	if num > 0 then return "+" .. FarmStats.formatNum(num)
	elseif num < 0 then return FarmStats.formatNum(num) end
	return "0"
end

function FarmStats.copyNumMap(t)
	local out = {}
	if type(t) ~= "table" then return out end
	for k, v in pairs(t) do
		local n = tonumber(v)
		if type(k) == "string" and n ~= nil then out[k] = math.floor(n) end
	end
	return out
end

function FarmStats.markActivity()
	FarmStats.lastActivityAt = os.clock()
	FarmStats.stallAlertsSent = 0
	FarmStats.stallRejoinTriggered = false
	FarmStats.stallLobbyRetried = false
end

function FarmStats.classifyItem(name)
	if type(name) ~= "string" or name == "" then return nil end
	if not FarmStats.itemCatCache then
		local cache = {}
		pcall(function()
			local mods = ReplicatedStorage:FindFirstChild("Modules")
			local evoMod = mods and mods:FindFirstChild("EvolutionsInfo")
			if evoMod and evoMod:IsA("ModuleScript") then
				local evo = require(evoMod)
				if type(evo) == "table" and type(evo.BaseOfItem) == "table" then
					for itemNm in pairs(evo.BaseOfItem) do
						cache[tostring(itemNm)] = "evo"
					end
				end
			end
			local iiMod = mods and mods:FindFirstChild("ItemsInfo")
			if iiMod and iiMod:IsA("ModuleScript") then
				local ii = require(iiMod)
				if type(ii) == "table" and type(ii.Info) == "table" then
					for nm, info in pairs(ii.Info) do
						local nmStr = tostring(nm)
						if not cache[nmStr] and type(info) == "table" then
							local it = tostring(info.ItemType or "")
							local low = string.lower(nmStr)
							if it == "Echo" or low:find("echo", 1, true) then
								cache[nmStr] = "echo"
							elseif it == "Evo" or it == "EvoItem" or it == "Evolution" then
								cache[nmStr] = "evo"
							elseif low == "rune crate" or low:find("rune crate", 1, true) or low == "evo crate" or low == "potion crate" then
								cache[nmStr] = "rune_crate"
							elseif it == "Crate" or low:find("crate", 1, true) then
								cache[nmStr] = "loc_crate"
							end
						end
					end
				end
			end
		end)
		FarmStats.itemCatCache = cache
	end
	local known = FarmStats.itemCatCache[name]
	if known then return known end
	local low = string.lower(name)
	if low:find("rune crate", 1, true) or low == "evo crate" or low == "potion crate" then return "rune_crate" end
	if low:find("crate", 1, true) then return "loc_crate" end
	if low:find("echo", 1, true) then return "echo" end
	if low == "sapling" or low == "light of hope" or low == "drain shard" then return "evo" end
	return nil
end

function FarmStats.extractInventoryCounts(raw)
	local counts = {}
	if type(raw) ~= "table" then return counts end
	local function ingest(tbl, depth)
		if depth > 4 or type(tbl) ~= "table" then return end
		for k, v in pairs(tbl) do
			if type(k) == "string" and type(v) == "number" then
				if FarmStats.classifyItem(k) ~= nil then
					counts[k] = (counts[k] or 0) + math.floor(v)
				end
			elseif type(v) == "table" then
				local amt = tonumber(v.Amount or v.Count or v.Quantity or v.Owned)
				local nm = (type(k) == "string" and FarmStats.classifyItem(k) ~= nil and k)
					or (type(v.Name) == "string" and v.Name)
					or (type(v.Item) == "string" and v.Item)
					or (type(v.ItemName) == "string" and v.ItemName)
				if nm and amt ~= nil and FarmStats.classifyItem(nm) ~= nil then
					counts[nm] = (counts[nm] or 0) + math.floor(amt)
				elseif v.Lvl == nil and v.Level == nil then
					-- Recurse into category folders (Items / Crates / Echoes / Evo / etc.), skipping Rune level tables
					ingest(v, depth + 1)
				end
			end
		end
	end
	ingest(raw, 0)
	return counts
end

function FarmStats.saveSession(force, markClosed)
	if not (writefile and ensurePublicDir()) then return end
	local now = os.clock()
	if not force and (now - (FarmStats.lastSaveAt or 0)) < 8.0 then return end
	FarmStats.lastSaveAt = now
	local payload = {
		startedAtUnix = FarmStats.sessionStartUnix,
		lastSeenUnix = os.time(),
		startGold = FarmStats.startGold,
		curGold = FarmStats.curGold,
		startSnowballs = FarmStats.startSnowballs,
		curSnowballs = FarmStats.curSnowballs,
		startInv = FarmStats.startInv,
		curInv = FarmStats.curInv,
		matchesDone = FarmStats.matchesDone,
		endlessRoundsCleared = FarmStats.endlessRoundsCleared,
		endlessBestRound = FarmStats.endlessBestRound,
		closed = markClosed == true,
	}
	local okE, enc = pcall(function() return HttpService:JSONEncode(payload) end)
	if okE and enc then pcall(writefile, SESSION_FILE, enc) end
end

function FarmStats.tryLoadSavedSession()
	if not (isfile and readfile) then return false end
	local okE, ex = pcall(isfile, SESSION_FILE)
	if not (okE and ex) then return false end
	local okR, raw = pcall(readfile, SESSION_FILE)
	if not (okR and type(raw) == "string" and raw ~= "") then return false end
	local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	if not (okD and type(dec) == "table") then return false end
	if dec.closed == true then return false end
	local lastSeen = tonumber(dec.lastSeenUnix) or 0
	-- Resume same session across Lobby <-> Match teleports & Auto-Rejoin if active within last 40 min!
	if lastSeen > 0 and (os.time() - lastSeen) <= 2400 then
		FarmStats.sessionStartUnix = tonumber(dec.startedAtUnix) or os.time()
		if type(dec.startGold) == "number" then FarmStats.startGold = dec.startGold end
		if type(dec.curGold) == "number" then FarmStats.curGold = dec.curGold end
		if type(dec.startSnowballs) == "number" then FarmStats.startSnowballs = dec.startSnowballs end
		if type(dec.curSnowballs) == "number" then FarmStats.curSnowballs = dec.curSnowballs end
		if type(dec.startInv) == "table" then FarmStats.startInv = FarmStats.copyNumMap(dec.startInv) end
		if type(dec.curInv) == "table" then FarmStats.curInv = FarmStats.copyNumMap(dec.curInv) end
		FarmStats.matchesDone = tonumber(dec.matchesDone) or 0
		FarmStats.endlessRoundsCleared = tonumber(dec.endlessRoundsCleared) or 0
		FarmStats.endlessBestRound = tonumber(dec.endlessBestRound) or 0
		return true
	end
	return false
end

function FarmStats.refreshAllSync()
	local ev = getEvents()
	if not ev then return end
	local changed = false
	local gRf = ev:FindFirstChild("GetGoldInfo")
	if gRf and gRf:IsA("RemoteFunction") then
		local ok, raw = pcall(function() return gRf:InvokeServer() end)
		if ok then
			local g = extractGoldAmount(raw)
			if g ~= nil then
				if FarmStats.startGold == nil then FarmStats.startGold = g end
				if FarmStats.curGold ~= nil and g > FarmStats.curGold then
					FarmStats.markActivity()
				end
				if FarmStats.curGold ~= g then changed = true end
				FarmStats.curGold = g
			end
		end
	end
	local invRf = ev:FindFirstChild("GetInventoryInfo")
	if invRf and invRf:IsA("RemoteFunction") then
		local okI, rawI = pcall(function() return invRf:InvokeServer() end)
		if okI and type(rawI) == "table" then
			local snap = FarmStats.extractInventoryCounts(rawI)
			if FarmStats.startInv == nil then
				FarmStats.startInv = FarmStats.copyNumMap(snap)
			else
				for k, v in pairs(snap) do
					if (FarmStats.curInv[k] or 0) < v then
						FarmStats.markActivity()
						changed = true
					end
				end
			end
			FarmStats.curInv = snap
		end
	end
	local sb = localPlayer and tonumber(localPlayer:GetAttribute("Snowballs"))
	if sb ~= nil then
		if FarmStats.startSnowballs == nil then FarmStats.startSnowballs = sb end
		if FarmStats.curSnowballs ~= nil and sb > FarmStats.curSnowballs then FarmStats.markActivity() end
		if FarmStats.curSnowballs ~= sb then changed = true end
		FarmStats.curSnowballs = sb
	end
	FarmStats.lastRefreshAt = os.clock()
	if changed or FarmStats.lastSaveAt == 0 then
		FarmStats.saveSession(false, false)
	end
end

function FarmStats.refreshAllAsync()
	if FarmStats.refreshing or State.unloaded then return end
	FarmStats.refreshing = true
	task.spawn(function()
		pcall(FarmStats.refreshAllSync)
		FarmStats.refreshing = false
	end)
end
State.farmRefreshFn = FarmStats.refreshAllAsync

function FarmStats.resetSession()
	FarmStats.refreshAllSync()
	FarmStats.sessionStartUnix = os.time()
	FarmStats.startGold = FarmStats.curGold
	FarmStats.startSnowballs = FarmStats.curSnowballs
	FarmStats.startInv = FarmStats.copyNumMap(FarmStats.curInv)
	FarmStats.matchesDone = 0
	FarmStats.endlessRoundsCleared = 0
	FarmStats.endlessBestRound = 0
	FarmStats.lastReportAt = os.clock()
	FarmStats.markActivity()
	FarmStats.saveSession(true, false)
end

-- Load persisted session baseline right away so teleports never lose track of session start!
FarmStats.tryLoadSavedSession()

local TgBot = {
	lastSendAt = 0,
}

function TgBot.getHttpFn()
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if type(http) == "table" and type(http.request) == "function" then return http.request end
	if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
	if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
	return nil
end

function TgBot.send(text, isAlert, bypassEnable, bypassRateLimit)
	if not bypassEnable and not Config.tgEnabled then return false, "Disabled" end
	local tok = tostring(Config.tgBotToken or ""):gsub("%s+", "")
	local cid = tostring(Config.tgChatId or ""):gsub("%s+", "")
	if tok == "" or cid == "" then return false, T("tg_no_cfg") end
	local reqFn = TgBot.getHttpFn()
	if not reqFn then return false, "Executor has no HTTP request()" end

	local now = os.clock()
	if not bypassEnable and not bypassRateLimit and not isAlert and (now - TgBot.lastSendAt) < 1.5 then
		return false, "Rate limited"
	end
	TgBot.lastSendAt = now

	local url = "https://api.telegram.org/bot" .. tok .. "/sendMessage"
	local body = HttpService:JSONEncode({
		chat_id = cid,
		text = tostring(text or ""),
		disable_notification = (not isAlert) and (Config.tgQuietReports == true),
	})
	local ok, resp = pcall(reqFn, {
		Url = url,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = body,
	})
	if not ok then return false, tostring(resp) end
	local code = type(resp) == "table" and (resp.StatusCode or resp.Status) or 0
	if code == 200 or code == 0 then
		return true, "OK"
	end
	return false, "HTTP " .. tostring(code)
end

function TgBot.sendAsync(text, isAlert, bypassEnable, bypassRateLimit)
	task.spawn(function()
		pcall(TgBot.send, text, isAlert, bypassEnable == true, bypassRateLimit == true)
	end)
end
State.tgSendFn = TgBot.sendAsync

function TgBot.pingHealthcheck(suffix)
	local url = tostring(Config.hcPingUrl or ""):gsub("%s+", "")
	if url == "" then return end
	if type(suffix) == "string" and suffix ~= "" then
		url = url:gsub("/+$", "") .. suffix
	end
	local reqFn = TgBot.getHttpFn()
	if not reqFn then return end
	if suffix == "/fail" then
		pcall(reqFn, { Url = url, Method = "GET" })
	else
		task.spawn(function()
			pcall(reqFn, { Url = url, Method = "GET" })
		end)
	end
end

function FarmStats.buildCategoryLine(catKey, showEvenIfZeroGain)
	local allNames = {}
	local seen = {}
	for k in pairs(FarmStats.curInv or {}) do
		if FarmStats.classifyItem(k) == catKey and not seen[k] then
			seen[k] = true
			allNames[#allNames + 1] = k
		end
	end
	for k in pairs(FarmStats.startInv or {}) do
		if FarmStats.classifyItem(k) == catKey and not seen[k] then
			seen[k] = true
			allNames[#allNames + 1] = k
		end
	end
	table.sort(allNames)
	local parts = {}
	for _, nm in ipairs(allNames) do
		local cur = (FarmStats.curInv and FarmStats.curInv[nm]) or 0
		local st = (FarmStats.startInv and FarmStats.startInv[nm]) or cur
		local delta = cur - st
		if delta ~= 0 or (showEvenIfZeroGain and cur > 0) then
			if delta ~= 0 then
				parts[#parts + 1] = string.format("%s %s (%s: %s)", nm, FarmStats.formatDelta(delta), T("tg_lbl_total"), FarmStats.formatNum(cur))
			else
				parts[#parts + 1] = string.format("%s: %s", nm, FarmStats.formatNum(cur))
			end
		end
	end
	if #parts == 0 then return nil end
	return table.concat(parts, " | ")
end

function FarmStats.buildReportText(prefixTitle, isFinal)
	local mins = math.max(1, math.floor((os.time() - (FarmStats.sessionStartUnix or os.time())) / 60 + 0.5))
	local liveMap = tostring(Config.autoFarmMap)
	local liveDiff = tostring(Config.autoFarmDifficulty)
	local mi = ReplicatedStorage:FindFirstChild("MapInfo")
	if isInMatch() and mi then
		local mv = mi:FindFirstChild("Map")
		local dv = mi:FindFirstChild("Difficulty")
		if mv and mv:IsA("StringValue") and mv.Value ~= "" then liveMap = mv.Value end
		if dv and (dv:IsA("IntValue") or dv:IsA("NumberValue")) then
			local dNames = { "Chill", "Uneasy", "Intense", "Nightmare", "Endless" }
			liveDiff = dNames[math.floor(dv.Value)] or tostring(dv.Value)
		end
	end
	local modeStr = isInMatch() and (T("tg_lbl_match") .. " (" .. liveMap .. " • " .. liveDiff .. ")") or T("tg_lbl_lobby")
	local gainedGold = (FarmStats.curGold ~= nil and FarmStats.startGold ~= nil) and (FarmStats.curGold - FarmStats.startGold) or 0
	local goldLine = FarmStats.curGold ~= nil
		and string.format("%s (%s: %s)", FarmStats.formatDelta(gainedGold), T("tg_lbl_total"), FarmStats.formatNum(FarmStats.curGold))
		or "—"
	local idleMin = math.floor((os.clock() - FarmStats.lastActivityAt) / 60)

	local lines = {
		tostring(prefixTitle or T("tg_rep_title")),
		string.format("⏱ %s: %d %s | %s: %d %s", T("tg_lbl_session"), mins, T("tg_lbl_min"), T("tg_lbl_idle"), idleMin, T("tg_lbl_min")),
		string.format("📍 %s | %s: %d | %s: %d", modeStr, T("tg_lbl_wave"), WaveBot.waveNum or 1, T("tg_lbl_matches"), FarmStats.matchesDone),
	}

	local isEndl = isInMatch() and WaveBot.isEndlessMatch and WaveBot.isEndlessMatch()
	if isEndl or FarmStats.endlessRoundsCleared > 0 then
		local curR = WaveBot.getCurrentRound and WaveBot.getCurrentRound() or 1
		local tgtR = math.floor(tonumber(Config.endlessTargetRounds) or 0)
		local goalStr = tgtR > 0 and ("/" .. tostring(tgtR)) or ""
		lines[#lines + 1] = string.format("♾️ Endless: %s %d%s | %s: %d (%s: %d)",
			T("tg_lbl_endless_round"), curR, goalStr, T("tg_lbl_rounds_cleared"), FarmStats.endlessRoundsCleared, T("tg_lbl_best"), FarmStats.endlessBestRound)
	end

	lines[#lines + 1] = string.format("💰 %s: %s", T("tg_lbl_gold"), goldLine)
	local curSb = (localPlayer and tonumber(localPlayer:GetAttribute("Snowballs"))) or FarmStats.curSnowballs
	if curSb ~= nil and curSb > 0 then
		local stSb = FarmStats.startSnowballs or curSb
		lines[#lines + 1] = string.format("❄️ %s: %s (%s: %s)", T("tg_lbl_snowballs"), FarmStats.formatDelta(curSb - stSb), T("tg_lbl_total"), FarmStats.formatNum(curSb))
	end

	local crateLine = FarmStats.buildCategoryLine("loc_crate", true)
	if crateLine then
		lines[#lines + 1] = string.format("📦 %s: %s", T("tg_lbl_crates"), crateLine)
	end
	local runeCrateLine = FarmStats.buildCategoryLine("rune_crate", true)
	if runeCrateLine then
		lines[#lines + 1] = string.format("🎲 %s: %s", T("tg_lbl_rune_crates"), runeCrateLine)
	end
	local echoLine = FarmStats.buildCategoryLine("echo", true)
	if echoLine then
		lines[#lines + 1] = string.format("✨ %s: %s", T("tg_lbl_echoes"), echoLine)
	end
	local evoLine = FarmStats.buildCategoryLine("evo", isFinal == true)
	if evoLine then
		lines[#lines + 1] = string.format("🧬 %s: %s", T("tg_lbl_evo"), evoLine)
	end

	return table.concat(lines, "\n")
end

function FarmStats.sendFinalSessionSummary(closeSession)
	if State.exitSummarySent then return end
	State.exitSummarySent = true
	if closeSession then
		FarmStats.saveSession(true, true)
	end
	if Config.tgEnabled and Config.tgNotifySessionEnd then
		TgBot.send(FarmStats.buildReportText(T("tg_rep_end"), true), true, false, true)
	end
end

-- Hook live rewards, inventory updates & activity into FarmStats
do
	local ev = getEvents()
	if ev then
		local goldEv = ev:FindFirstChild("UpdatePlayerGold")
		if goldEv and goldEv:IsA("RemoteEvent") then
			addConn(goldEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					FarmStats.markActivity()
					FarmStats.refreshAllAsync()
				end
			end))
		end
		local invEv = ev:FindFirstChild("UpdateInventory")
		if invEv and invEv:IsA("RemoteEvent") then
			addConn(invEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					FarmStats.markActivity()
					FarmStats.refreshAllAsync()
				end
			end))
		end
		local echoEv = ev:FindFirstChild("EchoDropped")
		if echoEv and echoEv:IsA("RemoteEvent") then
			addConn(echoEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					FarmStats.markActivity()
				end
			end))
		end
		local swEv = ev:FindFirstChild("StartWave")
		if swEv and swEv:IsA("RemoteEvent") then
			addConn(swEv.OnClientEvent:Connect(function()
				if not State.unloaded then FarmStats.markActivity() end
			end))
		end
		local restEv = ev:FindFirstChild("MatchRestarted")
		if restEv and restEv:IsA("RemoteEvent") then
			addConn(restEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					FarmStats.matchesDone = FarmStats.matchesDone + 1
					FarmStats.lastTrackedRound = 1
					FarmStats.markActivity()
					FarmStats.refreshAllAsync()
				end
			end))
		end
		local function onRoundObserved(newR)
			local r = math.floor(tonumber(newR) or 1)
			if r > (FarmStats.lastTrackedRound or 1) then
				local diff = r - (FarmStats.lastTrackedRound or 1)
				FarmStats.endlessRoundsCleared = FarmStats.endlessRoundsCleared + diff
				if (r - 1) > FarmStats.endlessBestRound then
					FarmStats.endlessBestRound = r - 1
				end
				FarmStats.markActivity()
				FarmStats.refreshAllAsync()
			end
			FarmStats.lastTrackedRound = math.max(1, r)
			State.endlessLastRound = math.max(1, r)
			State.endlessRoundChangedAt = os.clock()
		end
		local rpEv = ev:FindFirstChild("RoundProgressed")
		if rpEv and rpEv:IsA("RemoteEvent") then
			addConn(rpEv.OnClientEvent:Connect(function(newR)
				if State.unloaded then return end
				local mi = ReplicatedStorage:FindFirstChild("MapInfo")
				local rv = mi and mi:FindFirstChild("Round")
				local val = tonumber(newR) or (rv and rv:IsA("ValueBase") and tonumber(rv.Value)) or ((FarmStats.lastTrackedRound or 1) + 1)
				onRoundObserved(val)
			end))
		end
		local miInit = ReplicatedStorage:FindFirstChild("MapInfo")
		local rvInit = miInit and miInit:FindFirstChild("Round")
		if rvInit and rvInit:IsA("ValueBase") then
			FarmStats.lastTrackedRound = math.max(1, math.floor(tonumber(rvInit.Value) or 1))
			State.endlessLastRound = FarmStats.lastTrackedRound
			addConn(rvInit.Changed:Connect(function(v)
				if not State.unloaded then onRoundObserved(v) end
			end))
		end
		local mmEv = ev:FindFirstChild("OnOffMatchmakingGui")
		if mmEv and mmEv:IsA("RemoteEvent") then
			addConn(mmEv.OnClientEvent:Connect(function(action)
				if State.unloaded then return end
				if action == "Join" then State.mmGuiOpen = true
				elseif action == "Leave" then State.mmGuiOpen = false
				elseif action == "Start" then State.mmStartAck = true end
			end))
		end
		local gsEv = ev:FindFirstChild("GameStarting")
		if gsEv and gsEv:IsA("RemoteEvent") then
			addConn(gsEv.OnClientEvent:Connect(function()
				if not State.unloaded then
					State.gameStartingAck = true
					State.teleportingUntil = os.clock() + 30
					FarmStats.saveSession(true, false)
				end
			end))
		end
	end
	-- Track genuine Roblox teleports vs leaving the game!
	if localPlayer and localPlayer.OnTeleport then
		addConn(localPlayer.OnTeleport:Connect(function(tpState)
			if State.unloaded then return end
			if tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.InProgress then
				State.teleportingUntil = os.clock() + 30
				FarmStats.saveSession(true, false)
			end
		end))
	end
	addConn(Players.PlayerRemoving:Connect(function(plr)
		if State.unloaded or plr ~= localPlayer then return end
		if os.clock() < (State.teleportingUntil or 0) then
			FarmStats.saveSession(true, false)
			return
		end
		-- Genuine game exit! Send exact session summary synchronously before Lua VM terminates.
		FarmStats.sendFinalSessionSummary(true)
	end))
end

-- === FEATURE 13: FULL AUTO-FARM (LOBBY STARTUP YES/NO PROMPT + AUTO MATCH JOIN + AUTO-REJOIN) ===
local AutoFarm = {
	DIFF_LIST = { "Chill", "Uneasy", "Intense", "Nightmare", "Endless" },
	promptFrame = nil,
	promptSub = nil,
	promptTitle = nil,
	promptSession = 0,
}

function AutoFarm.getMapList()
	local out = {}
	pcall(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local mu = mods and mods:FindFirstChild("MapUnlocksInfo")
		if mu and mu:IsA("ModuleScript") then
			local m = require(mu)
			if type(m) == "table" and type(m.Config) == "table" and type(m.Config.MapOrder) == "table" then
				for _, nm in ipairs(m.Config.MapOrder) do
					out[#out + 1] = tostring(nm)
				end
			end
		end
	end)
	if #out == 0 then
		out = { "Grassland", "Sands Of Eternity", "Shiverpeak", "Undead Fields" }
	end
	return out
end

function AutoFarm.scrollIntoView(btn)
	if not (btn and btn.Parent) then return end
	local sf = btn:FindFirstAncestorOfClass("ScrollingFrame")
	if not sf then return end
	pcall(function()
		local relY = (btn.AbsolutePosition.Y - sf.AbsolutePosition.Y) + sf.CanvasPosition.Y
		local winH = math.max(sf.AbsoluteWindowSize.Y, 60)
		local targetY = math.max(0, relY - (winH * 0.35))
		sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, targetY)
	end)
	task.wait(0.08)
end

function AutoFarm.getScreenCenter(guiObj, insetMode)
	if not (guiObj and guiObj:IsA("GuiObject")) then return nil, nil end
	local pos = guiObj.AbsolutePosition
	local sz = guiObj.AbsoluteSize
	if sz.X <= 1 or sz.Y <= 1 then return nil, nil end
	local ix, iy = 0, 0
	if insetMode == "force_inset" then
		local okI, ins = pcall(function() return GuiService:GetGuiInset() end)
		if okI and typeof(ins) == "Vector2" then
			ix, iy = ins.X, ins.Y
		end
	elseif insetMode ~= "none" then
		local sg = guiObj:FindFirstAncestorOfClass("ScreenGui")
		if not (sg and sg.IgnoreGuiInset) then
			local okI, ins = pcall(function() return GuiService:GetGuiInset() end)
			if okI and typeof(ins) == "Vector2" then
				ix, iy = ins.X, ins.Y
			end
		end
	end
	local cx = math.max(2, math.floor(pos.X + sz.X * 0.5 + ix))
	local cy = math.max(2, math.floor(pos.Y + sz.Y * 0.5 + iy))
	return cx, cy
end

-- Mobile-safe physical tap: uses SendTouchEvent so Android TouchGui (joystick + jump) NEVER gets disabled!
function AutoFarm.clickViaTouch(btn, insetMode)
	if not (VirtualInputManager and btn and btn:IsA("GuiObject")) then return false end
	AutoFarm.scrollIntoView(btn)
	local cx, cy = AutoFarm.getScreenCenter(btn, insetMode or "force_inset")
	if not (cx and cy) then return false end
	return sendTouchTapAt(cx, cy)
end

function AutoFarm.clickViaVim(btn, insetMode, repeatCnt, useGuiTarget)
	if not (VirtualInputManager and btn and btn:IsA("GuiObject")) then return false end
	-- CRITICAL ANDROID GUARD: SendMouse* switches ControlModule out of Touch mode and hides joystick/jump!
	if isMobileTouchDevice() then
		return AutoFarm.clickViaTouch(btn, insetMode or "force_inset")
	end
	AutoFarm.scrollIntoView(btn)
	local cx, cy = AutoFarm.getScreenCenter(btn, insetMode or "force_inset")
	if not (cx and cy) then return false end
	local targetObj = (useGuiTarget and btn:FindFirstAncestorOfClass("ScreenGui")) or game
	local rep = (repeatCnt ~= nil) and repeatCnt or 1
	local ok = pcall(function()
		VirtualInputManager:SendMouseMoveEvent(math.max(1, cx - 2), math.max(1, cy - 2), targetObj)
		task.wait(0.03)
		VirtualInputManager:SendMouseMoveEvent(cx, cy, targetObj)
		task.wait(0.06)
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, targetObj, rep)
		task.wait(0.08)
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, targetObj, rep)
	end)
	return ok
end

-- Zero-cursor engine-level activation via GuiService.SelectedObject + Return/ButtonA (PC ONLY — NEVER run on Android!)
function AutoFarm.clickViaSelectedKey(btn, keyCode)
	if isMobileTouchDevice() then
		return AutoFarm.clickViaTouch(btn, "force_inset")
	end
	if not (VirtualInputManager and btn and btn:IsA("GuiButton")) then return false end
	local prevNav = true
	pcall(function() prevNav = GuiService.GuiNavigationEnabled end)
	local ok = pcall(function()
		btn.Selectable = true
		GuiService.GuiNavigationEnabled = true
		GuiService.SelectedObject = btn
		task.wait(0.06)
		VirtualInputManager:SendKeyEvent(true, keyCode or Enum.KeyCode.Return, false, game)
		task.wait(0.06)
		VirtualInputManager:SendKeyEvent(false, keyCode or Enum.KeyCode.Return, false, game)
		task.wait(0.05)
	end)
	pcall(function()
		GuiService.SelectedObject = nil
		GuiService.GuiNavigationEnabled = prevNav
	end)
	return ok
end

function AutoFarm.getRealSignalConns(sig)
	local out = {}
	if not (getconnections and sig) then return out end
	pcall(function()
		for _, c in ipairs(getconnections(sig)) do
			if c and c.Enabled ~= false and not isProtectedCallback(c) then
				out[#out + 1] = c
			end
		end
	end)
	return out
end

-- Supports both client-local clicks (conn_fire / firesig) AND server-replicated engine clicks (replicatesig / gui_enter / vim_inset_1)!
function AutoFarm.clickGuiButton(btn, mode)
	if not (btn and btn:IsA("GuiObject")) then return false end
	local targetBtn = btn:IsA("GuiButton") and btn or btn:FindFirstChildWhichIsA("GuiButton", true) or btn
	mode = mode or "conn_fire"

	if mode == "replicatesig" and targetBtn:IsA("GuiButton") then
		if type(replicatesignal) == "function" then
			local ok = pcall(replicatesignal, targetBtn.MouseButton1Click)
			return ok
		end
		return false
	elseif mode == "gui_enter" and targetBtn:IsA("GuiButton") then
		return AutoFarm.clickViaSelectedKey(targetBtn, Enum.KeyCode.Return)
	elseif mode == "vim_touch_inset" then
		return AutoFarm.clickViaTouch(targetBtn, "force_inset")
	elseif mode == "vim_touch_raw" then
		return AutoFarm.clickViaTouch(targetBtn, "none")
	elseif mode == "gui_gamepad" and targetBtn:IsA("GuiButton") then
		return AutoFarm.clickViaSelectedKey(targetBtn, Enum.KeyCode.ButtonA)
	elseif mode == "vim_inset_1" then
		return AutoFarm.clickViaVim(targetBtn, "force_inset", 1, false)
	elseif mode == "vim_raw_1" then
		return AutoFarm.clickViaVim(targetBtn, "none", 1, false)
	elseif mode == "vim_inset_gui" then
		return AutoFarm.clickViaVim(targetBtn, "force_inset", 0, true)
	elseif mode == "conn_fire" and targetBtn:IsA("GuiButton") and getconnections then
		local conns = AutoFarm.getRealSignalConns(targetBtn.MouseButton1Click)
		if #conns == 0 then conns = AutoFarm.getRealSignalConns(targetBtn.Activated) end
		if #conns > 0 then
			local okAny = false
			for _, c in ipairs(conns) do
				local ok = false
				if c.Fire then ok = pcall(c.Fire, c) end
				if not ok and c.Function then ok = pcall(task.spawn, c.Function) end
				if ok then okAny = true end
			end
			if okAny then return true end
		end
		return false
	elseif mode == "conn_fn" and targetBtn:IsA("GuiButton") and getconnections then
		local conns = AutoFarm.getRealSignalConns(targetBtn.MouseButton1Click)
		if #conns == 0 then conns = AutoFarm.getRealSignalConns(targetBtn.Activated) end
		if #conns > 0 then
			local okAny = false
			for _, c in ipairs(conns) do
				if c.Function and pcall(task.spawn, c.Function) then
					okAny = true
				end
			end
			if okAny then return true end
		end
		return false
	elseif mode == "firesig" and targetBtn:IsA("GuiButton") and firesignal then
		local ok = pcall(firesignal, targetBtn.MouseButton1Click)
		return ok
	elseif mode == "vim_full" then
		return AutoFarm.clickViaVim(targetBtn, "full", 1, false)
	elseif mode == "vim_none" then
		return AutoFarm.clickViaVim(targetBtn, "none", 1, false)
	end
	return false
end

function AutoFarm.isEffectivelyVisible(guiObj, stopAt)
	if not (guiObj and guiObj:IsA("GuiObject")) then return false end
	local cur = guiObj
	while cur and cur ~= stopAt do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		elseif cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	if stopAt and stopAt:IsA("ScreenGui") and not stopAt.Enabled then return false end
	return true
end

function AutoFarm.waitForCond(checkFn, timeoutSec, stepSec)
	local t0 = os.clock()
	local step = stepSec or 0.05
	local lim = timeoutSec or 0.85
	while (os.clock() - t0) < lim do
		if State.unloaded or State.autoFarmCancelledLobby then return false end
		if checkFn() then return true end
		task.wait(step)
	end
	return checkFn() == true
end

function AutoFarm.getDifficultyIndex(diffName, exactOnly)
	local clean = tostring(diffName or ""):gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
	local low = string.lower(clean)
	if low == "" then return nil end
	for i, nm in ipairs(AutoFarm.DIFF_LIST) do
		if string.lower(nm) == low then return i end
	end
	if exactOnly then return nil end
	-- Never match lock/description labels like "Beat Intense to unlock" or "Nightmare Modifier"
	if low:find("beat", 1, true) or low:find("unlock", 1, true) or low:find("require", 1, true)
		or low:find("recommend", 1, true) or low:find("modifier", 1, true) or low:find("reward", 1, true) then
		return nil
	end
	for i, nm in ipairs(AutoFarm.DIFF_LIST) do
		if low:find(string.lower(nm), 1, true) then return i end
	end
	return nil
end

function AutoFarm.isTextOpaque(guiObj, stopAt)
	if not (guiObj and guiObj:IsA("GuiObject")) then return false end
	if (guiObj:IsA("TextLabel") or guiObj:IsA("TextButton")) and (guiObj.TextTransparency or 0) >= 0.85 then
		return false
	end
	local cur = guiObj
	while cur and cur ~= stopAt do
		if cur:IsA("CanvasGroup") and (cur.GroupTransparency or 0) >= 0.85 then
			return false
		end
		cur = cur.Parent
	end
	return true
end

-- Carousel-aware difficulty reader: All.DifficultyBg.Difficulty keeps off-screen cards Visible=true behind ClipsDescendants!
-- Picks the card actually centered/inside All.DifficultyBg.Difficulty (with NightmareInfoFrame tie-breaker for 4 vs 5).
function AutoFarm.readCurrentMatchmakingDiff(mmGui)
	if not mmGui then return nil end
	local all = mmGui:FindFirstChild("All")
	local dbg = all and all:FindFirstChild("DifficultyBg")
	if not (dbg and AutoFarm.isEffectivelyVisible(dbg, mmGui)) then return nil end

	local diffClip = dbg:FindFirstChild("Difficulty") or dbg
	local nmInfo = dbg:FindFirstChild("NightmareInfoFrame")
	local nmEndlessNode = nmInfo and nmInfo:FindFirstChild("Endless")
	local nmEndlessShown = nmEndlessNode and AutoFarm.isEffectivelyVisible(nmEndlessNode, mmGui) and nmEndlessNode.AbsoluteSize.Y > 8
	local nmInfoShown = nmInfo and AutoFarm.isEffectivelyVisible(nmInfo, mmGui) and nmInfo.AbsoluteSize.Y > 8

	local clipPos = diffClip.AbsolutePosition
	local clipSz = diffClip.AbsoluteSize
	local hasClipGeo = (clipSz.X > 20 and clipSz.Y > 20)
	local clipCx = clipPos.X + clipSz.X * 0.5
	local clipCy = clipPos.Y + clipSz.Y * 0.5

	local function getCardContainer(lbl)
		local cur = lbl
		while cur and cur.Parent and cur.Parent ~= diffClip do
			cur = cur.Parent
		end
		if cur and cur.Parent == diffClip and cur:IsA("GuiObject") then
			return cur
		end
		return lbl
	end

	local cands = {}
	for _, d in ipairs(diffClip:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and (not nmInfo or not d:IsDescendantOf(nmInfo))
			and AutoFarm.isEffectivelyVisible(d, mmGui) and AutoFarm.isTextOpaque(d, mmGui) then
			local idx = AutoFarm.getDifficultyIndex(d.Text, true)
			if idx then
				local card = getCardContainer(d)
				local lp, ls = d.AbsolutePosition, d.AbsoluteSize
				local lcx, lcy = lp.X + ls.X * 0.5, lp.Y + ls.Y * 0.5
				local cp, cs = card.AbsolutePosition, card.AbsoluteSize
				local ccx, ccy = cp.X + cs.X * 0.5, cp.Y + cs.Y * 0.5
				local inBox = true
				local dist = 0
				if hasClipGeo then
					inBox = (lcx >= clipPos.X - 8) and (lcx <= clipPos.X + clipSz.X + 8)
						and (lcy >= clipPos.Y - 8) and (lcy <= clipPos.Y + clipSz.Y + 8)
					dist = math.abs(ccx - clipCx) + math.abs(ccy - clipCy)
				end
				-- Exact NightmareInfoFrame bonus only when Nightmare(4) & Endless(5) overlap geometrically
				local infoMatch = 0
				if nmEndlessShown and idx == 5 then
					infoMatch = 2
				elseif nmInfoShown and (not nmEndlessShown) and idx == 4 then
					infoMatch = 2
				end
				cands[#cands + 1] = {
					idx = idx,
					txt = d.Text,
					inBox = inBox,
					dist = dist,
					distBucket = math.floor(dist / 24),
					infoMatch = infoMatch,
					z = math.max(card.ZIndex or 0, d.ZIndex or 0),
					h = math.max(ls.Y, d.TextSize or 0),
				}
			end
		end
	end

	if #cands > 0 then
		-- Strictly transitive lexicographical comparator (mathematically cannot throw "invalid order function")!
		table.sort(cands, function(a, b)
			if a.inBox ~= b.inBox then return a.inBox end
			if a.distBucket ~= b.distBucket then return a.distBucket < b.distBucket end
			if a.infoMatch ~= b.infoMatch then return a.infoMatch > b.infoMatch end
			if a.dist ~= b.dist then return a.dist < b.dist end
			if a.z ~= b.z then return a.z > b.z end
			if a.h ~= b.h then return a.h > b.h end
			return a.idx > b.idx
		end)
		return cands[1].idx, cands[1].txt
	end

	-- Fallback: NightmareInfoFrame alone if Difficulty labels weren't matched
	if nmEndlessShown then return 5, "Endless" end
	if nmInfoShown then return 4, "Nightmare" end
	return nil
end

-- A map is truly selected ONLY when DifficultyBg is actually open (diff ~= nil) AND PickedMapText matches targetMap!
function AutoFarm.isMapSelected(mmGui, targetMap)
	if not (mmGui and type(targetMap) == "string" and targetMap ~= "") then return false end
	-- CRITICAL: Before picking a map, PickedMapShadow keeps leftover text at H=0 while DifficultyBg is hidden!
	if AutoFarm.readCurrentMatchmakingDiff(mmGui) == nil then
		return false
	end
	local lowTarget = string.lower(targetMap)
	local allF = mmGui:FindFirstChild("All")
	local mapsBg = allF and allF:FindFirstChild("MapsBg")
	local maps = mapsBg and mapsBg:FindFirstChild("Maps")
	local sf = (maps and maps:FindFirstChild("ScrollingFrame")) or (mapsBg and mapsBg:FindFirstChildWhichIsA("ScrollingFrame", true))
	for _, d in ipairs(mmGui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and (not sf or not d:IsDescendantOf(sf))
			and AutoFarm.isEffectivelyVisible(d, mmGui) then
			local clean = string.lower(tostring(d.Text):gsub("<[^>]+>", ""))
			if clean:find(lowTarget, 1, true) then
				return true
			end
		end
	end
	return false
end

function AutoFarm.isMatchmakingGuiOnScreen(mmGui)
	if not (mmGui and mmGui.Enabled) then return false end
	local allF = mmGui:FindFirstChild("All")
	if not (allF and allF.Visible) then return false end
	local sz = allF.AbsoluteSize
	if sz.X < 50 or sz.Y < 50 then return false end
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize
	if not vp then return true end
	local p = allF.AbsolutePosition
	local cx, cy = p.X + sz.X * 0.5, p.Y + sz.Y * 0.5
	return cx > 0 and cx < vp.X and cy > 0 and cy < vp.Y
end

function AutoFarm.findMapButton(mmGui, targetMap)
	local allF = mmGui and mmGui:FindFirstChild("All")
	local mapsBg = allF and allF:FindFirstChild("MapsBg")
	local maps = mapsBg and mapsBg:FindFirstChild("Maps")
	local sf = (maps and maps:FindFirstChild("ScrollingFrame")) or (mapsBg and mapsBg:FindFirstChildWhichIsA("ScrollingFrame", true))
	if not sf then return nil, nil end
	local lowTarget = string.lower(tostring(targetMap or ""))
	local node = sf:FindFirstChild(targetMap)
	if not node then
		for _, ch in ipairs(sf:GetChildren()) do
			if ch:IsA("GuiObject") then
				if string.lower(ch.Name) == lowTarget or string.lower(ch.Name):find(lowTarget, 1, true) then
					node = ch
					break
				end
				for _, d in ipairs(ch:GetDescendants()) do
					if d:IsA("TextLabel") and string.lower(tostring(d.Text or "")):find(lowTarget, 1, true) then
						node = ch
						break
					end
				end
				if node then break end
			end
		end
	end
	if not node then return nil, sf end
	local btn = node:FindFirstChild("MapButton") or (node:IsA("GuiButton") and node) or node:FindFirstChildWhichIsA("GuiButton", true)
	return btn, sf
end

-- Exact privacy button verified from LIVE log: PG.MatchmakingGui.Buttons.Public.Button
function AutoFarm.findPrivacyButton(mmGui)
	local btns = mmGui and mmGui:FindFirstChild("Buttons")
	if not btns then return nil, nil end
	for _, holderName in ipairs({ "Public", "Private", "Friends", "Privacy" }) do
		local h = btns:FindFirstChild(holderName)
		if h and (not h:IsA("GuiObject") or h.Visible) then
			local b = h:FindFirstChild("Button") or (h:IsA("GuiButton") and h) or h:FindFirstChildWhichIsA("GuiButton", true)
			if b then return b, h end
		end
	end
	local pub = btns:FindFirstChild("Public")
	if pub then
		local b = pub:FindFirstChild("Button") or (pub:IsA("GuiButton") and pub) or pub:FindFirstChildWhichIsA("GuiButton", true)
		return b, pub
	end
	return nil, nil
end

function AutoFarm.readPrivacyMode(mmGui)
	local _, holder = AutoFarm.findPrivacyButton(mmGui)
	if not holder or not AutoFarm.isEffectivelyVisible(holder, mmGui) then return "unknown", "" end
	local chunks = {}
	for _, d in ipairs(holder:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and AutoFarm.isEffectivelyVisible(d, mmGui) then
			local clean = tostring(d.Text):gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
			if clean ~= "" then chunks[#chunks + 1] = clean end
		end
	end
	local combined = table.concat(chunks, " ")
	local low = string.lower(combined)
	if low:find("private", 1, true) or low:find("solo", 1, true) or low:find("only me", 1, true)
		or low:find("1/1", 1, true) or low:find("closed", 1, true) or low:find("invite", 1, true)
		or low:find("locked", 1, true) or low:find("приват", 1, true) then
		return "private", combined
	elseif low:find("friend", 1, true) or low:find("друз", 1, true) then
		return "friends", combined
	elseif low:find("public", 1, true) or low:find("open", 1, true) or low:find("everyone", 1, true) then
		return "public", combined
	end
	return "unknown", combined
end

function AutoFarm.readBtnHolderText(holder, stopAt)
	if not holder then return "" end
	local chunks = {}
	if holder:IsA("TextButton") and holder.Text ~= "" then
		chunks[#chunks + 1] = tostring(holder.Text):gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
	end
	for _, d in ipairs(holder:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and AutoFarm.isEffectivelyVisible(d, stopAt or holder) then
			local clean = tostring(d.Text):gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
			if clean ~= "" then chunks[#chunks + 1] = clean end
		end
	end
	return table.concat(chunks, " ")
end

function AutoFarm.findStartOrCreateButton(mmGui)
	local btns = mmGui and mmGui:FindFirstChild("Buttons")
	if not btns then return nil, "" end
	-- Pass 1: visibly shown Create or Start holder
	for _, name in ipairs({ "Create", "Start" }) do
		local h = btns:FindFirstChild(name)
		if h and AutoFarm.isEffectivelyVisible(h, mmGui) then
			local b = h:FindFirstChild("Button") or (h:IsA("GuiButton") and h) or h:FindFirstChildWhichIsA("GuiButton", true)
			if b then return b, AutoFarm.readBtnHolderText(h, mmGui) end
		end
	end
	-- Pass 2: any visible button in Buttons whose label says Create or Start (excluding Leave / Public / Private)
	for _, ch in ipairs(btns:GetChildren()) do
		local nl = string.lower(ch.Name)
		if nl ~= "leave" and nl ~= "public" and nl ~= "private" and AutoFarm.isEffectivelyVisible(ch, mmGui) then
			local txt = AutoFarm.readBtnHolderText(ch, mmGui)
			local tl = string.lower(txt)
			if tl:find("create", 1, true) or tl:find("start", 1, true) then
				local b = ch:FindFirstChild("Button") or (ch:IsA("GuiButton") and ch) or ch:FindFirstChildWhichIsA("GuiButton", true)
				if b then return b, txt end
			end
		end
	end
	-- Pass 3: direct fallback to Start or Create even if tweening in
	for _, name in ipairs({ "Start", "Create" }) do
		local h = btns:FindFirstChild(name)
		if h then
			local b = h:FindFirstChild("Button") or (h:IsA("GuiButton") and h) or h:FindFirstChildWhichIsA("GuiButton", true)
			if b then return b, AutoFarm.readBtnHolderText(h, mmGui) end
		end
	end
	return nil, ""
end

-- Finds any visible "Start" / "Start Now" / "Start Game" button across MatchmakingGui or other Lobby ScreenGuis after Create
function AutoFarm.findAnyVisibleStartButton(pg, mmGui)
	if mmGui then
		local b, txt = AutoFarm.findStartOrCreateButton(mmGui)
		if b and AutoFarm.isEffectivelyVisible(b, mmGui) then
			local tl = string.lower(txt or "")
			if tl == "" or tl:find("start", 1, true) then
				return b, txt
			end
		end
	end
	if not pg then return nil, "" end
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= GUI_NAME and g.Name ~= "WindUI" then
			local gl = string.lower(g.Name)
			if gl:find("match", 1, true) or gl:find("party", 1, true) or gl:find("lobby", 1, true) or gl:find("queue", 1, true) or gl:find("room", 1, true) then
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("GuiButton") and AutoFarm.isEffectivelyVisible(d, g) then
						local holder = (d.Parent and d.Parent ~= g and d.Parent:IsA("GuiObject") and d.Parent.AbsoluteSize.Y <= 120) and d.Parent or d
						local txt = AutoFarm.readBtnHolderText(holder, g)
						local tl = string.lower(txt)
						if (tl == "start" or tl == "start now" or tl == "start game" or tl == "start match" or tl == "play")
							and not tl:find("leave", 1, true) and not tl:find("cancel", 1, true) then
							return d, txt
						end
					end
				end
			end
		end
	end
	return nil, ""
end

function AutoFarm.dumpMmDebug(mmGui, reasonStr, traceLines)
	local out = { "=== MM_DEBUG: " .. tostring(reasonStr) .. " ===" }
	if type(traceLines) == "table" and #traceLines > 0 then
		out[#out + 1] = "--- TRACE ---"
		for _, tl in ipairs(traceLines) do out[#out + 1] = "  " .. tostring(tl) end
	end
	if mmGui then
		local allF = mmGui:FindFirstChild("All")
		local dbgF = allF and allF:FindFirstChild("DifficultyBg")
		local btnsF = mmGui:FindFirstChild("Buttons")
		local pubF = btnsF and btnsF:FindFirstChild("Public")
		local stF = btnsF and btnsF:FindFirstChild("Start")
		out[#out + 1] = string.format("  Panels: mmEn=%s allVis=%s diffBgVis=%s pubVis=%s startVis=%s",
			tostring(mmGui.Enabled), tostring(allF and allF.Visible), tostring(dbgF and dbgF.Visible),
			tostring(pubF and pubF.Visible), tostring(stF and stF.Visible))
		local diffClip = dbgF and dbgF:FindFirstChild("Difficulty")
		if diffClip and diffClip:IsA("GuiObject") then
			out[#out + 1] = string.format("  DiffClip: pos=(%.0f,%.0f) sz=(%.0f,%.0f) clips=%s",
				diffClip.AbsolutePosition.X, diffClip.AbsolutePosition.Y, diffClip.AbsoluteSize.X, diffClip.AbsoluteSize.Y, tostring(diffClip.ClipsDescendants))
		end
		for _, d in ipairs(mmGui:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
				local effVis = AutoFarm.isEffectivelyVisible(d, mmGui)
				if effVis then
					local p = d:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui%.MatchmakingGui%.", "")
					local posStr = ""
					if dbgF and d:IsDescendantOf(dbgF) then
						posStr = string.format(" pos=(%.0f,%.0f) tr=%.1f z=%d", d.AbsolutePosition.X, d.AbsolutePosition.Y, d.TextTransparency or 0, d.ZIndex or 0)
					end
					out[#out + 1] = string.format("  [VIS] %s = %q (H=%.0f)%s", p, tostring(d.Text):gsub("[\r\n]+", " "), d.AbsoluteSize.Y, posStr)
				end
			end
		end
	end
	local txt = table.concat(out, "\n")
	if writefile then pcall(writefile, "rtd_mm_debug.txt", txt) end
	print(txt)
end

function AutoFarm.hideStartupPrompt()
	AutoFarm.promptSession = AutoFarm.promptSession + 1
	if AutoFarm.promptFrame and AutoFarm.promptFrame.Parent then
		AutoFarm.promptFrame.Visible = false
	end
end

function AutoFarm.enterMatchNow()
	if not isInLobby() or State.autoFarmJoining or State.unloaded then return false end
	AutoFarm.hideStartupPrompt()
	State.autoFarmJoining = true
	State.mmStartAck = false
	State.gameStartingAck = false
	local success = false
	local traceLines = {}
	local function addTrace(s)
		traceLines[#traceLines + 1] = string.format("[%.1fs] %s", os.clock() % 1000, tostring(s))
	end

	task.spawn(function()
		local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
		local okRun, errRun = pcall(function()
			-- Close WindUI menu briefly so nothing interferes with MatchmakingGui
			if State.setMenuOpenFn then pcall(State.setMenuOpenFn, false) end

			-- Quick optional lobby maintenance before entering match
			if Config.xmasCollectBeforeMatch then pcall(XmasBot.collectAllSync, Config.xmasAutoIncludeStatic, true) end
			if Config.autoBuyMerchant then pcall(MerchantBot.buySelectedOffers) end
			if Config.autoUpgradeUnits then pcall(upgradeAllReadyUnits) end
			if Config.autoUpgradeRunes then pcall(RuneUpg.upgradeAllReadyRunes) end

			pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
			local targetMap = tostring(Config.autoFarmMap or "Undead Fields")
			local targetDiff = tostring(Config.autoFarmDifficulty or "Intense")
			local targetDiffIdx = AutoFarm.getDifficultyIndex(targetDiff, true) or 3
			local wantPrivacy = (Config.autoFarmPrivate ~= false) and "private" or "public"
			local isMob = isMobileTouchDevice()
			-- Signal-first! On Android, NEVER use Mouse/Keyboard/Gamepad VIM (keeps TouchGui joystick + jump 100% intact!).
			local clickModes = isMob
				and { "conn_fire", "conn_fn", "firesig", "vim_touch_inset", "vim_touch_raw" }
				or { "conn_fire", "conn_fn", "firesig", "vim_full", "vim_none" }
			local workingMode = "conn_fire"
			local triedPads = {}

			local function orderedModes()
				local out = { workingMode }
				for _, m in ipairs(clickModes) do
					if m ~= workingMode then out[#out + 1] = m end
				end
				return out
			end

			local function getArrowBtns(mmGuiObj)
				local allF = mmGuiObj and mmGuiObj:FindFirstChild("All")
				local diffBg = allF and allF:FindFirstChild("DifficultyBg")
				if not diffBg then return nil, nil end
				local u = diffBg:FindFirstChild("ArrowUp") and (diffBg.ArrowUp:FindFirstChild("Button") or diffBg.ArrowUp:FindFirstChildWhichIsA("GuiButton", true))
				local d = diffBg:FindFirstChild("ArrowDown") and (diffBg.ArrowDown:FindFirstChild("Button") or diffBg.ArrowDown:FindFirstChildWhichIsA("GuiButton", true))
				return u, d
			end

			for attempt = 1, 3 do
				if State.unloaded or not isInLobby() or State.autoFarmCancelledLobby then break end
				if State.gameStartingAck then success = true break end

				local mmGui = pg and pg:FindFirstChild("MatchmakingGui")
				local alreadyOpen = AutoFarm.isMatchmakingGuiOnScreen(mmGui)
				addTrace(string.format("Attempt %d: target=%s(%s,%d) priv=%s alreadyOpen=%s mmStartAck=%s",
					attempt, targetMap, targetDiff, targetDiffIdx, wantPrivacy, tostring(alreadyOpen), tostring(State.mmStartAck)))

				local preBtns = mmGui and mmGui:FindFirstChild("Buttons")
				local preStartTxt = preBtns and preBtns:FindFirstChild("Start") and AutoFarm.readBtnHolderText(preBtns.Start, mmGui) or ""
				local roomAlreadyCreated = State.mmStartAck or (string.lower(preStartTxt) == "start")
				if not alreadyOpen and not roomAlreadyCreated then
					State.mmGuiOpen = false
					-- Step 1: Pick an empty 0/4 JoinArea pad (prefer one we haven't tried yet) & physically WALK + HOP into the dome!
					local chosenRec, emptyPads = LobbyTP.findEmptyJoinArea()
					if type(emptyPads) == "table" and #emptyPads > 1 then
						local fresh = {}
						for _, pRec in ipairs(emptyPads) do
							if not triedPads[pRec.area] then fresh[#fresh + 1] = pRec end
						end
						if #fresh > 0 then
							chosenRec = fresh[math.random(1, #fresh)]
						end
					end
					if chosenRec and chosenRec.area then triedPads[chosenRec.area] = true end

					local function isDomeOpenedNow()
						if State.mmGuiOpen then return true end
						mmGui = pg and pg:FindFirstChild("MatchmakingGui")
						return AutoFarm.isMatchmakingGuiOnScreen(mmGui)
					end

					if chosenRec then
						LobbyTP.walkIntoPlayPad(chosenRec, isDomeOpenedNow)
					else
						LobbyTP.pivotSafe(LobbyTP.getFloorPos(-0.4, 8.1, 123.8))
					end

					-- Active walk+jump nudge loop while waiting for OnOffMatchmakingGui("Join") (never stands dead-still inside dome!)
					local tWait = os.clock()
					local nudgeStage = 0
					local nudgeDirs = { Vector3.new(3.2, 0, 0), Vector3.new(-3.2, 0, 0), Vector3.new(0, 0, 3.2) }
					while (os.clock() - tWait) < 4.8 do
						if State.unloaded or State.autoFarmCancelledLobby then break end
						if isDomeOpenedNow() then break end
						local elapsed = os.clock() - tWait
						if chosenRec and elapsed >= (1.1 + nudgeStage * 1.15) and nudgeStage < 3 then
							nudgeStage = nudgeStage + 1
							local charN = localPlayer and localPlayer.Character
							local humN = charN and charN:FindFirstChildOfClass("Humanoid")
							if nudgeStage == 2 then
								-- Re-cross boundary cleanly from outside -> inside
								LobbyTP.walkIntoPlayPad(chosenRec, isDomeOpenedNow)
							else
								LobbyTP.pulsePadTouch(chosenRec)
								if humN and humN.Health > 0 then
									pcall(function()
										humN.Jump = true
										humN:MoveTo(chosenRec.pos + nudgeDirs[nudgeStage])
									end)
								end
							end
						end
						task.wait(0.12)
					end

					-- Stop any residual MoveTo once inside
					local charStop = localPlayer and localPlayer.Character
					local hrpStop = charStop and (charStop:FindFirstChild("HumanoidRootPart") or charStop.PrimaryPart)
					local humStop = charStop and charStop:FindFirstChildOfClass("Humanoid")
					if humStop and hrpStop then pcall(function() humStop:MoveTo(hrpStop.Position) end) end

					-- Let server GetUnlockedDifficulties & GetBestClearTimes finish cleanly!
					if isDomeOpenedNow() then
						task.wait(0.85)
					end
					addTrace("Step1 done: mmGuiOpen=" .. tostring(State.mmGuiOpen) .. " onScr=" .. tostring(AutoFarm.isMatchmakingGuiOnScreen(pg and pg:FindFirstChild("MatchmakingGui"))))
				end

				mmGui = pg and pg:FindFirstChild("MatchmakingGui")
				local domeReady = roomAlreadyCreated or State.mmGuiOpen or AutoFarm.isMatchmakingGuiOnScreen(mmGui)
				if not domeReady and not State.autoFarmCancelledLobby then
					addTrace(string.format("Step1: MatchmakingGui not open yet [%d/3] — retrying another dome...", attempt))
					task.wait(0.5)
				elseif mmGui and not State.autoFarmCancelledLobby then
					-- Step 2: Select Target Map via direct MouseButton1Click signal & WAIT FOR CHANGE
					local mapBtn = AutoFarm.findMapButton(mmGui, targetMap)
					local mapOk = AutoFarm.isMapSelected(mmGui, targetMap)
					if mapBtn and not mapOk then
						for _, m in ipairs(orderedModes()) do
							if State.unloaded or State.autoFarmCancelledLobby then break end
							AutoFarm.clickGuiButton(mapBtn, m)
							local changed = AutoFarm.waitForCond(function()
								return AutoFarm.isMapSelected(mmGui, targetMap)
							end, 1.4, 0.06)
							if changed then
								workingMode = m
								mapOk = true
								task.wait(0.35)
								break
							end
						end
					end
					addTrace(string.format("Step2 Map: ok=%s mode=%s", tostring(mapOk), workingMode))

					-- Step 3: Set EXACT Difficulty (ArrowUp/ArrowDown) with carousel-aware polling & tween settle delay!
					local arrowsInverted = false
					for stepD = 1, 10 do
						if State.unloaded or State.autoFarmCancelledLobby then break end
						local curIdx, curTxt = AutoFarm.readCurrentMatchmakingDiff(mmGui)
						if not curIdx or curIdx == targetDiffIdx then break end
						local upBtn, dnBtn = getArrowBtns(mmGui)
						if arrowsInverted then upBtn, dnBtn = dnBtn, upBtn end
						local wantUp = (curIdx < targetDiffIdx)
						local arrowBtn = wantUp and upBtn or dnBtn
						if not arrowBtn then break end

						local afterIdx = curIdx
						for _, m in ipairs(orderedModes()) do
							if State.unloaded or State.autoFarmCancelledLobby then break end
							AutoFarm.clickGuiButton(arrowBtn, m)
							local changed = AutoFarm.waitForCond(function()
								local ni = AutoFarm.readCurrentMatchmakingDiff(mmGui)
								return ni ~= nil and ni ~= curIdx
							end, 0.95, 0.05)
							afterIdx = AutoFarm.readCurrentMatchmakingDiff(mmGui) or curIdx
							if changed and afterIdx ~= curIdx then
								workingMode = m
								task.wait(0.28)
								break
							end
						end
						addTrace(string.format("Step3[%d]: %s(%d) -> %d (wantUp=%s mode=%s)", stepD, tostring(curTxt), curIdx, afterIdx, tostring(wantUp), workingMode))
						if afterIdx == curIdx then break end
						if (wantUp and afterIdx < curIdx) or ((not wantUp) and afterIdx > curIdx) then
							arrowsInverted = not arrowsInverted
						end
					end
					local finalDiffIdx, finalDiffTxt = AutoFarm.readCurrentMatchmakingDiff(mmGui)
					local diffOk = (finalDiffIdx == targetDiffIdx)
					addTrace(string.format("Step3 Final: diff=%s(%s)/%s ok=%s", tostring(finalDiffTxt), tostring(finalDiffIdx), targetDiff, tostring(diffOk)))

					-- Step 4: Set Privacy to PRIVATE (or Public) via MatchmakingGui.Buttons.Public.Button & VERIFY!
					local privBtn = AutoFarm.findPrivacyButton(mmGui)
					local curPriv, curPrivTxt = AutoFarm.readPrivacyMode(mmGui)
					local privOk = (curPriv == wantPrivacy)
					if privBtn and not privOk then
						if curPriv ~= "unknown" then
							local seenPrivStates = { [curPrivTxt] = true }
							for _ = 1, 4 do
								if State.unloaded or State.autoFarmCancelledLobby then break end
								local beforeP = curPriv
								local beforeTxt = curPrivTxt
								local clickedChanged = false
								for _, m in ipairs(orderedModes()) do
									if State.unloaded or State.autoFarmCancelledLobby then break end
									AutoFarm.clickGuiButton(privBtn, m)
									local changed = AutoFarm.waitForCond(function()
										local np, nt = AutoFarm.readPrivacyMode(mmGui)
										return np ~= beforeP or nt ~= beforeTxt
									end, 0.75, 0.05)
									curPriv, curPrivTxt = AutoFarm.readPrivacyMode(mmGui)
									if changed then
										workingMode = m
										clickedChanged = true
										task.wait(0.10)
										break
									end
								end
								if curPriv == wantPrivacy then
									privOk = true
									break
								end
								if wantPrivacy == "private" and clickedChanged and curPriv == "unknown" and curPrivTxt ~= "" and not seenPrivStates[curPrivTxt] then
									privOk = true
									break
								end
								seenPrivStates[curPrivTxt] = true
								if not clickedChanged then break end
							end
						else
							local clicksNeeded = (wantPrivacy == "private") and 2 or 0
							for _ = 1, clicksNeeded do
								AutoFarm.clickGuiButton(privBtn, workingMode)
								task.wait(0.30)
							end
							privOk = true
						end
					elseif not privBtn then
						privOk = true
					end
					addTrace(string.format("Step4 Priv: %s('%s') want=%s ok=%s", tostring(curPriv), tostring(curPrivTxt), wantPrivacy, tostring(privOk)))

					-- HARD SAFETY GUARD: NEVER click Create/Start if Map, Difficulty, or Privacy didn't match (unless room already created)!
					if not roomAlreadyCreated and (not mapOk or not diffOk or not privOk) then
						local diagStr = string.format("map=%s diff=%s/%s priv=%s('%s') [%d/3]",
							tostring(mapOk), tostring(finalDiffTxt or finalDiffIdx), targetDiff, tostring(curPriv), tostring(curPrivTxt or ""), attempt)
						AutoFarm.dumpMmDebug(mmGui, diagStr, traceLines)
						notifyUser("Auto-Farm", "Check failed: " .. diagStr, "alert-triangle", 5)
						task.wait(0.9)
					else
						-- Step 5: Buttons.Start.Button's Create/Start listener is SERVER-SIDE (verified from decompile)!
						-- Client-only firesignal/conn:Fire CANNOT reach server; use replicatesignal / GuiService.SelectedObject+Return / VIM!
						local startBtn, startTxt = AutoFarm.findStartOrCreateButton(mmGui)
						local okIns, insV = pcall(function() return GuiService:GetGuiInset() end)
						local vpV = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize
						addTrace(string.format("Step5 Enter: startBtn=%s txt='%s' repSig=%s vim=%s mmIgn=%s vp=%s ins=%s pos=%s sz=%s",
							tostring(startBtn ~= nil), tostring(startTxt), tostring(type(replicatesignal) == "function"),
							tostring(VirtualInputManager ~= nil), tostring(mmGui.IgnoreGuiInset),
							vpV and string.format("%.0fx%.0f", vpV.X, vpV.Y) or "?",
							(okIns and typeof(insV) == "Vector2") and string.format("%.0f,%.0f", insV.X, insV.Y) or "?",
							startBtn and string.format("%.0f,%.0f", startBtn.AbsolutePosition.X, startBtn.AbsolutePosition.Y) or "?",
							startBtn and string.format("%.0f,%.0f", startBtn.AbsoluteSize.X, startBtn.AbsoluteSize.Y) or "?"))
						if startBtn then
							task.wait(0.20)
							if Config.tgEnabled and Config.tgNotifyMatch then
								TgBot.sendAsync(string.format(T("tg_launching"),
									wantPrivacy == "private" and T("tg_priv_room") or T("tg_pub_room"), targetMap, targetDiff), false)
							end
							notifyUser("Auto-Farm", string.format("%s • %s (%s)",
								wantPrivacy == "private" and "Private" or "Public", targetMap, targetDiff), "play", 4)

							local serverClickModes = {}
							if type(replicatesignal) == "function" then
								serverClickModes[#serverClickModes + 1] = "replicatesig"
							end
							if isMob then
								-- Android/Mobile: ONLY Touch events (NEVER Return/ButtonA/Mouse which hide TouchGui joystick & jump!)
								for _, sm in ipairs({ "vim_touch_inset", "vim_touch_raw" }) do
									serverClickModes[#serverClickModes + 1] = sm
								end
							else
								for _, sm in ipairs({ "gui_enter", "vim_inset_1", "vim_raw_1", "gui_gamepad", "vim_inset_gui" }) do
									serverClickModes[#serverClickModes + 1] = sm
								end
							end

							local function isRoomCreatedNow()
								if State.mmStartAck or State.gameStartingAck then return true end
								local _, curTxt = AutoFarm.findStartOrCreateButton(mmGui)
								if string.lower(tostring(curTxt or "")) == "start" then return true end
								local allObj = mmGui:FindFirstChild("All")
								if allObj and not allObj.Visible then return true end
								return false
							end

							local startWorkingMode = nil
							-- Phase 5A: Click "Create" until room is created (OnOffMatchmakingGui("Start") / StartText == "Start")
							if not isRoomCreatedNow() then
								for ci = 1, #serverClickModes * 2 do
									if State.unloaded or not isInLobby() or State.autoFarmCancelledLobby then
										success = true
										break
									end
									if isRoomCreatedNow() then break end
									local liveBtn, liveTxt = AutoFarm.findStartOrCreateButton(mmGui)
									liveBtn = liveBtn or startBtn
									local m = serverClickModes[((ci - 1) % #serverClickModes) + 1]
									local okC = AutoFarm.clickGuiButton(liveBtn, m)
									addTrace(string.format("Step5A Create #%d: txt='%s' mode=%s ok=%s", ci, tostring(liveTxt), m, tostring(okC)))
									local created = AutoFarm.waitForCond(function()
										return (not isInLobby()) or isRoomCreatedNow()
									end, 1.05, 0.05)
									if created then
										startWorkingMode = m
										addTrace("Step5A Room CREATED via mode=" .. m .. "!")
										break
									end
								end
							end

							-- Phase 5B: Room created (StartText == "Start") -> click "Start" to launch portal & teleport!
							if not success and isRoomCreatedNow() and isInLobby() and not State.autoFarmCancelledLobby then
								task.wait(0.65)
								local orderedSrv = {}
								if startWorkingMode then orderedSrv[#orderedSrv + 1] = startWorkingMode end
								for _, sm in ipairs(serverClickModes) do
									if sm ~= startWorkingMode then orderedSrv[#orderedSrv + 1] = sm end
								end

								for si = 1, #orderedSrv * 2 do
									if State.unloaded or not isInLobby() or State.autoFarmCancelledLobby or State.gameStartingAck then
										success = true
										break
									end
									local postBtn, postTxt = AutoFarm.findAnyVisibleStartButton(pg, mmGui)
									postBtn = postBtn or AutoFarm.findStartOrCreateButton(mmGui) or startBtn
									local pm = orderedSrv[((si - 1) % #orderedSrv) + 1]
									local okS = AutoFarm.clickGuiButton(postBtn, pm)
									addTrace(string.format("Step5B Start #%d: txt='%s' mode=%s ok=%s", si, tostring(postTxt), pm, tostring(okS)))
									local started = AutoFarm.waitForCond(function()
										return (not isInLobby()) or State.gameStartingAck
									end, 1.30, 0.05)
									if started then
										addTrace("Step5B GameStarting CONFIRMED via mode=" .. pm .. "!")
										success = true
										break
									end
								end
							end

							-- If GameStarting fired, wait cleanly for teleport to complete
							if State.gameStartingAck then
								success = true
								local tTp = os.clock()
								while (os.clock() - tTp) < 12.0 do
									if State.unloaded or not isInLobby() then break end
									task.wait(0.25)
								end
							end

							if success then break end
							AutoFarm.dumpMmDebug(mmGui, string.format("Step5 timeout (mmStartAck=%s gameStartingAck=%s) [%d/3]",
								tostring(State.mmStartAck), tostring(State.gameStartingAck), attempt), traceLines)
						else
							AutoFarm.dumpMmDebug(mmGui, "Step5: startBtn NOT FOUND", traceLines)
						end
					end
				end
				task.wait(0.9)
			end

			if not success and not State.autoFarmCancelledLobby and not State.unloaded and isInLobby() then
				AutoFarm.dumpMmDebug(pg and pg:FindFirstChild("MatchmakingGui"), "Final failure", traceLines)
				notifyUser("Auto-Farm", "Failed to auto-join! See workspace/rtd_mm_debug.txt", "alert-triangle", 5)
				if Config.tgEnabled and (Config.tgNotifyStall or Config.tgNotifyMatch) then
					TgBot.sendAsync(string.format(T("tg_launch_fail"), tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty)), true, false, true)
				end
			end
		end)
		if not okRun then
			addTrace("RUNTIME ERROR: " .. tostring(errRun))
			AutoFarm.dumpMmDebug(pg and pg:FindFirstChild("MatchmakingGui"), "RUNTIME_ERROR: " .. tostring(errRun), traceLines)
			notifyUser("Auto-Farm Error", tostring(errRun), "alert-triangle", 6)
			warn("[Reverse TD AutoFarm]", errRun)
		end
		restoreMobileTouchControls()
		State.autoFarmJoining = false
	end)
	return true
end
function AutoFarm.ensurePromptUi()
	if AutoFarm.promptFrame and AutoFarm.promptFrame.Parent then return AutoFarm.promptFrame end
	local fr = Instance.new("Frame")
	fr.Name = "RtdAutoFarmPrompt"
	fr.Size = UDim2.fromOffset(330, 128)
	fr.AnchorPoint = Vector2.new(0.5, 0)
	fr.Position = UDim2.new(0.5, 0, 0, 74)
	fr.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	fr.BackgroundTransparency = 0.05
	fr.BorderSizePixel = 0
	fr.Active = true
	fr.Visible = false
	fr.ZIndex = 145
	fr.Parent = screenGui
	Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 12)
	local st = Instance.new("UIStroke", fr)
	st.Color = Color3.fromRGB(70, 225, 145)
	st.Thickness = 1.6

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 24)
	title.Position = UDim2.fromOffset(10, 10)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(245, 248, 255)
	title.ZIndex = 146
	title.Parent = fr

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -20, 0, 22)
	sub.Position = UDim2.fromOffset(10, 36)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold
	sub.TextSize = 12
	sub.TextColor3 = Color3.fromRGB(155, 225, 195)
	sub.ZIndex = 146
	sub.Parent = fr

	local btnYes = Instance.new("TextButton")
	btnYes.Size = UDim2.new(0.47, 0, 0, 44)
	btnYes.Position = UDim2.new(0.03, 0, 1, -54)
	btnYes.BackgroundColor3 = Color3.fromRGB(36, 165, 90)
	btnYes.BorderSizePixel = 0
	btnYes.Font = Enum.Font.GothamBlack
	btnYes.TextSize = 13
	btnYes.TextColor3 = Color3.new(1, 1, 1)
	btnYes.ZIndex = 147
	btnYes.Parent = fr
	Instance.new("UICorner", btnYes).CornerRadius = UDim.new(0, 8)

	local btnNo = Instance.new("TextButton")
	btnNo.Size = UDim2.new(0.47, 0, 0, 44)
	btnNo.Position = UDim2.new(0.50, 0, 1, -54)
	btnNo.BackgroundColor3 = Color3.fromRGB(185, 52, 58)
	btnNo.BorderSizePixel = 0
	btnNo.Font = Enum.Font.GothamBlack
	btnNo.TextSize = 13
	btnNo.TextColor3 = Color3.new(1, 1, 1)
	btnNo.ZIndex = 147
	btnNo.Parent = fr
	Instance.new("UICorner", btnNo).CornerRadius = UDim.new(0, 8)

	addConn(btnYes.MouseButton1Click:Connect(function()
		State.autoFarmCancelledLobby = false
		AutoFarm.enterMatchNow()
	end))
	addConn(btnNo.MouseButton1Click:Connect(function()
		State.autoFarmCancelledLobby = true
		AutoFarm.hideStartupPrompt()
		notifyUser("Auto-Farm", T("prompt_cancelled"), "x", 3.5)
	end))

	AutoFarm.promptFrame = fr
	AutoFarm.promptTitle = title
	AutoFarm.promptSub = sub
	AutoFarm.btnYes = btnYes
	AutoFarm.btnNo = btnNo
	return fr
end

function AutoFarm.showStartupPrompt()
	if not isInLobby() or State.unloaded then return end
	local fr = AutoFarm.ensurePromptUi()
	AutoFarm.promptSession = AutoFarm.promptSession + 1
	local mySess = AutoFarm.promptSession
	State.autoFarmCancelledLobby = false

	AutoFarm.promptTitle.Text = string.format("%s • %s (%s)", T("prompt_title"), tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty))
	AutoFarm.btnYes.Text = T("prompt_yes")
	AutoFarm.btnNo.Text = T("prompt_no")
	fr.Visible = true

	local sec = math.clamp(math.floor(tonumber(Config.autoFarmPromptSec) or 12), 5, 30)
	task.spawn(function()
		for rem = sec, 1, -1 do
			if State.unloaded or AutoFarm.promptSession ~= mySess or not isInLobby() or State.autoFarmCancelledLobby then
				return
			end
			AutoFarm.promptSub.Text = string.format(T("prompt_wait"), rem)
			task.wait(1.0)
		end
		if State.unloaded or AutoFarm.promptSession ~= mySess or not isInLobby() or State.autoFarmCancelledLobby then
			return
		end
		AutoFarm.enterMatchNow()
	end)
end

-- Shared Lobby Rejoin helper (used by Kick/Disconnect AND Anti-Stall!)
function AutoFarm.rejoinLobbyNow(delaySec)
	local targetPlace = tonumber(Config.lobbyPlaceId) or LOBBY_PLACE_ID
	State.teleportingUntil = os.clock() + 35
	FarmStats.saveSession(true, false)
	task.spawn(function()
		if (delaySec or 0) > 0 then task.wait(delaySec) end
		for _ = 1, 6 do
			if State.unloaded then break end
			State.teleportingUntil = os.clock() + 30
			local ok = pcall(function()
				TeleportService:Teleport(targetPlace, localPlayer)
			end)
			if ok then task.wait(10.0) else task.wait(6.0) end
		end
	end)
end
State.rejoinLobbyFn = AutoFarm.rejoinLobbyNow

-- Kick / Disconnect / Manual Leave handler (sends immediate non-throttled Telegram alert + /fail ping to Healthchecks!)
function AutoFarm.handleDisconnectError(errMsg)
	if State.unloaded or State.autoRejoinTriggered then return end
	local cleanErr = tostring(errMsg or "Disconnected"):gsub("[\r\n]+", " ")
	if string.lower(cleanErr):find("disconnectclientinitiated", 1, true) then
		-- Manual Leave: NEVER auto-rejoin, instead send Final Session Summary!
		FarmStats.sendFinalSessionSummary(true)
		return
	end
	State.autoRejoinTriggered = true
	-- Notify Healthchecks.io immediately on kick/error instead of waiting for grace timeout
	TgBot.pingHealthcheck("/fail")
	if Config.tgEnabled and Config.tgNotifyDisconnect then
		local body = string.format("%s\n%s: %s\n%s\n\n%s",
			T("tg_kick_title"), T("tg_kick_reason"), cleanErr,
			Config.autoRejoinEnabled and T("tg_kick_rejoin_on") or T("tg_kick_rejoin_off"),
			FarmStats.buildReportText(T("tg_rep_manual"), false))
		TgBot.send(body, true, false, true)
	end
	if not Config.autoRejoinEnabled then
		FarmStats.saveSession(true, true)
		return
	end
	AutoFarm.rejoinLobbyNow(4.5)
end

pcall(function()
	addConn(GuiService.ErrorMessageChanged:Connect(function()
		if State.unloaded then return end
		local msg = ""
		pcall(function() msg = GuiService:GetErrorMessage() end)
		if type(msg) == "string" and msg ~= "" then
			AutoFarm.handleDisconnectError(msg)
		end
	end))
end)

task.spawn(function()
	pcall(function()
		local pgPrompt = CoreGui:FindFirstChild("RobloxPromptGui") or CoreGui:WaitForChild("RobloxPromptGui", 10)
		local overlay = pgPrompt and (pgPrompt:FindFirstChild("promptOverlay") or pgPrompt:WaitForChild("promptOverlay", 10))
		if overlay and not State.unloaded then
			addConn(overlay.ChildAdded:Connect(function(ch)
				if State.unloaded or not ch then return end
				if ch.Name == "ErrorPrompt" then
					task.delay(0.3, function()
						local txt = "ErrorPrompt"
						for _, d in ipairs(ch:GetDescendants()) do
							if d:IsA("TextLabel") and d.Name == "ErrorMessage" and d.Text ~= "" then
								txt = d.Text
								break
							end
						end
						AutoFarm.handleDisconnectError(txt)
					end)
				end
			end))
		end
	end)
end)

-- Watchdog + Exact Inventory Sync + Periodic Telegram Reports + 30s Healthchecks.io Pulse + Match Auto-Speed/AutoReady
task.spawn(function()
	task.wait(2.0)
	FarmStats.refreshAllSync()
	while not State.unloaded do
		local now = os.clock()
		-- Update saved Lobby PlaceId whenever in Lobby
		if isInLobby() and game.PlaceId > 0 then
			Config.lobbyPlaceId = game.PlaceId
		end

		-- Keep exact gold & inventory snapshot fresh every ~40s (so leave/crash summary is ALWAYS accurate!)
		if (now - (FarmStats.lastRefreshAt or 0)) >= 40 then
			FarmStats.refreshAllAsync()
		end

		-- Ensure AutoReady & 2x TimeSpeed in match if enabled
		if isInMatch() and Config.autoMatchTimeSpeed and localPlayer then
			local ev = getEvents()
			local cs = ev and ev:FindFirstChild("ChangeSetting")
			if cs and cs:IsA("RemoteEvent") then
				if localPlayer:GetAttribute("Setting_AutoReady") == false then
					pcall(function() cs:FireServer("AutoReady", true) end)
				end
				if localPlayer:GetAttribute("Gamepass_x2TimeSpeed") == true and localPlayer:GetAttribute("Setting_AutoTimeSpeed") == false then
					pcall(function() cs:FireServer("AutoTimeSpeed", true) end)
				end
			end
		end

		-- Healthchecks.io Dead-Man's Switch ping every 30s (with Period=1m & Grace=1m, hard crashes alert in ~1.5-2 min!)
		if tostring(Config.hcPingUrl or ""):gsub("%s+", "") ~= "" and (now - FarmStats.lastHcPingAt) >= 30 then
			FarmStats.lastHcPingAt = now
			TgBot.pingHealthcheck()
		end

		-- Anti-Stall ("Анти-столб"): capped Telegram alerts + automatic rejoin back into match!
		local farmExpected = (isInMatch() and (Config.fullAutoFarm or Config.waveSpawnerEnabled or Config.skipVictoryAutoRetry))
			or (isInLobby() and Config.fullAutoFarm and not State.autoFarmCancelledLobby)
		local idleSec = now - (FarmStats.lastActivityAt or now)

		if farmExpected then
			-- 1. Capped Stall Alerts in Telegram (never spams infinitely!)
			local stallMin = tonumber(Config.tgStallAlertMin) or 0
			local maxAlerts = math.clamp(tonumber(Config.tgStallMaxAlerts) or 2, 1, 5)
			if Config.tgEnabled and Config.tgNotifyStall and stallMin > 0 and FarmStats.stallAlertsSent < maxAlerts then
				if idleSec >= (stallMin * 60) and (now - FarmStats.lastStallAlertAt) >= math.max(180, stallMin * 60) then
					FarmStats.lastStallAlertAt = now
					FarmStats.stallAlertsSent = FarmStats.stallAlertsSent + 1
					local rejMinInfo = tonumber(Config.stallAutoRejoinMin) or 0
					local hdr = string.format("%s (%d/%d)%s",
						T("tg_stall_title"), FarmStats.stallAlertsSent, maxAlerts,
						rejMinInfo > 0 and (" • " .. T("tg_stall_rejoin_at") .. " " .. tostring(rejMinInfo) .. T("tg_lbl_min")) or "")
					task.spawn(function()
						FarmStats.refreshAllSync()
						TgBot.send(FarmStats.buildReportText(hdr, false), true, false, true)
					end)
				end
			end

			-- 2. Anti-Stall Auto-Rejoin: if stalled >= stallAutoRejoinMin, rejoin Lobby -> auto-enter same Map & Difficulty!
			local rejoinMin = tonumber(Config.stallAutoRejoinMin) or 0
			if rejoinMin > 0 and not FarmStats.stallRejoinTriggered and idleSec >= (rejoinMin * 60) then
				if isInLobby() and not FarmStats.stallLobbyRetried and not State.autoFarmJoining then
					FarmStats.stallLobbyRetried = true
					FarmStats.lastActivityAt = now - math.max(0, (rejoinMin - 2) * 60)
					if Config.tgEnabled and Config.tgNotifyStall then
						TgBot.sendAsync(string.format(T("tg_stall_lobby_retry"),
							math.floor(idleSec / 60), tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty)), false)
					end
					AutoFarm.enterMatchNow()
				else
					FarmStats.stallRejoinTriggered = true
					if Config.tgEnabled and Config.tgNotifyStall then
						TgBot.sendAsync(string.format(T("tg_stall_rejoining"),
							math.floor(idleSec / 60), tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty)), true, false, true)
					end
					notifyUser("Anti-Stall", "Stalled " .. tostring(math.floor(idleSec / 60)) .. "m -> Rejoining Lobby...", "refresh-cw", 4)
					AutoFarm.rejoinLobbyNow(2.0)
				end
			end
		end

		-- Periodic Farm Reports in Telegram (controlled by tgNotifyReports toggle!)
		if Config.tgEnabled and Config.tgNotifyReports then
			local repMin = tonumber(Config.tgReportIntervalMin) or 0
			if repMin > 0 and (now - FarmStats.lastReportAt) >= (repMin * 60) then
				FarmStats.lastReportAt = now
				task.spawn(function()
					FarmStats.refreshAllSync()
					if not State.unloaded and Config.tgEnabled and Config.tgNotifyReports then
						TgBot.send(FarmStats.buildReportText(T("tg_rep_title"), false), false, false, false)
					end
				end)
			end
		end

		task.wait(10.0)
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

		add("=== [REVERSE TOWER DEFENSE SCANNER v3.17 | WindUI] ===")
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
		if isInMatch() then
			local mi = ReplicatedStorage:FindFirstChild("MapInfo")
			add(string.format("  MatchMode: Endless=%s | MapInfo=%s%s", tostring(WaveBot.isEndlessMatch and WaveBot.isEndlessMatch()), mi and mi.ClassName or "nil", fmtAttrs(mi)))
			if mi then local limM = { n = 0 } dumpValueTree(mi, "    ", 0, out, limM) end
		end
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
		if isInLobby() and pg then
			local mm = pg:FindFirstChild("MatchmakingGui")
			if mm then
				local allF = mm:FindFirstChild("All")
				local mb = AutoFarm.findMapButton(mm, Config.autoFarmMap or "Undead Fields")
				local dIdx, dTxt = AutoFarm.readCurrentMatchmakingDiff(mm)
				local stBtn = mm:FindFirstChild("Buttons") and mm.Buttons:FindFirstChild("Start") and mm.Buttons.Start:FindFirstChild("Button")
				local function cntC(b)
					if not (b and b:IsA("GuiButton") and getconnections) then return "?" end
					return string.format("clk=%d,act=%d,dn=%d,up=%d",
						#AutoFarm.getRealSignalConns(b.MouseButton1Click), #AutoFarm.getRealSignalConns(b.Activated),
						#AutoFarm.getRealSignalConns(b.MouseButton1Down), #AutoFarm.getRealSignalConns(b.MouseButton1Up))
				end
				local pMode, pTxt = AutoFarm.readPrivacyMode(mm)
				local pBtn = AutoFarm.findPrivacyButton(mm)
				add(string.format("  MatchmakingGui: en=%s onScr=%s allVis=%s mapSel=%s diff=%s('%s') priv=%s('%s') mapBtn=%s(%s) privBtn=%s(%s) startBtn=%s(%s)",
					tostring(mm.Enabled), tostring(AutoFarm.isMatchmakingGuiOnScreen(mm)), tostring(allF and allF.Visible),
					tostring(AutoFarm.isMapSelected(mm, Config.autoFarmMap or "Undead Fields")),
					tostring(dIdx), tostring(dTxt), tostring(pMode), tostring(pTxt),
					tostring(mb ~= nil), cntC(mb), tostring(pBtn ~= nil), cntC(pBtn), tostring(stBtn ~= nil), cntC(stBtn)))
			end
		end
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
		parts[#parts + 1] = "=== [REVERSE TOWER DEFENSE LIVE LOG v3.17] ==="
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
State.syncWindFn = syncWindUIFromConfig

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
State.setMenuOpenFn = setMenuOpen
State.isMenuOpenFn = isWindWindowOpen

-- Upgrade confirmation tracker + Instant Upgrade Toast (when cutscene is skipped!)
do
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
		local uiSpyCb = function()
			if not (State.liveActive and Config.spyUiClicks) then return end
			local txt = btn:IsA("TextButton") and btn.Text or ""
			if txt == "" then
				local tl = btn:FindFirstChildWhichIsA("TextLabel", true)
				if tl then txt = tl.Text end
			end
			txt = txt:gsub("[\r\n]+", " ")
			local full = btn:GetFullName():gsub("^Players%.[^%.]+%.PlayerGui%.", "PG.")
			liveLog(string.format("[UI_CLICK] %s (txt='%s')", full, string.sub(txt, 1, 32)), "UICLICK|" .. full)
		end
		State.ourProtectedFns[uiSpyCb] = true
		table.insert(State.liveConns, btn.MouseButton1Click:Connect(uiSpyCb))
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

	local function deepCopyPlain(tbl)
		local copy = {}
		for tk, tv in pairs(tbl) do
			if type(tv) == "table" then
				copy[tk] = deepCopyPlain(tv)
			elseif type(tv) == "boolean" or type(tv) == "number" or type(tv) == "string" then
				copy[tk] = tv
			end
		end
		return copy
	end

	local function serialize()
		local payload = { __lang = CurrentLang, hud = captureHudLayout(), data = {} }
		for k, v in pairs(Config) do
			if typeof(v) == "EnumItem" then
				payload.data[k] = { __key = v.Name }
			elseif type(v) == "table" then
				payload.data[k] = deepCopyPlain(v)
			elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
				payload.data[k] = v
			end
		end
		return HttpService:JSONEncode(payload)
	end

	local function applyAll()
		syncSkipUpgradeCutscene(Config.skipUpgradeCutscene)
		syncShiftLockGuard()
		if Config.exactTowerHp then refreshTowerHpLabels() else clearTowerHpLabels() end
		pcall(XmasBot.applyConfig)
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
						local rawK = (mv == true and type(mk) == "string") and mk or (type(mv) == "string" and mv or nil)
						if rawK then
							local normId = MerchantBot.labelToId(rawK) or rawK
							map[normId] = true
						end
					end
					Config.merchantWhitelist = map
				elseif k == "waveProfiles" and type(v) == "table" then
					for pk, pv in pairs(v) do
						if type(pv) == "table" then
							local dst = WaveBot.ensureWaveProfile(pk)
							dst.enabled = pv.enabled == true
							for _, fk in ipairs({ "s1", "s2", "s3", "s4", "s5", "boss" }) do
								if type(pv[fk]) == "number" then dst[fk] = pv[fk] end
							end
						end
					end
				elseif type(v) == type(Config[k]) then
					Config[k] = v
				end
			end
		end
		-- Backward-compat migration from old v3.15 Telegram keys
		if type(data.tgAlertOnDisconnect) == "boolean" and data.tgNotifyDisconnect == nil then
			Config.tgNotifyDisconnect = data.tgAlertOnDisconnect
		end
		if type(data.tgAlertOnLobby) == "boolean" and data.tgNotifyMatch == nil then
			Config.tgNotifyMatch = data.tgAlertOnLobby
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
		if ensureDirs() then pcall(writefile, CFG_DIR .. "/" .. name .. ".json", payload) end
		local okL, msgL = load(name, false, rebuildFn, false)
		if okL then return true, T("cfg_imported") .. name, name end
		return false, msgL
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
		Window:Tag({ Title = "v3.17 Public", Color = Color3.fromHex("#30ff6a") })
	end)

	-- 0. AUTO-FARM, TELEPORTS & TELEGRAM
	local tabAutoFarm = Window:Tab({ Title = T("tab_autofarm"), Icon = "bot" })
	do
		local secAf = tabAutoFarm:Section({ Title = T("sec_autofarm"), Opened = true })
		FnUI.bindToggle(secAf, T("opt_full_autofarm"), "fullAutoFarm", function(v)
			if v then
				Config.waveSpawnerEnabled = true
				Config.skipVictoryAutoRetry = true
				Config.antiAfk = true
				State.autoFarmCancelledLobby = false
				FarmStats.markActivity()
				syncWindUIFromConfig()
				if isInLobby() and not State.autoFarmJoining then
					AutoFarm.showStartupPrompt()
				end
			else
				State.autoFarmCancelledLobby = true
				AutoFarm.hideStartupPrompt()
			end
		end)
		FnUI.bindDropdown(secAf, { Title = T("opt_af_map"), Values = AutoFarm.getMapList() },
			function() return Config.autoFarmMap or "Undead Fields" end,
			function(val) Config.autoFarmMap = tostring(val or "Undead Fields") end)
		FnUI.bindDropdown(secAf, { Title = T("opt_af_diff"), Values = AutoFarm.DIFF_LIST },
			function() return Config.autoFarmDifficulty or "Intense" end,
			function(val) Config.autoFarmDifficulty = tostring(val or "Intense") end)
		FnUI.bindToggle(secAf, T("opt_af_private"), "autoFarmPrivate")
		FnUI.bindSlider(secAf, T("opt_af_prompt_sec"), 1, 5, 30, "autoFarmPromptSec")
		FnUI.bindToggle(secAf, T("opt_af_rejoin"), "autoRejoinEnabled")
		FnUI.bindToggle(secAf, T("opt_af_speed"), "autoMatchTimeSpeed")
		secAf:Button({
			Title = T("opt_af_enter_now"),
			Icon = "play",
			Callback = function()
				State.autoFarmCancelledLobby = false
				if not isInLobby() then
					notifyUser("Auto-Farm", T("tp_not_lobby"), "alert-triangle", 3)
					return
				end
				AutoFarm.enterMatchNow()
			end,
		})
		secAf:Button({
			Title = T("opt_af_show_prompt"),
			Icon = "bell",
			Callback = function()
				if not isInLobby() then
					notifyUser("Auto-Farm", T("tp_not_lobby"), "alert-triangle", 3)
					return
				end
				State.autoFarmCancelledLobby = false
				State.autoFarmJoining = false
				AutoFarm.showStartupPrompt()
			end,
		})

		local secTp = tabAutoFarm:Section({ Title = T("sec_teleports"), Opened = true })
		local function addTpBtn(titleKey, icon, targetKind)
			secTp:Button({
				Title = T(titleKey),
				Icon = icon,
				Callback = function()
					local ok, msg = LobbyTP.toTarget(targetKind)
					notifyUser("Teleport", msg, ok and "map-pin" or "alert-triangle", 2.5)
				end,
			})
		end
		addTpBtn("opt_tp_play", "swords", "play_pad")
		addTpBtn("opt_tp_play_near", "compass", "play_near")
		addTpBtn("opt_tp_merchant", "shopping-bag", "merchant")
		addTpBtn("opt_tp_craft", "hammer", "craft")
		addTpBtn("opt_tp_lb", "trophy", "leaderboards")
		addTpBtn("opt_tp_well", "sparkles", "well")

		local secTg = tabAutoFarm:Section({ Title = T("sec_telegram"), Opened = false })
		FnUI.bindToggle(secTg, T("opt_tg_enable"), "tgEnabled")
		local inpTok = secTg:Input({
			Title = T("opt_tg_token"),
			Value = tostring(Config.tgBotToken or ""),
			Placeholder = T("opt_tg_token_ph"),
			Callback = function(txt)
				if isUiSyncGuarded() then return end
				Config.tgBotToken = tostring(txt or "")
			end,
		})
		FnUI.regSync(function()
			if inpTok and type(inpTok.Set) == "function" then inpTok:Set(tostring(Config.tgBotToken or "")) end
		end)
		local inpCid = secTg:Input({
			Title = T("opt_tg_chatid"),
			Value = tostring(Config.tgChatId or ""),
			Placeholder = T("opt_tg_chatid_ph"),
			Callback = function(txt)
				if isUiSyncGuarded() then return end
				Config.tgChatId = tostring(txt or "")
			end,
		})
		FnUI.regSync(function()
			if inpCid and type(inpCid.Set) == "function" then inpCid:Set(tostring(Config.tgChatId or "")) end
		end)
		FnUI.bindToggle(secTg, T("opt_tg_quiet"), "tgQuietReports")
		FnUI.bindToggle(secTg, T("opt_tg_notify_reports"), "tgNotifyReports")
		FnUI.bindToggle(secTg, T("opt_tg_notify_stall"), "tgNotifyStall")
		FnUI.bindToggle(secTg, T("opt_tg_notify_disc"), "tgNotifyDisconnect")
		FnUI.bindToggle(secTg, T("opt_tg_notify_match"), "tgNotifyMatch")
		FnUI.bindToggle(secTg, T("opt_tg_notify_merchant"), "tgNotifyMerchant")
		FnUI.bindToggle(secTg, T("opt_tg_notify_end"), "tgNotifySessionEnd")
		FnUI.bindSlider(secTg, T("opt_tg_report"), 5, 0, 120, "tgReportIntervalMin")
		FnUI.bindSlider(secTg, T("opt_tg_stall"), 1, 0, 30, "tgStallAlertMin")
		FnUI.bindSlider(secTg, T("opt_tg_stall_max"), 1, 1, 5, "tgStallMaxAlerts")
		FnUI.bindSlider(secTg, T("opt_stall_rejoin"), 1, 0, 30, "stallAutoRejoinMin")
		local inpHc = secTg:Input({
			Title = T("opt_hc_url"),
			Value = tostring(Config.hcPingUrl or ""),
			Placeholder = T("opt_hc_url_ph"),
			Callback = function(txt)
				if isUiSyncGuarded() then return end
				Config.hcPingUrl = tostring(txt or "")
			end,
		})
		FnUI.regSync(function()
			if inpHc and type(inpHc.Set) == "function" then inpHc:Set(tostring(Config.hcPingUrl or "")) end
		end)
		secTg:Button({
			Title = T("opt_tg_test"),
			Icon = "send",
			Callback = function()
				task.spawn(function()
					local ok, info = TgBot.send(T("tg_test_msg"), true, true, true)
					notifyUser("Telegram", ok and T("tg_test_ok") or ("Error: " .. tostring(info)), ok and "check" or "alert-triangle", 4)
				end)
			end,
		})
		secTg:Button({
			Title = T("opt_tg_report_now"),
			Icon = "bar-chart-2",
			Callback = function()
				task.spawn(function()
					FarmStats.refreshAllSync()
					local ok, info = TgBot.send(FarmStats.buildReportText(T("tg_rep_manual"), false), true, true, true)
					notifyUser("Telegram", ok and T("tg_test_ok") or ("Error: " .. tostring(info)), ok and "check" or "alert-triangle", 4)
				end)
			end,
		})
		secTg:Button({
			Title = T("opt_tg_reset_session"),
			Icon = "rotate-ccw",
			Callback = function()
				task.spawn(function()
					FarmStats.resetSession()
					notifyUser("Telegram", T("tg_session_reset"), "check", 3)
				end)
			end,
		})
	end

	-- 1. COMBAT & ABILITIES (PER-WAVE AUTOPILOT!)
	local tabCombat = Window:Tab({ Title = T("tab_combat"), Icon = "swords" })
	do
		local secWave = tabCombat:Section({ Title = T("sec_wave_spawner"), Opened = true })
		FnUI.bindToggle(secWave, T("opt_wave_enable"), "waveSpawnerEnabled", function(v)
			if v then
				WaveBot.refreshEquippedSlots(true)
				WaveBot.disableNativeAutoSpawnIfNeeded()
			end
		end)
		FnUI.bindToggle(secWave, T("opt_wave_strict_first"), "waveStrictQuotaFirst")
		FnUI.bindToggle(secWave, T("opt_wave_reserve"), "waveReserveEnergy")
		FnUI.bindToggle(secWave, T("opt_wave_no_native"), "waveDisableNativeAuto")
		FnUI.bindToggle(secWave, T("opt_auto_skip_end"), "autoSkipEndPrompts")
		FnUI.bindToggle(secWave, T("opt_skip_victory"), "skipVictoryAutoRetry")
		FnUI.bindToggle(secWave, T("opt_endless_defeat_retry"), "endlessAutoRetryOnDefeat")
		FnUI.bindSlider(secWave, T("opt_endless_target_rounds"), 1, 0, 20, "endlessTargetRounds")

		local waveChoices = {
			{ key = "default", lbl = T("wf_def") },
			{ key = "w1",      lbl = T("wf_w1") },
			{ key = "w2",      lbl = T("wf_w2") },
			{ key = "w3",      lbl = T("wf_w3") },
			{ key = "w4",      lbl = T("wf_w4") },
			{ key = "w5",      lbl = T("wf_w5") },
			{ key = "w6p",     lbl = T("wf_w6p") },
			{ key = "boss",    lbl = T("wf_boss") },
		}
		local waveLbls = {}
		local function lblForWaveKey(k)
			for _, it in ipairs(waveChoices) do if it.key == k then return it.lbl end end
			return waveChoices[1].lbl
		end
		local function keyForWaveLbl(lbl)
			for _, it in ipairs(waveChoices) do if it.lbl == lbl then return it.key end end
			return "default"
		end
		for _, it in ipairs(waveChoices) do waveLbls[#waveLbls + 1] = it.lbl end

		local waveUiGuard = false
		local togWaveProfEn = nil
		local waveSliders = {}

		local function readCurWaveVal(slotField)
			local k = State.waveEditKey or "default"
			if k == "default" then
				if slotField == "boss" then return tonumber(Config.waveBossSlot) or 0 end
				return tonumber(Config["waveSlot" .. slotField:sub(2)]) or 0
			end
			local p = WaveBot.ensureWaveProfile(k)
			return tonumber(p[slotField]) or 0
		end

		local function writeCurWaveVal(slotField, num)
			local k = State.waveEditKey or "default"
			if k == "default" then
				if slotField == "boss" then Config.waveBossSlot = num
				else Config["waveSlot" .. slotField:sub(2)] = num end
			else
				local p = WaveBot.ensureWaveProfile(k)
				p[slotField] = num
				if not p.enabled and num > 0 then
					p.enabled = true
					if togWaveProfEn and type(togWaveProfEn.Set) == "function" then
						waveUiGuard = true
						pcall(function() togWaveProfEn:Set(true) end)
						waveUiGuard = false
					end
				end
			end
		end

		local function syncWaveEditorSliders()
			waveUiGuard = true
			local k = State.waveEditKey or "default"
			if togWaveProfEn and type(togWaveProfEn.Set) == "function" then
				local en = (k == "default") and true or (WaveBot.ensureWaveProfile(k).enabled == true)
				pcall(function() togWaveProfEn:Set(en) end)
			end
			for field, sl in pairs(waveSliders) do
				if sl and type(sl.Set) == "function" then
					pcall(function() sl:Set(readCurWaveVal(field)) end)
				end
			end
			waveUiGuard = false
		end

		FnUI.bindDropdown(secWave, { Title = T("opt_wave_profile"), Values = waveLbls },
			function() return lblForWaveKey(State.waveEditKey or "default") end,
			function(val)
				State.waveEditKey = keyForWaveLbl(val)
				syncWaveEditorSliders()
			end)

		togWaveProfEn = secWave:Toggle({
			Title = T("opt_wave_prof_en"),
			Value = true,
			Callback = function(v)
				if isUiSyncGuarded() or waveUiGuard then return end
				local k = State.waveEditKey or "default"
				if k ~= "default" then
					WaveBot.ensureWaveProfile(k).enabled = v == true
				end
			end,
		})

		for si = 1, 5 do
			local fld = "s" .. si
			waveSliders[fld] = secWave:Slider({
				Title = string.format(T("opt_wave_slot"), si),
				Step = 1,
				Value = { Min = 0, Max = 16, Default = readCurWaveVal(fld) },
				Callback = function(v)
					if isUiSyncGuarded() or waveUiGuard then return end
					local num = tonumber(v)
					if num then writeCurWaveVal(fld, num) end
				end,
			})
		end
		waveSliders.boss = secWave:Slider({
			Title = T("opt_wave_boss"),
			Step = 1,
			Value = { Min = 0, Max = 16, Default = readCurWaveVal("boss") },
			Callback = function(v)
				if isUiSyncGuarded() or waveUiGuard then return end
				local num = tonumber(v)
				if num then writeCurWaveVal("boss", num) end
			end,
		})
		FnUI.regSync(syncWaveEditorSliders)

		secWave:Button({
			Title = T("opt_wave_copy_def"),
			Icon = "copy",
			Callback = function()
				local k = State.waveEditKey or "default"
				if k == "default" then return end
				local p = WaveBot.ensureWaveProfile(k)
				p.enabled = true
				for i = 1, 5 do p["s" .. i] = tonumber(Config["waveSlot" .. i]) or 0 end
				p.boss = tonumber(Config.waveBossSlot) or 0
				syncWaveEditorSliders()
				notifyUser("Wave Setup", lblForWaveKey(k) .. " ← Default", "copy", 2.5)
			end,
		})
		secWave:Button({
			Title = T("opt_wave_reset_prof"),
			Icon = "rotate-ccw",
			Callback = function()
				local k = State.waveEditKey or "default"
				if k == "default" then
					for i = 1, 5 do Config["waveSlot" .. i] = 0 end
					Config.waveBossSlot = 0
				else
					local p = WaveBot.ensureWaveProfile(k)
					p.enabled = false
					p.s1, p.s2, p.s3, p.s4, p.s5, p.boss = 0, 0, 0, 0, 0, 0
				end
				syncWaveEditorSliders()
				notifyUser("Wave Setup", lblForWaveKey(k) .. " = 0", "rotate-ccw", 2.5)
			end,
		})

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
					notifyUser("Wave Plan", WaveBot.describeAllProfiles(), "list", 7)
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

		local secMerch = tabLobby:Section({ Title = T("sec_merchant"), Opened = true })
		local merchCatalog = MerchantBot.loadCatalog()
		local function getMerchSelectedArr()
			local out = {}
			local seenL = {}
			for k, v in pairs(Config.merchantWhitelist) do
				if v == true then
					local lbl = MerchantBot.idToLabel(k)
					if lbl and not seenL[lbl] then
						seenL[lbl] = true
						out[#out + 1] = lbl
					end
				end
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
					local raw = (v == true and type(k) == "string") and k or (type(v) == "string" and v or nil)
					if raw then
						local id = MerchantBot.labelToId(raw) or raw
						Config.merchantWhitelist[id] = true
					end
				end
			end
		end)
		FnUI.bindSlider(secMerch, T("opt_merch_mingold"), 250, 0, 50000, "merchantMinGold")
		secMerch:Button({
			Title = T("opt_merch_buy_now"),
			Icon = "shopping-bag",
			Callback = function()
				task.spawn(function()
					local cnt, summary = MerchantBot.buySelectedOffers()
					if cnt == -1 then
						notifyUser("Merchant", T("merch_empty"), "alert-triangle", 3)
					elseif cnt > 0 and summary ~= "" then
						notifyUser("Merchant", T("merch_bought") .. summary, "shopping-bag", 4)
						if Config.tgEnabled and Config.tgNotifyMerchant then
							TgBot.sendAsync(string.format(T("tg_merch_msg"), summary), false)
						end
						FarmStats.refreshAllAsync()
					else
						notifyUser("Merchant", T("merch_none"), "info", 3)
					end
				end)
			end,
		})
		FnUI.bindToggle(secMerch, T("opt_merch_auto"), "autoBuyMerchant", function(v)
			if v and MerchantBot.isMerchantAvailableNow() then
				runAutoMerchantPurchase(isInMatch())
			end
		end)

		local secAch = tabLobby:Section({ Title = T("sec_achiev"), Opened = true })
		FnUI.bindToggle(secAch, T("opt_auto_achiev_lobby"), "autoClaimAchievementsLobby", function(v)
			if v and isInLobby() then
				runAutoClaimAchievementsInLobby()
			end
		end)
	end

	-- 2B. CHRISTMAS GIFTS & SNOWBALLS
	local tabXmas = Window:Tab({ Title = T("tab_xmas"), Icon = "gift" })
	do
		XmasBot.scanActiveGifts()
		local secXtp = tabXmas:Section({ Title = T("sec_xmas_tp"), Opened = true })
		FnUI.bindDropdown(secXtp, { Title = T("opt_xmas_move"), Values = XmasBot.MOVE_MODES },
			function() return Config.xmasMoveMode or "Safe Fly (Tween)" end,
			function(val) Config.xmasMoveMode = tostring(val or "Safe Fly (Tween)") end)
		FnUI.bindSlider(secXtp, T("opt_xmas_speed"), 5, 20, 200, "xmasFlySpeed")

		local initGifts = {}
		for _, g in ipairs(XmasBot.activeGifts) do initGifts[#initGifts + 1] = g.label end
		if #initGifts == 0 then initGifts = { T("xmas_lbl_none") } end
		local selGiftLbl = initGifts[1]
		XmasBot.dropdownRef = secXtp:Dropdown({
			Title = T("opt_xmas_sel"),
			Values = initGifts,
			Value = selGiftLbl,
			Callback = function(v)
				if type(v) == "string" then
					selGiftLbl = v
					for _, g in ipairs(XmasBot.activeGifts) do
						if g.label == v then XmasBot.selectedGiftKey = g.key break end
					end
				end
			end,
		})
		secXtp:Button({ Title = T("btn_xmas_tp_near"), Icon = "navigation", Callback = function()
			if not isInLobby() then notifyUser("Christmas", T("tp_not_lobby"), "alert-triangle", 2.5) return end
			XmasBot.scanActiveGifts()
			if not XmasBot.nearestGift then notifyUser("Christmas", T("xmas_no_gifts"), "info", 2.0) return end
			task.spawn(XmasBot.moveToPosition, XmasBot.nearestGift.pos)
		end })
		secXtp:Button({ Title = T("btn_xmas_tp_sel"), Icon = "map-pin", Callback = function()
			if not isInLobby() then notifyUser("Christmas", T("tp_not_lobby"), "alert-triangle", 2.5) return end
			XmasBot.scanActiveGifts()
			local target = nil
			for _, g in ipairs(XmasBot.activeGifts) do
				if g.key == XmasBot.selectedGiftKey or g.label == selGiftLbl then target = g break end
			end
			if not target then target = XmasBot.nearestGift end
			if not target then notifyUser("Christmas", T("xmas_no_gifts"), "info", 2.0) return end
			task.spawn(XmasBot.moveToPosition, target.pos)
		end })
		secXtp:Button({ Title = T("btn_xmas_open_near"), Icon = "package-open", Callback = function()
			if not isInLobby() then notifyUser("Christmas", T("tp_not_lobby"), "alert-triangle", 2.5) return end
			XmasBot.scanActiveGifts()
			if not XmasBot.nearestGift then notifyUser("Christmas", T("xmas_no_gifts"), "info", 2.0) return end
			task.spawn(function()
				local ok, r1, _, gain = XmasBot.collectSingle(XmasBot.nearestGift, true)
				notifyUser("Christmas", string.format("ok=%s | +%d Snowballs | %s", tostring(ok), gain or 0, tostring(r1)), ok and "check" or "alert-triangle", 3.0)
			end)
		end })
		secXtp:Button({ Title = T("btn_xmas_collect_all"), Icon = "sparkles", Callback = function()
			if not isInLobby() then notifyUser("Christmas", T("tp_not_lobby"), "alert-triangle", 2.5) return end
			task.spawn(XmasBot.collectAllSync, true, false)
		end })
		secXtp:Button({ Title = T("btn_xmas_test_rem"), Icon = "radio", Callback = function()
			if not isInLobby() then notifyUser("Christmas", T("tp_not_lobby"), "alert-triangle", 2.5) return end
			XmasBot.scanActiveGifts()
			if not XmasBot.nearestGift then notifyUser("Christmas", T("xmas_no_gifts"), "info", 2.0) return end
			task.spawn(function()
				local ok, r1, _, gain = XmasBot.collectSingle(XmasBot.nearestGift, false)
				notifyUser("Remote Open Test", string.format("ok=%s | +%d Snowballs | %s", tostring(ok), gain or 0, tostring(r1)), "radio", 3.5)
			end)
		end })
		secXtp:Button({ Title = T("btn_xmas_refresh"), Icon = "refresh-cw", Callback = function()
			XmasBot.scanActiveGifts()
			XmasBot.refreshDropdown()
		end })

		local secXauto = tabXmas:Section({ Title = T("sec_xmas_auto"), Opened = true })
		FnUI.bindToggle(secXauto, T("opt_xmas_auto"), "xmasAutoCollect")
		FnUI.bindToggle(secXauto, T("opt_xmas_before_match"), "xmasCollectBeforeMatch")
		FnUI.bindToggle(secXauto, T("opt_xmas_inc_static"), "xmasAutoIncludeStatic")
		FnUI.bindToggle(secXauto, T("opt_xmas_return"), "xmasReturnAfter")
		FnUI.bindSlider(secXauto, T("opt_xmas_delay"), 0.05, 0.10, 2.00, "xmasOpenDelay")

		local secXesp = tabXmas:Section({ Title = T("sec_xmas_esp"), Opened = true })
		FnUI.bindToggle(secXesp, T("opt_xmas_esp_on"), "xmasEspEnabled", function() XmasBot.applyConfig() end)
		FnUI.bindDropdown(secXesp, { Title = T("opt_xmas_esp_style"), Values = XmasBot.ESP_STYLES },
			function() return Config.xmasEspStyle or "Highlight+Tag" end,
			function(val) Config.xmasEspStyle = tostring(val or "Highlight+Tag") end)
		FnUI.bindToggle(secXesp, T("opt_xmas_esp_dist"), "xmasEspShowDist")
		FnUI.bindToggle(secXesp, T("opt_xmas_esp_tracer"), "xmasEspTracer", function() XmasBot.syncTracerLoop() end)
		FnUI.bindDropdown(secXesp, { Title = T("opt_xmas_col_rand"), Values = XmasBot.COLOR_NAMES },
			function() return Config.xmasEspRandColor or "Gold" end,
			function(val) Config.xmasEspRandColor = tostring(val or "Gold") end)
		FnUI.bindDropdown(secXesp, { Title = T("opt_xmas_col_stat"), Values = XmasBot.COLOR_NAMES },
			function() return Config.xmasEspStatColor or "Cyan" end,
			function(val) Config.xmasEspStatColor = tostring(val or "Cyan") end)
		FnUI.bindToggle(secXesp, T("opt_xmas_show_open"), "xmasEspShowOpened")
		FnUI.bindToggle(secXesp, T("opt_xmas_hud_on"), "xmasHudEnabled", function() XmasBot.tick() end)
		FnUI.bindToggle(secXesp, T("opt_xmas_hud_lobby"), "xmasHudLobbyOnly", function() XmasBot.tick() end)
		FnUI.bindToggle(secXesp, T("opt_xmas_hud_compact"), "xmasHudCompact", function() XmasBot.applyHudCompact() end)
		secXesp:Button({ Title = T("btn_xmas_hud_reset"), Icon = "rotate-ccw", Callback = function()
			XmasBot.resetHudPosition()
		end })

		local secXinfo = tabXmas:Section({ Title = T("sec_xmas_info"), Opened = false })
		secXinfo:Paragraph({
			Title = "ChristmasGiftsInfo & SnowballsInfo",
			Desc = XmasBot.buildSummaryText(),
		})
		secXinfo:Button({ Title = T("btn_xmas_dump"), Icon = "download", Callback = function()
			XmasBot.runFullDump()
			notifyUser("Christmas Dump", T("xmas_dump_ok"), "check", 3.5)
		end })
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
				task.spawn(function()
					FarmStats.refreshAllSync()
					FarmStats.sendFinalSessionSummary(true)
					if ENV.__CsRtdCleanup then pcall(ENV.__CsRtdCleanup) end
				end)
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

	pcall(function() if isInLobby() then tabAutoFarm:Select() else tabCombat:Select() end end)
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
	pcall(XmasBot.cleanup)
	AutoFarm.hideStartupPrompt()
	if State.origBoundKeysObj and State.origBoundKeysObj.Parent and State.origBoundKeysVal ~= nil then
		pcall(function() State.origBoundKeysObj.Value = State.origBoundKeysVal end)
	end
	if State.ourUpgradeToastConn then pcall(function() State.ourUpgradeToastConn:Disconnect() end) State.ourUpgradeToastConn = nil end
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
	table.clear(State.unitSoulsMap)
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
			if Config.skipUpgradeCutscene then syncSkipUpgradeCutscene(true) end
			syncShiftLockGuard()
			if isInLobby() and Config.autoClaimAchievementsLobby then
				runAutoClaimAchievementsInLobby()
			end
			if Config.autoBuyMerchant and MerchantBot.isMerchantAvailableNow() then
				runAutoMerchantPurchase(isInMatch())
			end
			if Config.fullAutoFarm then
				if isInLobby() then
					if Config.tgEnabled and Config.tgNotifyMatch then
						TgBot.sendAsync(string.format(T("tg_lobby_loaded"),
							tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty), tonumber(Config.autoFarmPromptSec) or 12), false)
					end
					AutoFarm.showStartupPrompt()
				elseif isInMatch() then
					Config.waveSpawnerEnabled = true
					Config.skipVictoryAutoRetry = true
					syncWindUIFromConfig()
					if Config.tgEnabled and Config.tgNotifyMatch then
						TgBot.sendAsync(string.format(T("tg_match_active"),
							tostring(Config.autoFarmMap), tostring(Config.autoFarmDifficulty)), false)
					end
				end
			end
		end
	end)
end

print("[Reverse TD v3.17 | WindUI] Loaded into:", attachedParent and attachedParent:GetFullName() or "FAILED")
