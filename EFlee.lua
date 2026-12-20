local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local devHubGuiParent = pcall(function() return CoreGui.Name end) and CoreGui or playerGui

if getgenv and type(getgenv().EFleeCleanup) == "function" then
	pcall(getgenv().EFleeCleanup)
elseif type(_G.EFleeCleanup) == "function" then
	pcall(_G.EFleeCleanup)
end

local sessionAlive = true
local GlobalConnections = {}

local function hook(signal, callback)
	local conn = signal:Connect(callback)
	if conn then
		table.insert(GlobalConnections, conn)
	end
	return conn
end

for _, parent in ipairs({playerGui, devHubGuiParent}) do
	for _, gui in pairs(parent:GetChildren()) do
		if gui.Name == "MiniHub_Hender" then
			gui:Destroy()
		end
	end
end

local isMobileMode = false
if getgenv and getgenv().DevHubIsMobile ~= nil then
	isMobileMode = getgenv().DevHubIsMobile
elseif getgenv and getgenv().DevHubDeviceMode ~= nil then
	isMobileMode = (getgenv().DevHubDeviceMode == "Mobile")
else
	isMobileMode = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local PC_BASE_WIDTH = 1920
local PC_BASE_HEIGHT = 1080
local SCALE_MULTIPLIER = 1.15
local currentScale = 1
local floatingBtnZoom = (getgenv and getgenv().DevHubFloatingZoom) or 1

local registeredScales = {}
local floatingScales = {}

local function getScreenScale()
	local cam = Workspace.CurrentCamera
	if not cam then return 1 end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return 1 end
	local baseScale = math.min(vp.X / PC_BASE_WIDTH, vp.Y / PC_BASE_HEIGHT)
	return math.clamp(baseScale * SCALE_MULTIPLIER, 0.28, 1.35)
end

local function applyScale(uiElement, isFloatingBtn)
	local uiScale = uiElement:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	if isFloatingBtn then
		uiScale.Scale = currentScale * floatingBtnZoom
		floatingScales[uiScale] = true
	else
		uiScale.Scale = currentScale
	end
	uiScale.Parent = uiElement
	table.insert(registeredScales, uiScale)

	if getgenv then
		if getgenv().DevHubRegisteredScales and not table.find(getgenv().DevHubRegisteredScales, uiScale) then
			table.insert(getgenv().DevHubRegisteredScales, uiScale)
		end
		if isFloatingBtn and getgenv().DevHubFloatingScales then
			getgenv().DevHubFloatingScales[uiScale] = true
		end
	end

	return uiScale
end

local function updateAllScales()
	currentScale = getScreenScale()
	for i = #registeredScales, 1, -1 do
		local s = registeredScales[i]
		if s and s.Parent then
			if floatingScales[s] then
				s.Scale = currentScale * floatingBtnZoom
			else
				s.Scale = currentScale
			end
		else
			if s then floatingScales[s] = nil end
			table.remove(registeredScales, i)
		end
	end
end

currentScale = getScreenScale()
if Workspace.CurrentCamera then
	hook(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateAllScales)
end

local function hookPropGui(propGui)
	task.spawn(function()
		local propLabel = propGui:WaitForChild("PropLabel", 5)
		if not propLabel or not sessionAlive then return end

		local function readPropText()
			local pct = tonumber(string.match(propLabel.Text, "(%d+)"))
			if pct then
				floatingBtnZoom = math.clamp(pct / 100, 0.5, 2.5)
				if getgenv then
					getgenv().DevHubFloatingZoom = floatingBtnZoom
				end
				updateAllScales()
			end
		end

		readPropText()
		hook(propLabel:GetPropertyChangedSignal("Text"), readPropText)
	end)
end

local function detectExistingDevHubZoom(parent)
	local propGui = parent:FindFirstChild("PropBtnGui")
	if propGui then
		hookPropGui(propGui)
		return
	end
	for _, guiName in ipairs({"BoostGui", "NoclipBtnGui", "TPBtnGui"}) do
		local g = parent:FindFirstChild(guiName)
		local container = g and g:FindFirstChildOfClass("Frame")
		local s = container and container:FindFirstChildOfClass("UIScale")
		if s and currentScale > 0 then
			floatingBtnZoom = math.clamp(math.floor((s.Scale / currentScale) * 100 + 0.5) / 100, 0.5, 2.5)
			updateAllScales()
			break
		end
	end
end

detectExistingDevHubZoom(devHubGuiParent)
if devHubGuiParent ~= playerGui then
	detectExistingDevHubZoom(playerGui)
end

hook(devHubGuiParent.ChildAdded, function(child)
	if child.Name == "PropBtnGui" then
		hookPropGui(child)
	end
end)
if devHubGuiParent ~= playerGui then
	hook(playerGui.ChildAdded, function(child)
		if child.Name == "PropBtnGui" then
			hookPropGui(child)
		end
	end)
end

local masterESP = true
local subStates = {
	Players = true,
	Beast = true,
	Survivors = true,
	Computadores = true,
	Capsulas = true
}
local expandedESP = {ESP = true, Players = true}
local masterTracers = false
local tracerStates = {
	Players = true,
	Beast = true,
	Survivors = true,
	Computadores = true,
	Capsulas = true
}
local expandedTracers = {Tracers = true, Players = true}
local isSpectatingBeast = false
local trackedComputers = {}
local trackedPods = {}
local playersConfigurados = {}
local iniciarESPRef = nil

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MiniHub_Hender"
ScreenGui.ResetOnSpawn = false
ScreenGui.AutoLocalize = false
ScreenGui.Parent = devHubGuiParent

local BASE = Color3.fromRGB(100, 40, 180)
local BG = Color3.fromRGB(35, 20, 50)
local DARK = Color3.fromRGB(15, 5, 25)
local LIGHT = Color3.fromRGB(200, 150, 255)
local VIVID = Color3.fromRGB(150, 50, 255)

local function makePanel(name, xOffset)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Parent = ScreenGui
	panel.BackgroundColor3 = DARK
	panel.BackgroundTransparency = 0.3
	panel.BorderSizePixel = 0
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, math.floor(xOffset * currentScale), 1, math.floor(-15 * currentScale))
	panel.Size = UDim2.new(0, 230, 0, 292)
	panel.Active = true
	panel.Draggable = true
	applyScale(panel, false)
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

local MainFrame = makePanel("MainFrame", -15)
local TracerFrame = makePanel("TracerFrame", -255)

local function createESP(target, color)
	if not target then return end

	local highlight = target:FindFirstChild("FacilityESP")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "FacilityESP"
		highlight.Adornee = target
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.FillTransparency = 0.5
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Parent = target
	end

	highlight.FillColor = color
end

local function removeESP(target)
	if target and target:FindFirstChild("FacilityESP") then
		target.FacilityESP:Destroy()
	end
end

local function isPlayerBeast(player, character)
	if character and character:FindFirstChild("Hammer") then
		return true
	end
	if player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Hammer") then
		return true
	end
	local stats = player:FindFirstChild("TempPlayerStatsModule")
	if stats and stats:FindFirstChild("IsBeast") and stats.IsBeast.Value == true then
		return true
	end
	return false
end

local function isComputerDone(screen)
	return screen and (screen.Color.G > screen.Color.R and screen.Color.G > screen.Color.B)
end

local function getPercentColor(pct)
	local ratio = math.clamp(pct / 100, 0, 1)
	return Color3.fromHSV(ratio * 0.3333, 0.85, 1)
end

local function updateSinglePlayerESP(player)
	if player == LocalPlayer then return end
	local character = player.Character
	if not character then return end

	if not masterESP then
		removeESP(character)
	elseif isPlayerBeast(player, character) then
		if subStates.Beast then
			createESP(character, Color3.fromRGB(255, 0, 0))
		elseif subStates.Players and subStates.Survivors then
			createESP(character, Color3.fromRGB(0, 255, 0))
		else
			removeESP(character)
		end
	elseif subStates.Players and subStates.Survivors then
		createESP(character, Color3.fromRGB(0, 255, 0))
	else
		removeESP(character)
	end
end

local function updateSingleComputerESP(obj)
	if not obj or not obj.Parent then return end
	local screen = obj:FindFirstChild("Screen")
	if not screen then return end

	local data = trackedComputers[obj]
	local done = isComputerDone(screen)

	if data then
		if done then
			data.progress = 100
		elseif data.progress >= 100 then
			done = true
		end
	end

	local showESP = masterESP and subStates.Computadores and not done

	if showESP then
		createESP(obj, Color3.fromRGB(0, 120, 255))
		if data and data.billboard and data.label then
			local pct = math.clamp(data.progress or 0, 0, 100)
			local color = getPercentColor(pct)
			data.label.Text = tostring(pct) .. "%"
			data.label.TextColor3 = color
			data.billboard.Enabled = true
		end
	else
		removeESP(obj)
		if data and data.billboard then
			data.billboard.Enabled = false
		end
	end
end

local function updateSinglePodESP(obj)
	if not obj or not obj.Parent then return end

	if masterESP and subStates.Capsulas then
		createESP(obj, Color3.fromRGB(255, 255, 255))
	else
		removeESP(obj)
	end
end

local function refreshAllESP()
	for _, player in ipairs(Players:GetPlayers()) do
		updateSinglePlayerESP(player)
	end
	for obj, _ in pairs(trackedComputers) do
		if obj and obj.Parent then
			updateSingleComputerESP(obj)
		else
			trackedComputers[obj] = nil
		end
	end
	for obj, _ in pairs(trackedPods) do
		if obj and obj.Parent then
			updateSinglePodESP(obj)
		else
			trackedPods[obj] = nil
		end
	end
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
		if id == "Beast" or id == "Survivors" then
			return state.expanded.Players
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
			local on = id == rootId and state.master or state.subs[id]
			row.Label.TextColor3 = locked and Color3.fromRGB(100, 95, 110) or (on and Color3.new(1, 1, 1) or LIGHT)
			row.Switch.BackgroundColor3 = locked and Color3.fromRGB(35, 32, 40) or (on and VIVID or Color3.fromRGB(20, 10, 35))
			row.Knob.Position = on and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
			row.Knob.BackgroundColor3 = locked and Color3.fromRGB(100, 95, 110) or (on and Color3.new(1, 1, 1) or LIGHT)
		end
		panel.Size = UDim2.new(0, 230, 0, visible * 46 + 16)
	end
	local function makeRow(id, labelText, order, indent, hasArrow)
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
		label.Size = UDim2.new(1, -72, 1, 0)
		label.Position = UDim2.new(0, hasArrow and 30 or 12, 0, 0)
		label.BackgroundTransparency = 1
		label.Text = labelText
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
		rows[id] = entry
		hook(row.MouseButton1Click, function()
			if id == rootId then
				state.master = not state.master
				state.onMaster(state.master)
			elseif state.master then
				state.subs[id] = not state.subs[id]
			else
				return
			end
			paint()
			refreshAllESP()
		end)
	end
	makeRow(rootId, rootId, 1, 0, true)
	makeRow("Players", "Players", 2, 1, true)
	makeRow("Beast", "Beast", 3, 2, false)
	makeRow("Survivors", "Survivors", 4, 2, false)
	makeRow("Computadores", "Computadores", 5, 1, false)
	makeRow("Capsulas", "Cápsulas", 6, 1, false)
	paint()
	return paint
end

local espState = {master = masterESP, subs = subStates, expanded = expandedESP}
espState.onMaster = function(on)
	masterESP = on
	if on and iniciarESPRef then iniciarESPRef() end
end
makeTree(MainFrame, "ESP", espState)

local tracerState = {master = masterTracers, subs = tracerStates, expanded = expandedTracers}
tracerState.onMaster = function(on)
	masterTracers = on
	if on then
		if iniciarESPRef then iniciarESPRef() end
	elseif hideTracerLines then
		hideTracerLines()
	end
end
makeTree(TracerFrame, "Tracers", tracerState)

local function getBeastCharacter()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character and isPlayerBeast(player, player.Character) then
			return player.Character
		end
	end
	return nil
end

local btnToggleSpectate = nil

local function updateSpectateBtnVisual()
	if not btnToggleSpectate then return end
	if isSpectatingBeast then
		btnToggleSpectate.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
		btnToggleSpectate.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		btnToggleSpectate.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
		btnToggleSpectate.TextColor3 = Color3.fromRGB(200, 150, 255)
	end
end

local function styleFloatingButton(btn, text)
	btn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	btn.BackgroundTransparency = 0.15
	btn.TextColor3 = Color3.fromRGB(200, 150, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.Text = text
	btn.AutoLocalize = false
	btn.AutoButtonColor = false

	local corner = Instance.new("UICorner", btn)
	corner.CornerRadius = UDim.new(0, 12)

	local stroke = Instance.new("UIStroke", btn)
	stroke.Color = Color3.fromRGB(100, 40, 180)
	stroke.Thickness = 1.5
end

local function attachSharedDrag(containerFrame, buttonList, onClickCallbacks)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false
	local connections = {}

	for idx, btn in ipairs(buttonList) do
		local c1 = hook(btn.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragInput = input
				dragStart = input.Position
				startPos = containerFrame.Position
				moved = false
			end
		end)

		local c2 = hook(btn.InputEnded, function(input)
			if input == dragInput then
				dragging = false
				if not moved and onClickCallbacks[idx] then
					onClickCallbacks[idx]()
				end
				dragInput = nil
			end
		end)

		table.insert(connections, c1)
		table.insert(connections, c2)
	end

	local c3 = hook(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 8 then
				moved = true
			end
			if moved then
				containerFrame.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)
	table.insert(connections, c3)

	return connections
end

local function stopSpectating()
	isSpectatingBeast = false
	updateSpectateBtnVisual()
	local myChar = LocalPlayer.Character
	if myChar then
		local myHum = myChar:FindFirstChildOfClass("Humanoid")
		if myHum then
			Workspace.CurrentCamera.CameraSubject = myHum
		end
		removeESP(myChar)
	end
end

local function toggleSpectateBeast()
	if isSpectatingBeast then
		stopSpectating()
	else
		local beastChar = getBeastCharacter()
		local beastHum = beastChar and beastChar:FindFirstChildOfClass("Humanoid")

		if beastHum then
			isSpectatingBeast = true
			updateSpectateBtnVisual()
			Workspace.CurrentCamera.CameraSubject = beastHum

			if LocalPlayer.Character then
				createESP(LocalPlayer.Character, Color3.fromRGB(255, 255, 0))
			end
		end
	end
end

if isMobileMode then
	local spectateContainer = Instance.new("Frame")
	spectateContainer.Name = "SpectateContainer"
	spectateContainer.Size = UDim2.new(0, 80, 0, 58)
	spectateContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	spectateContainer.Position = UDim2.new(1, math.floor(-526 * currentScale), 1, math.floor(-56 * currentScale))
	spectateContainer.BackgroundTransparency = 1
	spectateContainer.Parent = ScreenGui
	applyScale(spectateContainer, true)

	btnToggleSpectate = Instance.new("TextButton")
	btnToggleSpectate.Name = "SpectateButton"
	btnToggleSpectate.Size = UDim2.new(1, 0, 1, 0)
	btnToggleSpectate.Parent = spectateContainer
	styleFloatingButton(btnToggleSpectate, "Spectate")
	btnToggleSpectate.TextSize = 15

	attachSharedDrag(spectateContainer, {btnToggleSpectate}, {toggleSpectateBeast})
end

hook(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.R then
		toggleSpectateBeast()
	end
end)

local function getNearestComputer(position)
	local nearestComp = nil
	local shortestDist = 9

	for comp, _ in pairs(trackedComputers) do
		if comp and comp.Parent then
			local screen = comp:FindFirstChild("Screen")
			if screen and not isComputerDone(screen) then
				local dist = (screen.Position - position).Magnitude
				if dist < shortestDist then
					shortestDist = dist
					nearestComp = comp
				end
			end
		else
			trackedComputers[comp] = nil
		end
	end

	return nearestComp
end

local function setupPlayerESP(player)
	if playersConfigurados[player] then return end
	playersConfigurados[player] = true
	local function updateRole()
		if player == LocalPlayer then return end
		local character = player.Character
		if not character then return end

		if not isPlayerBeast(player, character) then
			if isSpectatingBeast and Workspace.CurrentCamera.CameraSubject and Workspace.CurrentCamera.CameraSubject:IsDescendantOf(character) then
				stopSpectating()
			end
		end

		updateSinglePlayerESP(player)
	end

	if player ~= LocalPlayer then
		local function onCharacterAdded(character)
			task.wait(0.5)
			if not sessionAlive then return end
			updateRole()

			hook(character.ChildAdded, function(child)
				if child.Name == "Hammer" then
					updateRole()
				end
			end)

			hook(character.ChildRemoved, function(child)
				if child.Name == "Hammer" then
					updateRole()
				end
			end)
		end

		if player.Character then
			task.spawn(onCharacterAdded, player.Character)
		end
		hook(player.CharacterAdded, onCharacterAdded)
	end

	local function hookStats(stats)
		if player ~= LocalPlayer then
			task.spawn(function()
				local isBeastVal = stats:WaitForChild("IsBeast", 5)
				if isBeastVal and sessionAlive then
					hook(isBeastVal:GetPropertyChangedSignal("Value"), updateRole)
				end
			end)
		end

		task.spawn(function()
			local actionProgress = stats:WaitForChild("ActionProgress", 5)
			if not actionProgress or not sessionAlive then return end

			local lastActionUpdate = 0
			local actionUpdatePending = false

			local function applyActionProgress()
				local val = actionProgress.Value
				if val <= 0.001 then return end

				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if not hrp then return end

				local comp = getNearestComputer(hrp.Position)
				local data = comp and trackedComputers[comp]
				if data then
					local newPct = math.clamp(math.floor(val * 100 + 0.5), 0, 100)
					if newPct > data.progress then
						data.progress = newPct
						updateSingleComputerESP(comp)
					end
				end
			end

			hook(actionProgress:GetPropertyChangedSignal("Value"), function()
				local now = os.clock()
				local elapsed = now - lastActionUpdate
				if elapsed >= 0.25 then
					lastActionUpdate = now
					applyActionProgress()
				elseif not actionUpdatePending then
					actionUpdatePending = true
					task.spawn(function()
						task.wait(0.25 - elapsed)
						actionUpdatePending = false
						if sessionAlive then
							lastActionUpdate = os.clock()
							applyActionProgress()
						end
					end)
				end
			end)
		end)
	end

	local existingStats = player:FindFirstChild("TempPlayerStatsModule")
	if existingStats then
		task.spawn(hookStats, existingStats)
	end
	hook(player.ChildAdded, function(child)
		if child.Name == "TempPlayerStatsModule" then
			hookStats(child)
		end
	end)
end

local function setupObjectESP(obj)
	if not obj:IsA("Model") then return end

	if obj.Name == "ComputerTable" then
		if trackedComputers[obj] then return end
		local screen = obj:WaitForChild("Screen", 5)
		if not screen or not sessionAlive then return end

		local oldGui = screen:FindFirstChild("FacilityPCPercent")
		if oldGui then oldGui:Destroy() end

		local bb = Instance.new("BillboardGui")
		bb.Name = "FacilityPCPercent"
		bb.Adornee = screen
		bb.Size = UDim2.new(0, 110, 0, 22)
		bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.AlwaysOnTop = true
		bb.AutoLocalize = false
		bb.Parent = screen

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.AutoLocalize = false
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 15
		lbl.TextStrokeColor3 = Color3.fromRGB(15, 5, 25)
		lbl.TextStrokeTransparency = 0
		lbl.Parent = bb

		trackedComputers[obj] = {
			progress = isComputerDone(screen) and 100 or 0,
			billboard = bb,
			label = lbl
		}

		updateSingleComputerESP(obj)

		hook(screen:GetPropertyChangedSignal("Color"), function()
			updateSingleComputerESP(obj)
		end)

	elseif obj.Name == "FreezePod" then
		if trackedPods[obj] then return end
		trackedPods[obj] = true
		updateSinglePodESP(obj)
	end
end

local espInicializado = false
local iniciarESP = nil

iniciarESP = function()
	if espInicializado or not sessionAlive then return end
	espInicializado = true
	hook(Players.PlayerAdded, setupPlayerESP)
	hook(Workspace.DescendantAdded, function(obj)
		if (obj.Name == "ComputerTable" or obj.Name == "FreezePod") and obj:IsA("Model") then
			task.spawn(function()
				task.wait(0.5)
				if sessionAlive then
					setupObjectESP(obj)
				end
			end)
		end
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayerESP(player)
	end
	task.spawn(function()
		local descendants = Workspace:GetDescendants()
		local checked = 0
		for _, obj in ipairs(descendants) do
			if not sessionAlive then return end
			if (obj.Name == "ComputerTable" or obj.Name == "FreezePod") and obj:IsA("Model") then
				task.spawn(setupObjectESP, obj)
			end
			checked = checked + 1
			if checked >= 400 then
				checked = 0
				task.wait(0.03)
			end
		end
	end)
end

iniciarESPRef = iniciarESP

task.spawn(function()
	task.wait(2.5)
	if sessionAlive and (masterESP or masterTracers) then
		iniciarESP()
	end
end)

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
		frameLine.Parent = ScreenGui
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
	return nil
end

hook(RunService.RenderStepped, function()
	if not sessionAlive or not masterTracers then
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
				if isPlayerBeast(player, player.Character) then
					if tracerStates.Beast then
						color = Color3.fromRGB(255, 0, 0)
					elseif tracerStates.Players and tracerStates.Survivors then
						color = Color3.fromRGB(0, 255, 0)
					end
				elseif tracerStates.Players and tracerStates.Survivors then
					color = Color3.fromRGB(0, 255, 0)
				end
				if color then
					draw(player, targetPosition(player.Character), color)
				end
			end
		end
	end
	if tracerStates.Computadores then
		for obj, data in pairs(trackedComputers) do
			local screen = obj and obj.Parent and obj:FindFirstChild("Screen")
			if screen and not isComputerDone(screen) and not (data and data.progress and data.progress >= 100) then
				draw(obj, targetPosition(obj), Color3.fromRGB(0, 120, 255))
			end
		end
	end
	if tracerStates.Capsulas then
		for obj in pairs(trackedPods) do
			draw(obj, targetPosition(obj), Color3.fromRGB(255, 255, 255))
		end
	end
	for key, line in pairs(tracerLines) do
		if not used[key] then
			hideLine(line)
		end
	end
end)

local function cleanupAll()
	if not sessionAlive then return end
	sessionAlive = false

	for i = #GlobalConnections, 1, -1 do
		local conn = GlobalConnections[i]
		if conn then
			pcall(function() conn:Disconnect() end)
		end
		GlobalConnections[i] = nil
	end

	if isSpectatingBeast then
		pcall(stopSpectating)
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			removeESP(player.Character)
		end
	end
	for obj, data in pairs(trackedComputers) do
		removeESP(obj)
		if data and data.billboard then
			data.billboard:Destroy()
		end
		trackedComputers[obj] = nil
	end
	for obj, _ in pairs(trackedPods) do
		removeESP(obj)
		trackedPods[obj] = nil
	end

	if getgenv then
		local globalScales = getgenv().DevHubRegisteredScales
		if globalScales then
			for _, s in ipairs(registeredScales) do
				local idx = table.find(globalScales, s)
				if idx then
					table.remove(globalScales, idx)
				end
			end
		end
		local globalFloating = getgenv().DevHubFloatingScales
		if globalFloating then
			for s, _ in pairs(floatingScales) do
				globalFloating[s] = nil
			end
		end
	end

	destroyTracerLines()

	if ScreenGui then
		ScreenGui:Destroy()
	end
end

if getgenv then
	getgenv().EFleeCleanup = cleanupAll
end
_G.EFleeCleanup = cleanupAll
