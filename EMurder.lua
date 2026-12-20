local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

local env = (getgenv and getgenv()) or _G
if type(env.EMurderCleanup) == "function" then
	pcall(env.EMurderCleanup)
end
local old = playerGui:FindFirstChild("MiniHub_Hender")
if old then
	old:Destroy()
end

local alive = true
local connections = {}
local function hook(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(connections, conn)
	return conn
end

local master = false
local subs = {Players = true, Murder = true, Sheriff = true, Gun = true, Coins = true}
local expanded = {ESP = true, Roles = true}
local tMaster = false
local tSubs = {Players = true, Murder = true, Sheriff = true, Gun = true, Coins = true}
local tExpanded = {Tracers = true, Roles = true}
local spectating = false
local guns = {}
local coins = {}
local removeTracerLine = nil
local configured = {}
local roles = {}
local roleSeenAt = {}
local respawnTimes = {}
local espStarted = false

local BASE = Color3.fromRGB(100, 40, 180)
local BG = Color3.fromRGB(35, 20, 50)
local DARK = Color3.fromRGB(15, 5, 25)
local LIGHT = Color3.fromRGB(200, 150, 255)
local VIVID = Color3.fromRGB(150, 50, 255)

local gui = Instance.new("ScreenGui")
gui.Name = "MiniHub_Hender"
gui.ResetOnSpawn = false
gui.AutoLocalize = false

local function makePanel(name, xOffset)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.BackgroundColor3 = DARK
	panel.BackgroundTransparency = 0.3
	panel.BorderSizePixel = 0
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, xOffset, 1, -15)
	panel.Size = UDim2.new(0, 230, 0, 292)
	panel.Active = true
	panel.Draggable = true
	panel.Parent = gui
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = BASE
	panelStroke.Thickness = 1
	panelStroke.Transparency = 0.5
	panelStroke.Parent = panel
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 15)
	panelCorner.Parent = panel
	local panelLayout = Instance.new("UIListLayout")
	panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
	panelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	panelLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	panelLayout.Padding = UDim.new(0, 8)
	panelLayout.Parent = panel
	local panelPadding = Instance.new("UIPadding")
	panelPadding.PaddingLeft = UDim.new(0, 17)
	panelPadding.PaddingRight = UDim.new(0, 17)
	panelPadding.Parent = panel
	return panel
end

local frame = makePanel("MainFrame", -15)
local tracerFrame = makePanel("TracerFrame", -255)

local function toolRole(child)
	if not child:IsA("Tool") then
		return nil
	end
	local name = string.lower(child.Name)
	if string.find(name, "knife", 1, true) or string.find(name, "faca", 1, true) or string.find(name, "slasher", 1, true) or string.find(name, "dagger", 1, true) or string.find(name, "blade", 1, true) then
		return "Murder"
	end
	if string.find(name, "gun", 1, true) or string.find(name, "revolver", 1, true) or string.find(name, "pistol", 1, true) or name == "arma" then
		return "Sheriff"
	end
	return nil
end

local function scanTools(player)
	local found = nil
	local containers = {player.Character, player:FindFirstChild("Backpack")}
	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				local role = toolRole(child)
				if role == "Murder" then
					return role
				elseif role then
					found = role
				end
			end
		end
	end
	return found
end

local function setRole(player, role)
	for other, otherRole in pairs(roles) do
		if other ~= player and otherRole == role then
			roles[other] = nil
			roleSeenAt[other] = nil
		end
	end
	roles[player] = role
	roleSeenAt[player] = os.clock()
end

local function clearRole(player)
	roles[player] = nil
	roleSeenAt[player] = nil
end

local function isMurder(player)
	return roles[player] == "Murder"
end

local function isSheriff(player)
	return roles[player] == "Sheriff"
end

local function addESP(target, color, tagText)
	local highlight = target:FindFirstChild("MM2_ESP")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "MM2_ESP"
		highlight.Adornee = target
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.FillTransparency = 0.5
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Parent = target
	end
	highlight.FillColor = color
	if tagText and not target:FindFirstChild("GunTag_ESP") then
		local tag = Instance.new("BillboardGui")
		tag.Name = "GunTag_ESP"
		tag.Adornee = target
		tag.Size = UDim2.new(0, 80, 0, 25)
		tag.StudsOffset = Vector3.new(0, 2, 0)
		tag.AlwaysOnTop = true
		tag.AutoLocalize = false
		tag.Parent = target
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, 0, 1, 0)
		text.BackgroundTransparency = 1
		text.Text = tagText
		text.AutoLocalize = false
		text.TextColor3 = color
		text.TextStrokeTransparency = 0
		text.Font = Enum.Font.GothamBold
		text.TextSize = 13
		text.Parent = tag
	end
end

local function removeESP(target)
	if not target then
		return
	end
	local highlight = target:FindFirstChild("MM2_ESP")
	if highlight then
		highlight:Destroy()
	end
	local tag = target:FindFirstChild("GunTag_ESP")
	if tag then
		tag:Destroy()
	end
end

local function addCoinDot(target)
	local highlight = target:FindFirstChild("MM2_ESP")
	if highlight then
		highlight:Destroy()
	end
	if target:FindFirstChild("CoinDot_ESP") then
		return
	end
	local dot = Instance.new("BillboardGui")
	dot.Name = "CoinDot_ESP"
	dot.Adornee = target
	dot.Size = UDim2.new(0, 10, 0, 10)
	dot.AlwaysOnTop = true
	dot.AutoLocalize = false
	dot.Parent = target
	local circle = Instance.new("Frame")
	circle.Size = UDim2.new(1, 0, 1, 0)
	circle.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
	circle.BorderSizePixel = 0
	circle.Parent = dot
	local circleCorner = Instance.new("UICorner")
	circleCorner.CornerRadius = UDim.new(1, 0)
	circleCorner.Parent = circle
end

local function removeCoinDot(target)
	if not target then
		return
	end
	local dot = target:FindFirstChild("CoinDot_ESP")
	if dot then
		dot:Destroy()
	end
	local highlight = target:FindFirstChild("MM2_ESP")
	if highlight then
		highlight:Destroy()
	end
end

local function updatePlayer(player)
	if player == LocalPlayer or not player.Character then
		return
	end
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not master then
		removeESP(character)
		return
	end
	if isMurder(player) and subs.Murder then
		addESP(character, Color3.fromRGB(255, 0, 0), nil)
	elseif isSheriff(player) and subs.Sheriff then
		addESP(character, Color3.fromRGB(0, 120, 255), nil)
	elseif subs.Players then
		addESP(character, Color3.fromRGB(0, 255, 0), nil)
	else
		removeESP(character)
	end
end

local function updateGun(obj)
	if master and subs.Gun then
		addESP(obj, Color3.fromRGB(255, 230, 0), "Gun")
	else
		removeESP(obj)
	end
end

local function updateCoin(obj)
	if master and subs.Coins then
		addCoinDot(obj)
	else
		removeCoinDot(obj)
	end
end

local function refresh()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local scanned = scanTools(player)
			if scanned then
				if roles[player] ~= scanned then
					setRole(player, scanned)
				else
					roleSeenAt[player] = os.clock()
				end
			elseif roles[player] and os.clock() - (roleSeenAt[player] or 0) > 5 then
				clearRole(player)
			end
		end
		updatePlayer(player)
	end
	for obj in pairs(guns) do
		if obj.Parent then
			updateGun(obj)
		else
			guns[obj] = nil
		end
	end
	for obj in pairs(coins) do
		if obj.Parent then
			updateCoin(obj)
		else
			removeCoinDot(obj)
			if removeTracerLine then
				removeTracerLine(obj)
			end
			coins[obj] = nil
		end
	end
end

local function isDroppedGun(obj)
	if not obj:IsA("BasePart") and not obj:IsA("Model") and not obj:IsA("Tool") then
		return false
	end
	local name = string.lower(obj.Name)
	local dropped = string.find(name, "gundrop", 1, true) or string.find(name, "droppedgun", 1, true) or string.find(name, "gun_drop", 1, true) or string.find(name, "dropped_gun", 1, true)
	if not dropped and name ~= "gun" and name ~= "revolver" and name ~= "pistol" and name ~= "arma" then
		return false
	end
	if not dropped and obj.Parent ~= Workspace then
		return false
	end
	local ancestor = obj.Parent
	while ancestor and ancestor ~= Workspace do
		local ancestorName = string.lower(ancestor.Name)
		if string.find(ancestorName, "gundrop", 1, true) or string.find(ancestorName, "droppedgun", 1, true) then
			return false
		end
		if string.find(ancestorName, "lobby", 1, true) or string.find(ancestorName, "shop", 1, true) or string.find(ancestorName, "display", 1, true) or string.find(ancestorName, "showcase", 1, true) or string.find(ancestorName, "pedestal", 1, true) or string.find(ancestorName, "trade", 1, true) then
			return false
		end
		if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then
			return false
		end
		if ancestor:IsA("Backpack") then
			return false
		end
		ancestor = ancestor.Parent
	end
	return ancestor == Workspace
end

local function trackGun(obj)
	if guns[obj] or not isDroppedGun(obj) then
		return
	end
	guns[obj] = true
	updateGun(obj)
	hook(obj.AncestryChanged, function(_, parent)
		if not parent then
			guns[obj] = nil
		end
	end)
end


local function isCoin(obj)
	if not obj:IsA("BasePart") then
		return false
	end
	local name = string.lower(obj.Name)
	if name ~= "coin" and not string.find(name, "coin", 1, true) then
		return false
	end
	if name == "coins" then
		return false
	end
	if string.find(name, "coinbag", 1, true) or string.find(name, "coin_bag", 1, true) then
		return false
	end
	local ancestor = obj.Parent
	while ancestor and ancestor ~= Workspace do
		local ancestorName = string.lower(ancestor.Name)
		if string.find(ancestorName, "lobby", 1, true) or string.find(ancestorName, "shop", 1, true) or string.find(ancestorName, "display", 1, true) or string.find(ancestorName, "showcase", 1, true) or string.find(ancestorName, "pedestal", 1, true) or string.find(ancestorName, "trade", 1, true) then
			return false
		end
		if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then
			return false
		end
		if ancestor:IsA("Backpack") or ancestor:IsA("Tool") then
			return false
		end
		ancestor = ancestor.Parent
	end
	return ancestor == Workspace
end

local function trackCoin(obj)
	if coins[obj] or not isCoin(obj) then
		return
	end
	coins[obj] = true
	updateCoin(obj)
	hook(obj.AncestryChanged, function(_, parent)
		if not parent then
			removeCoinDot(obj)
			if removeTracerLine then
				removeTracerLine(obj)
			end
			coins[obj] = nil
		end
	end)
end

local scanningGuns = false
local function scanGuns()
	if scanningGuns then
		return
	end
	scanningGuns = true
	task.spawn(function()
		for _, name in ipairs({"GunDrop", "DroppedGun", "Gun", "Revolver"}) do
			local obj = Workspace:FindFirstChild(name, true)
			if obj then
				trackGun(obj)
			end
		end
		local checked = 0
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if not alive then
				break
			end
			trackGun(obj)
			trackCoin(obj)
			checked = checked + 1
			if checked >= 400 then
				checked = 0
				task.wait(0.03)
			end
		end
		scanningGuns = false
	end)
end

local function noteTool(player, child)
	local role = toolRole(child)
	if role then
		setRole(player, role)
		refresh()
	end
end

local function rescanRoles()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local scanned = scanTools(player)
			if scanned then
				setRole(player, scanned)
			end
		end
	end
	refresh()
end

local function noteRespawn()
	local now = os.clock()
	table.insert(respawnTimes, now)
	for i = #respawnTimes, 1, -1 do
		if now - respawnTimes[i] > 3 then
			table.remove(respawnTimes, i)
		end
	end
	if #respawnTimes >= 3 then
		respawnTimes = {}
		for player in pairs(roles) do
			clearRole(player)
		end
		task.delay(2, function()
			if alive then
				rescanRoles()
			end
		end)
		refresh()
	end
end

local function setupPlayer(player)
	if player == LocalPlayer or configured[player] then
		return
	end
	configured[player] = true
	local scanned = scanTools(player)
	if scanned then
		setRole(player, scanned)
	end
	local seenCharacter = false
	local function watch(container)
		if not container then
			return
		end
		for _, child in ipairs(container:GetChildren()) do
			local role = toolRole(child)
			if role then
				setRole(player, role)
			end
		end
		hook(container.ChildAdded, function(child)
			noteTool(player, child)
		end)
		hook(container.ChildRemoved, function(child)
			if toolRole(child) then
				task.delay(0.5, function()
					if not alive then
						return
					end
					local current = scanTools(player)
					if current then
						setRole(player, current)
					else
						clearRole(player)
					end
					refresh()
				end)
			end
		end)
	end
	local function onCharacter(character)
		if seenCharacter then
			clearRole(player)
			noteRespawn()
		end
		seenCharacter = true
		watch(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			hook(humanoid.Died, function()
				clearRole(player)
				refresh()
			end)
		end
		refresh()
	end
	if player.Character then
		onCharacter(player.Character)
	end
	hook(player.CharacterAdded, onCharacter)
	watch(player:FindFirstChild("Backpack"))
	hook(player.ChildAdded, function(child)
		if child.Name == "Backpack" then
			watch(child)
			refresh()
		end
	end)
end

local function startESP()
	if espStarted then
		return
	end
	espStarted = true
	scanGuns()
	task.spawn(function()
		local ticks = 0
		while alive and task.wait(1) do
			if master or tMaster then
				refresh()
				ticks = ticks + 1
				if ticks >= 5 then
					ticks = 0
					scanGuns()
				end
			end
		end
	end)
end

hook(Workspace.DescendantAdded, function(obj)
	trackGun(obj)
	trackCoin(obj)
end)
hook(Players.PlayerAdded, setupPlayer)
hook(Players.PlayerRemoving, function(player)
	clearRole(player)
	configured[player] = nil
end)
hook(LocalPlayer.CharacterAdded, function()
	noteRespawn()
end)
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end

local hideTracerLines
local function makeTree(panel, rootId, state)
	local rows = {}
	local function rowVisible(id)
		if id == rootId then
			return true
		end
		if not state.expanded[rootId] then
			return false
		end
		if id == "Murder" or id == "Sheriff" then
			return state.expanded.Roles
		end
		return true
	end
	local function paint()
		local visible = 0
		for id, row in pairs(rows) do
			local show = rowVisible(id)
			row.Row.Visible = show
			if show then
				visible = visible + 1
			end
			local locked = id ~= rootId and not state.master
			if row.Arrow then
				row.Arrow.Rotation = state.expanded[id] and 90 or 0
				row.Arrow.TextColor3 = locked and Color3.fromRGB(100, 95, 110) or LIGHT
			end
			if id == "Roles" then
				row.Label.TextColor3 = locked and Color3.fromRGB(100, 95, 110) or LIGHT
			else
				local on = id == rootId and state.master or state.subs[id]
				row.Label.TextColor3 = locked and Color3.fromRGB(100, 95, 110) or (on and Color3.new(1, 1, 1) or LIGHT)
				row.Switch.BackgroundColor3 = locked and Color3.fromRGB(35, 32, 40) or (on and VIVID or Color3.fromRGB(20, 10, 35))
				row.Knob.Position = on and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
				row.Knob.BackgroundColor3 = locked and Color3.fromRGB(100, 95, 110) or (on and Color3.new(1, 1, 1) or LIGHT)
			end
		end
		panel.Size = UDim2.new(0, 230, 0, visible * 46 + 16)
	end
	local function makeRow(id, order, indent, hasSwitch, hasArrow)
		local row = Instance.new("TextButton")
		row.Name = id .. "_Row"
		row.Size = UDim2.new(0, 196 - indent * 26, 0, 38)
		row.BackgroundColor3 = BG
		row.BorderSizePixel = 0
		row.Text = ""
		row.AutoLocalize = false
		row.AutoButtonColor = false
		row.LayoutOrder = order
		row.Parent = panel
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 8)
		rowCorner.Parent = row
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, hasSwitch and -72 or -40, 1, 0)
		label.Position = UDim2.new(0, hasArrow and 30 or 12, 0, 0)
		label.BackgroundTransparency = 1
		label.Text = id
		label.AutoLocalize = false
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row
		local entry = {Row = row, Label = label}
		if hasArrow then
			local arrow = Instance.new("TextButton")
			arrow.Name = id .. "_Arrow"
			arrow.Size = UDim2.new(0, 26, 0, 26)
			arrow.Position = UDim2.new(0, 2, 0.5, -13)
			arrow.BackgroundTransparency = 1
			arrow.BorderSizePixel = 0
			arrow.Text = ">"
			arrow.AutoLocalize = false
			arrow.Font = Enum.Font.GothamBold
			arrow.TextSize = 16
			arrow.AutoButtonColor = false
			arrow.Parent = row
			entry.Arrow = arrow
			hook(arrow.MouseButton1Click, function()
				state.expanded[id] = not state.expanded[id]
				paint()
			end)
		end
		if hasSwitch then
			local switch = Instance.new("Frame")
			switch.Size = UDim2.new(0, 46, 0, 24)
			switch.Position = UDim2.new(1, -56, 0.5, -12)
			switch.BorderSizePixel = 0
			switch.Parent = row
			local switchCorner = Instance.new("UICorner")
			switchCorner.CornerRadius = UDim.new(1, 0)
			switchCorner.Parent = switch
			local switchStroke = Instance.new("UIStroke")
			switchStroke.Color = BASE
			switchStroke.Thickness = 1
			switchStroke.Transparency = 0.3
			switchStroke.Parent = switch
			local knob = Instance.new("Frame")
			knob.Size = UDim2.new(0, 18, 0, 18)
			knob.BorderSizePixel = 0
			knob.Parent = switch
			local knobCorner = Instance.new("UICorner")
			knobCorner.CornerRadius = UDim.new(1, 0)
			knobCorner.Parent = knob
			entry.Switch = switch
			entry.Knob = knob
		end
		rows[id] = entry
		hook(row.MouseButton1Click, function()
			if id == "Roles" then
				state.expanded.Roles = not state.expanded.Roles
				paint()
				return
			end
			if id == rootId then
				state.master = not state.master
				state.onMaster(state.master)
			elseif state.master then
				state.subs[id] = not state.subs[id]
			else
				return
			end
			paint()
			refresh()
		end)
	end
	makeRow(rootId, 1, 0, true, true)
	makeRow("Players", 2, 1, true, false)
	makeRow("Roles", 3, 1, false, true)
	makeRow("Murder", 4, 2, true, false)
	makeRow("Sheriff", 5, 2, true, false)
	makeRow("Gun", 6, 1, true, false)
	makeRow("Coins", 7, 1, true, false)
	paint()
	return paint
end

local espState = {master = false, subs = subs, expanded = expanded}
espState.onMaster = function(on)
	master = on
	if on then
		startESP()
		scanGuns()
	end
end
makeTree(frame, "ESP", espState)

local tracerState = {master = false, subs = tSubs, expanded = tExpanded}
tracerState.onMaster = function(on)
	tMaster = on
	if on then
		startESP()
		scanGuns()
	else
		hideTracerLines()
	end
end
makeTree(tracerFrame, "Tracers", tracerState)

local tracerLines = {}
local useDrawing = false
if Drawing and Drawing.new then
	local ok, test = pcall(Drawing.new, "Line")
	if ok and test then
		useDrawing = true
		pcall(function()
			test:Remove()
		end)
	end
end

local function getTracerLine(key)
	local line = tracerLines[key]
	if line then
		return line
	end
	if useDrawing then
		local drawing = Drawing.new("Line")
		drawing.Thickness = 1
		drawing.Transparency = 1
		drawing.Visible = false
		line = {Drawing = drawing}
	else
		local frameLine = Instance.new("Frame")
		frameLine.Name = "TracerLine"
		frameLine.AnchorPoint = Vector2.new(0.5, 0.5)
		frameLine.BorderSizePixel = 0
		frameLine.Visible = false
		frameLine.ZIndex = 5
		frameLine.Parent = gui
		line = {Frame = frameLine}
	end
	tracerLines[key] = line
	return line
end

local function setTracerLine(line, from, to, color)
	if line.Drawing then
		line.Drawing.From = from
		line.Drawing.To = to
		line.Drawing.Color = color
		line.Drawing.Visible = true
	else
		local delta = to - from
		local length = delta.Magnitude
		line.Frame.Size = UDim2.new(0, length, 0, 1)
		line.Frame.Position = UDim2.new(0, (from.X + to.X) / 2, 0, (from.Y + to.Y) / 2)
		line.Frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		line.Frame.BackgroundColor3 = color
		line.Frame.Visible = true
	end
end

local function hideLine(line)
	if line.Drawing then
		line.Drawing.Visible = false
	else
		line.Frame.Visible = false
	end
end

hideTracerLines = function()
	for _, line in pairs(tracerLines) do
		hideLine(line)
	end
end

local function destroyTracerLines()
	for key, line in pairs(tracerLines) do
		if line.Drawing then
			pcall(function()
				line.Drawing:Remove()
			end)
		else
			line.Frame:Destroy()
		end
		tracerLines[key] = nil
	end
end

removeTracerLine = function(key)
	local line = tracerLines[key]
	if not line then
		return
	end
	if line.Drawing then
		pcall(function()
			line.Drawing:Remove()
		end)
	else
		line.Frame:Destroy()
	end
	tracerLines[key] = nil
end

local function targetPosition(obj)
	if not obj or not obj.Parent then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.Position
	end
	if obj:IsA("Model") then
		local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart
		if root then
			return root.Position
		end
		return obj:GetPivot().Position
	end
	if obj:IsA("Tool") then
		local handle = obj:FindFirstChild("Handle")
		if handle then
			return handle.Position
		end
	end
	return nil
end

hook(RunService.RenderStepped, function()
	if not alive or not tMaster then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		hideTracerLines()
		return
	end
	local viewport = camera.ViewportSize
	local origin = Vector2.new(viewport.X / 2, viewport.Y)
	local used = {}
	local function draw(key, position, color)
		if not position then
			return
		end
		local point, onScreen = camera:WorldToViewportPoint(position)
		if not onScreen or point.Z <= 0 then
			return
		end
		used[key] = true
		setTracerLine(getTracerLine(key), origin, Vector2.new(point.X, point.Y), color)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local color = nil
				if isMurder(player) and tSubs.Murder then
					color = Color3.fromRGB(255, 0, 0)
				elseif isSheriff(player) and tSubs.Sheriff then
					color = Color3.fromRGB(0, 120, 255)
				elseif tSubs.Players then
					color = Color3.fromRGB(0, 255, 0)
				end
				if color then
					draw(player, targetPosition(player.Character), color)
				end
			end
		end
	end
	if tSubs.Gun then
		for obj in pairs(guns) do
			draw(obj, targetPosition(obj), Color3.fromRGB(255, 230, 0))
		end
	end
	if tSubs.Coins then
		for obj in pairs(coins) do
			draw(obj, targetPosition(obj), Color3.fromRGB(255, 200, 0))
		end
	end
	for key, line in pairs(tracerLines) do
		if not used[key] then
			hideLine(line)
		end
	end
end)

local spectateBtn = nil
local function paintSpectate()
	if spectateBtn then
		spectateBtn.BackgroundColor3 = spectating and VIVID or BG
		spectateBtn.TextColor3 = spectating and Color3.new(1, 1, 1) or LIGHT
	end
end

local function stopSpectate()
	spectating = false
	paintSpectate()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and Workspace.CurrentCamera then
		Workspace.CurrentCamera.CameraSubject = humanoid
	end
	removeESP(character)
end

local function murderHumanoid()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character and isMurder(player) then
			return player.Character:FindFirstChildOfClass("Humanoid")
		end
	end
	return nil
end

local function toggleSpectate()
	if spectating then
		stopSpectate()
		return
	end
	local humanoid = murderHumanoid()
	if humanoid and Workspace.CurrentCamera then
		spectating = true
		paintSpectate()
		Workspace.CurrentCamera.CameraSubject = humanoid
		if LocalPlayer.Character then
			addESP(LocalPlayer.Character, Color3.fromRGB(255, 255, 0), nil)
		end
		task.spawn(function()
			while spectating and alive do
				task.wait(0.2)
				if not spectating then
					break
				end
				local target = murderHumanoid()
				local camera = Workspace.CurrentCamera
				if target and camera and camera.CameraSubject ~= target then
					camera.CameraSubject = target
				end
			end
		end)
	end
end

local isMobile = env.DevHubIsMobile
if isMobile == nil then
	isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
if isMobile then
	spectateBtn = Instance.new("TextButton")
	spectateBtn.Name = "SpectateButton"
	spectateBtn.Size = UDim2.new(0, 80, 0, 58)
	spectateBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	spectateBtn.Position = UDim2.new(1, -231, 1, -56)
	spectateBtn.BackgroundTransparency = 0.15
	spectateBtn.Font = Enum.Font.GothamBold
	spectateBtn.TextSize = 15
	spectateBtn.Text = "Spectate"
	spectateBtn.AutoLocalize = false
	spectateBtn.AutoButtonColor = false
	spectateBtn.Active = true
	spectateBtn.Draggable = true
	spectateBtn.Parent = gui
	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 12)
	btnCorner.Parent = spectateBtn
	local btnStroke = Instance.new("UIStroke")
	btnStroke.Color = BASE
	btnStroke.Thickness = 1.5
	btnStroke.Parent = spectateBtn
	paintSpectate()
	hook(spectateBtn.MouseButton1Click, toggleSpectate)
end

hook(UserInputService.InputBegan, function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.R then
		toggleSpectate()
	end
end)

gui.Parent = playerGui

env.EMurderCleanup = function()
	if not alive then
		return
	end
	alive = false
	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	if spectating then
		pcall(stopSpectate)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		removeESP(player.Character)
	end
	for obj in pairs(guns) do
		removeESP(obj)
	end
	for obj in pairs(coins) do
		removeCoinDot(obj)
	end
	destroyTracerLines()
	gui:Destroy()
end
