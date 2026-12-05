-- Combat, Stamina & Scrap Scanner v2 (с окном текста прямо на экране — консоль не нужна!)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local GUI_NAME = "CsScannerV2"
local lp = Players.LocalPlayer

local function attachGui(gui)
	local targets = {}
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h then table.insert(targets, h) end
	end
	table.insert(targets, CoreGui)
	if lp then
		local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
		if pg then table.insert(targets, pg) end
	end
	for _, p in ipairs(targets) do
		local old = p:FindFirstChild(GUI_NAME)
		if old then pcall(function() old:Destroy() end) end
		local ok = pcall(function() gui.Parent = p end)
		if ok and gui.Parent == p then return end
	end
end

local function fmtAttrs(inst)
	local ok, a = pcall(function() return inst:GetAttributes() end)
	if not ok or not a then return "" end
	local t = {}
	for k, v in pairs(a) do table.insert(t, tostring(k) .. "=" .. tostring(v)) end
	return #t > 0 and (" {" .. table.concat(t, ", ") .. "}") or ""
end

local logs = {}
local conns = {}
local recording = false
local outBox = nil
local statusLbl = nil

local function updateTextBox()
	if not outBox then return end
	local full = table.concat(logs, "\n")
	if #full > 15000 then
		outBox.Text = "...(обрезано сверху, в буфере будет полностью)...\n" .. string.sub(full, -14500)
	else
		outBox.Text = full
	end
end

local function log(line)
	table.insert(logs, line)
	if #logs % 3 == 0 or not recording then
		updateTextBox()
	end
end

local function clearConns()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
end

local function runStaticScan()
	log("=== 1. REMOTES (RS) ===")
	for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			log("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
		end
	end

	log("\n=== 2. LINEPROMPTS & SCRAP TREE ===")
	local lpMod = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("LinePrompts")
	if lpMod then
		local ok, t = pcall(require, lpMod)
		if ok and type(t) == "table" then
			local keys = {}
			for k, v in pairs(t) do table.insert(keys, tostring(k) .. "(" .. type(v) .. ")") end
			log("  LinePrompts: " .. table.concat(keys, ", "))
		end
	end
	local map = Workspace:FindFirstChild("Map")
	local inter = map and map:FindFirstChild("Interactable")
	local scrap = inter and inter:FindFirstChild("Scrap")
	local firstScrap = scrap and scrap:GetChildren()[1]
	if firstScrap then
		log("  FirstScrap: " .. firstScrap.Name .. fmtAttrs(firstScrap))
		for _, d in ipairs(firstScrap:GetDescendants()) do
			local extra = d:IsA("ValueBase") and ("=" .. tostring(d.Value)) or ""
			log("    - " .. d.Name .. " [" .. d.ClassName .. "]" .. extra .. fmtAttrs(d))
		end
	end

	log("\n=== 3. STAMINA / CLIENT SCRIPT CHECK ===")
	if getgc then
		local foundTbl = 0
		pcall(function()
			for _, v in ipairs(getgc(true)) do
				if type(v) == "table" then
					for k, val in pairs(v) do
						if type(k) == "string" then
							local lk = string.lower(k)
							if (lk:find("stam") or lk:find("jump") or lk:find("parry") or lk:find("glory")) and (type(val) == "number" or type(val) == "boolean" or type(val) == "function") then
								foundTbl = foundTbl + 1
								if foundTbl <= 25 then
									local keys = {}
									for kk, vv in pairs(v) do
										table.insert(keys, tostring(kk) .. "=" .. (type(vv) == "number" or type(vv) == "boolean" or type(vv) == "string" and tostring(vv) or type(vv)))
										if #keys >= 8 then break end
									end
									log("  GC_TBL: {" .. table.concat(keys, ", ") .. "}")
								end
								break
							end
						end
					end
				end
			end
		end)
		if foundTbl == 0 then log("  (no stamina/jump tables in getgc)") end
	else
		log("  (getgc not available)")
	end

	log("\n=== 4. PLAYERGUI MOUSE / PARRY / STAMINA UI ===")
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		local uiCount = 0
		for _, d in ipairs(pg:GetDescendants()) do
			local ln = string.lower(d.Name)
			if ln:find("mouse") or ln:find("mmb") or ln:find("middle") or ln:find("parry") or ln:find("glory")
				or ln:find("qte") or ln:find("struggle") or ln:find("stam") or ln:find("prompt") then
				uiCount = uiCount + 1
				if uiCount <= 35 then
					local vis = d:IsA("GuiObject") and (" Vis=" .. tostring(d.Visible)) or ""
					log("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]" .. vis)
				end
			end
		end
	end

	log("\n=== 5. WORKSPACE.CHARACTERS ===")
	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, ch in ipairs(chars:GetChildren()) do
			local isP = Players:GetPlayerFromCharacter(ch) and "PLAYER" or "NPC"
			log("  " .. ch.Name .. " [" .. ch.ClassName .. "] (" .. isP .. ")" .. fmtAttrs(ch))
		end
	end
	updateTextBox()
end

local function hookModel(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local anim = hum and hum:FindFirstChildOfClass("Animator")
	if anim then
		table.insert(conns, anim.AnimationPlayed:Connect(function(track)
			if not recording then return end
			local pChar = lp and lp.Character
			local pRoot = pChar and pChar:FindFirstChild("HumanoidRootPart")
			local mRoot = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
			local dist = (pRoot and mRoot) and math.floor((pRoot.Position - mRoot.Position).Magnitude) or -1
			local aid = track.Animation and track.Animation.AnimationId or "?"
			local aname = track.Animation and track.Animation.Name or track.Name
			log(string.format("[%.1f] ANIM %s d=%dm id=%s name=%s p=%s", os.clock() % 1000, model.Name, dist, aid, aname, tostring(track.Priority)))
		end))
	end
end

local function startLive()
	clearConns()
	table.clear(logs)
	recording = true
	runStaticScan()
	log("\n=== LIVE LOG STARTED (бейся / парируй / жди мобов) ===")
	updateTextBox()

	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, ch in ipairs(chars:GetChildren()) do
			if ch:IsA("Model") and not Players:GetPlayerFromCharacter(ch) then hookModel(ch) end
		end
		table.insert(conns, chars.ChildAdded:Connect(function(ch)
			if not recording then return end
			log(string.format("[%.1f] SPAWN: %s [%s]%s", os.clock() % 1000, ch.Name, ch.ClassName, fmtAttrs(ch)))
			task.delay(0.2, function()
				if recording and ch.Parent and ch:IsA("Model") then hookModel(ch) end
			end)
		end))
	end

	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		local function watchVis(d)
			if d:IsA("ImageLabel") or d:IsA("TextLabel") or d:IsA("Frame") then
				table.insert(conns, d:GetPropertyChangedSignal("Visible"):Connect(function()
					if recording and d.Visible then
						local extra = d:IsA("TextLabel") and (" txt=" .. string.sub(d.Text, 1, 40)) or (d:IsA("ImageLabel") and (" img=" .. d.Image) or "")
						local ln = string.lower(d.Name)
						if d:IsA("ImageLabel") or ln:find("parry") or ln:find("qte") or ln:find("mmb") or ln:find("mouse") or ln:find("glory") or extra:find("Parried") then
							log(string.format("[%.1f] UI_VIS: %s%s", os.clock() % 1000, d:GetFullName(), extra))
						end
					end
				end))
			end
		end
		for _, d in ipairs(pg:GetDescendants()) do watchVis(d) end
		table.insert(conns, pg.DescendantAdded:Connect(function(d)
			if not recording then return end
			if d:IsA("TextLabel") then
				task.defer(function()
					if d.Parent and d.Text ~= "" then
						log(string.format("[%.1f] UI_ADD_TXT: %s = %s", os.clock() % 1000, d.Name, string.sub(d.Text, 1, 50)))
					end
				end)
			elseif d:IsA("ImageLabel") then
				log(string.format("[%.1f] UI_ADD_IMG: %s img=%s", os.clock() % 1000, d:GetFullName(), d.Image))
			end
			watchVis(d)
		end))
	end
end

-- GUI с видимым окном текста (чтобы можно было скопировать в любом случае)
local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999999
attachGui(sg)

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(420, 290)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
frame.BorderSizePixel = 0
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", frame).Color = Color3.fromRGB(255, 255, 255)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -16, 0, 32)
topBar.Position = UDim2.fromOffset(8, 8)
topBar.BackgroundTransparency = 1
topBar.Parent = frame

local function mkBtn(txt, x, w, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -4, 1, 0)
	b.Position = UDim2.new(x, 0, 0, 0)
	b.BackgroundColor3 = col
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = topBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local btnLive = mkBtn("Start Live", 0, 0.28, Color3.fromRGB(40, 140, 75))
local btnCopy = mkBtn("Copy + Save", 0.29, 0.32, Color3.fromRGB(45, 110, 200))
local btnScan = mkBtn("Static Scan", 0.62, 0.24, Color3.fromRGB(65, 65, 80))
local btnClose = mkBtn("X", 0.87, 0.13, Color3.fromRGB(150, 45, 45))

statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -16, 0, 18)
statusLbl.Position = UDim2.fromOffset(8, 44)
statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextColor3 = Color3.fromRGB(180, 220, 255)
statusLbl.Text = "Готово! Нажми Copy + Save или Start Live перед боем."
statusLbl.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 1, -72)
scroll.Position = UDim2.fromOffset(8, 64)
scroll.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
scroll.BorderSizePixel = 0
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 5
scroll.Parent = frame

outBox = Instance.new("TextBox")
outBox.Size = UDim2.new(1, -8, 0, 0)
outBox.Position = UDim2.fromOffset(4, 4)
outBox.AutomaticSize = Enum.AutomaticSize.Y
outBox.BackgroundTransparency = 1
outBox.TextColor3 = Color3.fromRGB(220, 220, 225)
outBox.Font = Enum.Font.Code
outBox.TextSize = 11
outBox.TextXAlignment = Enum.TextXAlignment.Left
outBox.TextYAlignment = Enum.TextYAlignment.Top
outBox.TextWrapped = true
outBox.MultiLine = true
outBox.ClearTextOnFocus = false
outBox.TextEditable = false
outBox.Parent = scroll

btnLive.MouseButton1Click:Connect(function()
	startLive()
	statusLbl.Text = "Идёт LIVE запись! Сделай парирование / дождись КМ -> жми Copy + Save."
end)

btnScan.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	table.clear(logs)
	runStaticScan()
	statusLbl.Text = "Скан обновлён! Строк: " .. tostring(#logs)
end)

btnCopy.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	updateTextBox()
	local full = table.concat(logs, "\n")
	local copied = false
	local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if clip then
		copied = pcall(clip, full)
	end
	local saved = false
	if writefile then
		saved = pcall(writefile, "cs_combat_log.txt", full)
	end
	statusLbl.Text = string.format("Строк: %d | Буфер: %s | Файл cs_combat_log.txt: %s",
		#logs, copied and "OK" or "выдели текст ниже", saved and "OK" or "нет")
end)

btnClose.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	sg:Destroy()
end)

-- Сразу делаем первичный скан при открытии
runStaticScan()
