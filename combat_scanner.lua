-- Combat & Night Entities Scanner
-- Запусти перед ночью или боем, нажми "Start Log", подержи бой / парирование 15-20 сек, потом нажми "Copy Log".

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local GUI_NAME = "CsCombatScanner"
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

local function log(line)
	table.insert(logs, string.format("[%.1fs] %s", os.clock() % 1000, line))
end

local function clearConns()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
end

local function dumpStatic()
	log("=== REMOTES IN REPLICATEDSTORAGE ===")
	for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			log("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
		end
	end

	log("=== CURRENT WORKSPACE.CHARACTERS ===")
	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, ch in ipairs(chars:GetChildren()) do
			local hum = ch:FindFirstChildOfClass("Humanoid")
			local hp = hum and string.format("HP=%d/%d", hum.Health, hum.MaxHealth) or "noHum"
			local isPlr = Players:GetPlayerFromCharacter(ch) and "PLAYER" or "NPC"
			log(string.format("  %s [%s] (%s, %s)%s", ch.Name, ch.ClassName, isPlr, hp, fmtAttrs(ch)))
		end
	else
		log("  (no Characters folder)")
	end

	log("=== CONFIGURATION VALUES ===")
	local cfg = ReplicatedStorage:FindFirstChild("Configuration")
	if cfg then
		for _, ch in ipairs(cfg:GetChildren()) do
			if ch:IsA("ValueBase") then
				log("  " .. ch.Name .. " [" .. ch.ClassName .. "] = " .. tostring(ch.Value))
			end
		end
	end
end

local function hookMonster(model)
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
			log(string.format("ANIM [%s] dist=%dm id=%s name=%s prio=%s", model.Name, dist, aid, aname, tostring(track.Priority)))
		end))
	end
	table.insert(conns, model.AttributeChanged:Connect(function(attr)
		if recording then
			log("ATTR [" .. model.Name .. "] " .. attr .. "=" .. tostring(model:GetAttribute(attr)))
		end
	end))
	table.insert(conns, model.DescendantAdded:Connect(function(d)
		if recording and d:IsA("Sound") then
			log("SOUND [" .. model.Name .. "] " .. d.Name .. " id=" .. tostring(d.SoundId))
		end
	end))
end

local function startRecording()
	clearConns()
	table.clear(logs)
	recording = true
	dumpStatic()
	log("=== LIVE RECORDING STARTED ===")

	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, ch in ipairs(chars:GetChildren()) do
			if ch:IsA("Model") and not Players:GetPlayerFromCharacter(ch) then
				hookMonster(ch)
			end
		end
		table.insert(conns, chars.ChildAdded:Connect(function(ch)
			if not recording then return end
			log("SPAWNED in Characters: " .. ch.Name .. " [" .. ch.ClassName .. "]" .. fmtAttrs(ch))
			task.delay(0.2, function()
				if recording and ch.Parent and ch:IsA("Model") then
					hookMonster(ch)
				end
			end)
		end))
	end

	if lp then
		local pg = lp:FindFirstChildOfClass("PlayerGui")
		if pg then
			table.insert(conns, pg.DescendantAdded:Connect(function(d)
				if not recording then return end
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					task.defer(function()
						if d.Parent and d.Text ~= "" then
							log("GUI_TEXT [" .. d:GetFullName() .. "] = " .. string.sub(d.Text, 1, 80))
						end
					end)
				elseif d:IsA("ImageLabel") and (string.lower(d.Name):find("parry") or string.lower(d.Name):find("mmb") or string.lower(d.Name):find("super") or string.lower(d.Name):find("finish")) then
					log("GUI_IMG [" .. d:GetFullName() .. "]")
				end
			end))
		end

		local myChar = lp.Character
		if myChar then
			table.insert(conns, myChar.AttributeChanged:Connect(function(attr)
				if recording then
					log("MY_CHAR_ATTR " .. attr .. "=" .. tostring(myChar:GetAttribute(attr)))
				end
			end))
			local hum = myChar:FindFirstChildOfClass("Humanoid")
			local anim = hum and hum:FindFirstChildOfClass("Animator")
			if anim then
				table.insert(conns, anim.AnimationPlayed:Connect(function(track)
					if not recording then return end
					local aid = track.Animation and track.Animation.AnimationId or "?"
					local aname = track.Animation and track.Animation.Name or track.Name
					if string.lower(aname):find("parry") or string.lower(aname):find("block") or string.lower(aname):find("super") or string.lower(aname):find("finish") or track.Priority == Enum.AnimationPriority.Action4 then
						log(string.format("MY_ANIM id=%s name=%s prio=%s", aid, aname, tostring(track.Priority)))
					end
				end))
			end
		end
	end
end

-- Окно сканера
local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999999
attachGui(sg)

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(320, 120)
frame.Position = UDim2.new(0.5, -160, 0, 20)
frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
frame.BorderSizePixel = 0
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", frame).Color = Color3.fromRGB(255, 255, 255)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -16, 0, 44)
statusLbl.Position = UDim2.fromOffset(8, 8)
statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.GothamMedium
statusLbl.TextSize = 12
statusLbl.TextWrapped = true
statusLbl.TextColor3 = Color3.fromRGB(230, 230, 230)
statusLbl.Text = "Нажми Start Log -> подержи бой/парирование -> нажми Copy Log"
statusLbl.Parent = frame

local function mkBtn(txt, x, w, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -6, 0, 34)
	b.Position = UDim2.new(x, 4, 1, -44)
	b.BackgroundColor3 = col
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Parent = frame
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local btnStart = mkBtn("Start Log", 0, 0.38, Color3.fromRGB(45, 140, 80))
local btnCopy = mkBtn("Copy Log", 0.39, 0.38, Color3.fromRGB(45, 110, 200))
local btnClose = mkBtn("X", 0.78, 0.21, Color3.fromRGB(150, 45, 45))

btnStart.MouseButton1Click:Connect(function()
	startRecording()
	statusLbl.Text = "Идёт запись! Сделай парирование / дождись спавна мобов, затем жми Copy Log."
end)

btnCopy.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	local res = table.concat(logs, "\n")
	local clip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if clip then
		pcall(clip, res)
		statusLbl.Text = "Скопировано! Строк: " .. tostring(#logs)
	else
		statusLbl.Text = "Буфер недоступен, смотри консоль (F9). Строк: " .. tostring(#logs)
	end
	print(res)
end)

btnClose.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	sg:Destroy()
end)
