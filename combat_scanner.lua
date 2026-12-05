-- CS Scanner v3 (Pure ASCII, non-blocking, safe for all PC/Mobile executors)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")

local GUI_NAME = "CsScannerV3"
local lp = Players.LocalPlayer

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "CS Scanner v3",
		Text = "Loaded! Look at top-center.",
		Duration = 4,
	})
end)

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
		if ok and gui.Parent == p then
			return p:GetFullName()
		end
	end
	return "FAILED"
end

local function valToStr(v)
	local tv = type(v)
	if tv == "number" or tv == "boolean" or tv == "string" then
		return tostring(v)
	end
	return tv
end

local function fmtAttrs(inst)
	local ok, a = pcall(function() return inst:GetAttributes() end)
	if not ok or not a then return "" end
	local t = {}
	for k, v in pairs(a) do
		table.insert(t, tostring(k) .. "=" .. tostring(v))
	end
	return #t > 0 and (" {" .. table.concat(t, ", ") .. "}") or ""
end

local logs = {}
local conns = {}
local recording = false
local isCompact = false
local outBox = nil
local statusLbl = nil
local scroll = nil
local frame = nil
local modalBtn = nil

local function updateTextBox()
	if not outBox then return end
	local full = table.concat(logs, "\n")
	if #full > 15000 then
		outBox.Text = "...(trimmed top, full log in clipboard/file)...\n" .. string.sub(full, -14500)
	else
		outBox.Text = full
	end
end

local function log(line)
	table.insert(logs, line)
	if not recording or (#logs % 4 == 0) then
		updateTextBox()
	end
end

local function clearConns()
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(conns)
end

local function setCompact(compact)
	isCompact = compact == true
	if not frame or not scroll then return end
	if isCompact then
		frame.Size = UDim2.fromOffset(390, 68)
		frame.Position = UDim2.new(0.5, 0, 0, 48)
		scroll.Visible = false
		if modalBtn then modalBtn.Modal = false end
	else
		frame.Size = UDim2.fromOffset(440, 290)
		frame.Position = UDim2.new(0.5, 0, 0, 165)
		scroll.Visible = true
		if modalBtn then modalBtn.Modal = true end
	end
end

local function runStaticScan()
	log("=== 1. REMOTES (RS) ===")
	pcall(function()
		for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				log("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
			end
		end
	end)

	log("\n=== 2. SCRAP & LINEPROMPTS ===")
	pcall(function()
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
		else
			log("  (no scrap found right now)")
		end
	end)

	-- Require LinePrompts in separate thread so it can never block scan
	task.spawn(function()
		local mods = ReplicatedStorage:FindFirstChild("Modules")
		local lpMod = mods and mods:FindFirstChild("LinePrompts")
		if lpMod then
			local ok, t = pcall(require, lpMod)
			if ok and type(t) == "table" then
				local keys = {}
				for k, v in pairs(t) do
					table.insert(keys, tostring(k) .. "(" .. type(v) .. ")")
				end
				log("  LinePrompts: " .. table.concat(keys, ", "))
				updateTextBox()
			end
		end
	end)

	log("\n=== 3. PLAYERGUI (MOUSE / PARRY / STAMINA / PROMPT) ===")
	pcall(function()
		local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
		if pg then
			local uiCount = 0
			for _, d in ipairs(pg:GetDescendants()) do
				local ln = string.lower(d.Name)
				if ln:find("mouse") or ln:find("mmb") or ln:find("middle") or ln:find("parry")
					or ln:find("glory") or ln:find("qte") or ln:find("struggle")
					or ln:find("stam") or ln:find("prompt") or ln:find("block") then
					uiCount = uiCount + 1
					if uiCount <= 40 then
						local vis = d:IsA("GuiObject") and (" Vis=" .. tostring(d.Visible)) or ""
						log("  " .. d:GetFullName() .. " [" .. d.ClassName .. "]" .. vis)
					end
				end
			end
		end
	end)

	log("\n=== 4. WORKSPACE.CHARACTERS ===")
	pcall(function()
		local chars = Workspace:FindFirstChild("Characters")
		if chars then
			for _, ch in ipairs(chars:GetChildren()) do
				local isP = Players:GetPlayerFromCharacter(ch) and "PLAYER" or "NPC"
				log("  " .. ch.Name .. " [" .. ch.ClassName .. "] (" .. isP .. ")" .. fmtAttrs(ch))
			end
		end
	end)

	updateTextBox()

	-- Safe async GC scan (with yielding so it never freezes weak PCs)
	if getgc then
		task.spawn(function()
			local foundTbl = 0
			local gc = nil
			local okGc, resGc = pcall(getgc, true)
			if not okGc or type(resGc) ~= "table" then
				log("\n=== 5. GC SCAN: unavailable ===")
				updateTextBox()
				return
			end
			gc = resGc
			log("\n=== 5. STAMINA / JUMP / PARRY GC TABLES ===")
			for i, v in ipairs(gc) do
				if i % 2500 == 0 then task.wait() end
				if type(v) == "table" then
					local matched = false
					pcall(function()
						for k, val in pairs(v) do
							if type(k) == "string" then
								local lk = string.lower(k)
								if (lk:find("stam") or lk:find("jump") or lk:find("parry") or lk:find("glory"))
									and (type(val) == "number" or type(val) == "boolean" or type(val) == "function") then
									matched = true
									break
								end
							end
						end
					end)
					if matched then
						foundTbl = foundTbl + 1
						if foundTbl <= 25 then
							local keys = {}
							pcall(function()
								for kk, vv in pairs(v) do
									table.insert(keys, tostring(kk) .. "=" .. valToStr(vv))
									if #keys >= 8 then break end
								end
							end)
							log("  GC_TBL: {" .. table.concat(keys, ", ") .. "}")
						end
					end
				end
			end
			if foundTbl == 0 then
				log("  (no matching tables in getgc)")
			end
			updateTextBox()
		end)
	else
		log("\n=== 5. GC SCAN: getgc not supported ===")
		updateTextBox()
	end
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
	setCompact(true)
	if statusLbl then
		statusLbl.Text = "LIVE ON! Fight/Parry now, then press COPY LOG."
	end
	runStaticScan()
	log("\n=== LIVE RECORDING STARTED ===")

	local chars = Workspace:FindFirstChild("Characters")
	if chars then
		for _, ch in ipairs(chars:GetChildren()) do
			if ch:IsA("Model") and not Players:GetPlayerFromCharacter(ch) then
				hookModel(ch)
			end
		end
		table.insert(conns, chars.ChildAdded:Connect(function(ch)
			if not recording then return end
			log(string.format("[%.1f] SPAWN: %s [%s]%s", os.clock() % 1000, ch.Name, ch.ClassName, fmtAttrs(ch)))
			task.delay(0.2, function()
				if recording and ch.Parent and ch:IsA("Model") then
					hookModel(ch)
				end
			end)
		end))
	end

	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		local function watchVis(d)
			if d:IsA("ImageLabel") or d:IsA("TextLabel") or d:IsA("Frame") then
				table.insert(conns, d:GetPropertyChangedSignal("Visible"):Connect(function()
					if recording and d.Visible then
						local extra = ""
						if d:IsA("TextLabel") then
							extra = " txt=" .. string.sub(d.Text, 1, 40)
						elseif d:IsA("ImageLabel") then
							extra = " img=" .. d.Image
						end
						local ln = string.lower(d.Name)
						if d:IsA("ImageLabel") or ln:find("parry") or ln:find("qte") or ln:find("mmb")
							or ln:find("mouse") or ln:find("glory") or extra:find("Parried") then
							log(string.format("[%.1f] UI_VIS: %s%s", os.clock() % 1000, d:GetFullName(), extra))
						end
					end
				end))
			end
		end
		for _, d in ipairs(pg:GetDescendants()) do
			watchVis(d)
		end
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

-- === BUILD GUI FIRST (BEFORE ANY SCANNING) ===
local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 2147483647
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local parentPath = attachGui(sg)

frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(440, 290)
frame.AnchorPoint = Vector2.new(0.5, 0)
frame.Position = UDim2.new(0.5, 0, 0, 165)
frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = sg

local fCorner = Instance.new("UICorner")
fCorner.CornerRadius = UDim.new(0, 8)
fCorner.Parent = frame

local fStroke = Instance.new("UIStroke")
fStroke.Color = Color3.fromRGB(255, 255, 255)
fStroke.Thickness = 1.5
fStroke.Parent = frame

modalBtn = Instance.new("TextButton")
modalBtn.Size = UDim2.fromOffset(0, 0)
modalBtn.BackgroundTransparency = 1
modalBtn.Text = ""
modalBtn.Active = false
modalBtn.Modal = true
modalBtn.Parent = frame

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -16, 0, 30)
topBar.Position = UDim2.fromOffset(8, 8)
topBar.BackgroundTransparency = 1
topBar.Parent = frame

local function mkBtn(txt, x, w, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -4, 1, 0)
	b.Position = UDim2.new(x, 0, 0, 0)
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.Text = txt
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = topBar
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 5)
	c.Parent = b
	return b
end

local btnLive = mkBtn("START LIVE", 0, 0.27, Color3.fromRGB(40, 145, 75))
local btnCopy = mkBtn("COPY LOG", 0.28, 0.27, Color3.fromRGB(45, 110, 200))
local btnScan = mkBtn("SCAN NOW", 0.56, 0.22, Color3.fromRGB(65, 65, 80))
local btnMin = mkBtn("_", 0.79, 0.10, Color3.fromRGB(50, 50, 60))
local btnClose = mkBtn("X", 0.90, 0.10, Color3.fromRGB(155, 45, 45))

statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -16, 0, 18)
statusLbl.Position = UDim2.fromOffset(8, 42)
statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextColor3 = Color3.fromRGB(180, 225, 255)
statusLbl.Text = "Ready (" .. parentPath .. "). Press START LIVE or SCAN NOW."
statusLbl.Parent = frame

scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 1, -70)
scroll.Position = UDim2.fromOffset(8, 62)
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
outBox.Text = "Scanner loaded. Click SCAN NOW or START LIVE."
outBox.Parent = scroll

btnLive.MouseButton1Click:Connect(startLive)

btnScan.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	table.clear(logs)
	setCompact(false)
	statusLbl.Text = "Scanning..."
	task.spawn(function()
		runStaticScan()
		statusLbl.Text = "Scan done! Lines: " .. tostring(#logs) .. " (press COPY LOG)"
	end)
end)

btnMin.MouseButton1Click:Connect(function()
	setCompact(not isCompact)
end)

btnCopy.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	setCompact(false)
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
	statusLbl.Text = string.format("Lines: %d | Clip: %s | File: %s",
		#logs, copied and "OK" or "select text", saved and "OK" or "no")
end)

btnClose.MouseButton1Click:Connect(function()
	recording = false
	clearConns()
	sg:Destroy()
end)

-- Run initial safe scan slightly after UI renders
task.delay(0.3, function()
	if sg and sg.Parent and #logs == 0 then
		runStaticScan()
		statusLbl.Text = "Initial scan done! Lines: " .. tostring(#logs) .. ". Press START LIVE before fight."
	end
end)

print("[CS Scanner v3] Loaded into:", parentPath)
