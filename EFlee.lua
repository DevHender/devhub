local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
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
	Computadores = true,
	Capsulas = true
}

local PC_TOTAL_SECONDS = 70
local isSpectatingBeast = false
local trackedComputers = {}
local trackedPods = {}
local toggleUIElements = {}
local carregando = true
local botoesCarregamento = {}
local playersConfigurados = {}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MiniHub_Hender"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = devHubGuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
MainFrame.BackgroundTransparency = 0.3
MainFrame.BorderSizePixel = 0
MainFrame.AnchorPoint = Vector2.new(1, 1)
MainFrame.Position = UDim2.new(1, math.floor(-15 * currentScale), 1, math.floor(-15 * currentScale))
MainFrame.Size = UDim2.new(0, 230, 0, 236)
MainFrame.Active = true
MainFrame.Draggable = true
applyScale(MainFrame, false)

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(100, 40, 180)
UIStroke.Thickness = 1
UIStroke.Transparency = 0.5
UIStroke.Parent = MainFrame

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 15)
UICorner.Parent = MainFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = MainFrame
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
UIListLayout.Padding = UDim.new(0, 12)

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

local function formatRemainingTime(pct)
	local remaining = math.max(0, math.floor(((100 - pct) / 100) * PC_TOTAL_SECONDS + 0.5))
	local mins = math.floor(remaining / 60)
	local secs = remaining % 60
	if mins > 0 then
		if secs > 0 then
			return string.format("aprox. %dm %ds", mins, secs)
		else
			return string.format("aprox. %dm", mins)
		end
	else
		return string.format("aprox. %ds", secs)
	end
end

local function updateSinglePlayerESP(player)
	if player == LocalPlayer then return end
	local character = player.Character
	if not character then return end

	if masterESP and subStates.Players then
		if isPlayerBeast(player, character) then
			createESP(character, Color3.fromRGB(255, 0, 0))
		else
			createESP(character, Color3.fromRGB(0, 255, 0))
		end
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
		if data and data.billboard and data.label and data.timeLabel then
			local pct = math.clamp(data.progress or 0, 0, 100)
			local color = getPercentColor(pct)
			data.label.Text = tostring(pct) .. "%"
			data.label.TextColor3 = color
			data.timeLabel.Text = formatRemainingTime(pct)
			data.timeLabel.TextColor3 = color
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

local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function updateToggleVisuals()
	for id, ui in pairs(toggleUIElements) do
		local isMaster = (id == "ESP")
		local isLocked = carregando or ((not isMaster) and (not masterESP))
		local savedState = isMaster and masterESP or subStates[id]

		local targetKnobPos = savedState and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)

		if isLocked then
			TweenService:Create(ui.Row, tweenInfo, {BackgroundColor3 = Color3.fromRGB(25, 22, 30)}):Play()
			TweenService:Create(ui.Label, tweenInfo, {TextColor3 = Color3.fromRGB(100, 95, 110)}):Play()
			TweenService:Create(ui.SwitchBg, tweenInfo, {
				BackgroundColor3 = savedState and Color3.fromRGB(65, 60, 75) or Color3.fromRGB(35, 32, 40)
			}):Play()
			TweenService:Create(ui.SwitchStroke, tweenInfo, {Color = Color3.fromRGB(75, 70, 85)}):Play()
			TweenService:Create(ui.Knob, tweenInfo, {
				Position = targetKnobPos,
				BackgroundColor3 = savedState and Color3.fromRGB(155, 150, 165) or Color3.fromRGB(100, 95, 110)
			}):Play()
		elseif savedState then
			TweenService:Create(ui.Row, tweenInfo, {BackgroundColor3 = Color3.fromRGB(35, 20, 50)}):Play()
			TweenService:Create(ui.Label, tweenInfo, {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
			TweenService:Create(ui.SwitchBg, tweenInfo, {BackgroundColor3 = Color3.fromRGB(150, 50, 255)}):Play()
			TweenService:Create(ui.SwitchStroke, tweenInfo, {Color = Color3.fromRGB(180, 110, 255)}):Play()
			TweenService:Create(ui.Knob, tweenInfo, {
				Position = targetKnobPos,
				BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			}):Play()
		else
			TweenService:Create(ui.Row, tweenInfo, {BackgroundColor3 = Color3.fromRGB(35, 20, 50)}):Play()
			TweenService:Create(ui.Label, tweenInfo, {TextColor3 = Color3.fromRGB(200, 150, 255)}):Play()
			TweenService:Create(ui.SwitchBg, tweenInfo, {BackgroundColor3 = Color3.fromRGB(20, 10, 35)}):Play()
			TweenService:Create(ui.SwitchStroke, tweenInfo, {Color = Color3.fromRGB(100, 40, 180)}):Play()
			TweenService:Create(ui.Knob, tweenInfo, {
				Position = targetKnobPos,
				BackgroundColor3 = Color3.fromRGB(200, 150, 255)
			}):Play()
		end
	end
end

local function createSwitchRow(id, labelText, order)
	local Row = Instance.new("TextButton")
	Row.Name = id .. "_Row"
	Row.Size = UDim2.new(0, 196, 0, 42)
	Row.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	Row.BorderSizePixel = 0
	Row.Text = ""
	Row.AutoButtonColor = false
	Row.Active = false
	table.insert(botoesCarregamento, Row)
	Row.LayoutOrder = order
	Row.Parent = MainFrame

	local RowCorner = Instance.new("UICorner")
	RowCorner.CornerRadius = UDim.new(0, 8)
	RowCorner.Parent = Row

	local Label = Instance.new("TextLabel")
	Label.Size = UDim2.new(1, -70, 1, 0)
	Label.Position = UDim2.new(0, 12, 0, 0)
	Label.BackgroundTransparency = 1
	Label.Text = labelText
	Label.TextColor3 = Color3.fromRGB(255, 255, 255)
	Label.Font = Enum.Font.GothamBold
	Label.TextSize = 14
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Row

	local SwitchBg = Instance.new("Frame")
	SwitchBg.Size = UDim2.new(0, 46, 0, 24)
	SwitchBg.Position = UDim2.new(1, -56, 0.5, -12)
	SwitchBg.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
	SwitchBg.BorderSizePixel = 0
	SwitchBg.Parent = Row

	local SwitchCorner = Instance.new("UICorner")
	SwitchCorner.CornerRadius = UDim.new(1, 0)
	SwitchCorner.Parent = SwitchBg

	local SwitchStroke = Instance.new("UIStroke")
	SwitchStroke.Color = Color3.fromRGB(180, 110, 255)
	SwitchStroke.Thickness = 1
	SwitchStroke.Transparency = 0.3
	SwitchStroke.Parent = SwitchBg

	local Knob = Instance.new("Frame")
	Knob.Size = UDim2.new(0, 18, 0, 18)
	Knob.Position = UDim2.new(1, -21, 0.5, -9)
	Knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Knob.BorderSizePixel = 0
	Knob.Parent = SwitchBg

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim.new(1, 0)
	KnobCorner.Parent = Knob

	toggleUIElements[id] = {
		Row = Row,
		Label = Label,
		SwitchBg = SwitchBg,
		SwitchStroke = SwitchStroke,
		Knob = Knob
	}

	hook(Row.MouseButton1Click, function()
		if carregando then return end
		if id == "ESP" then
			masterESP = not masterESP
		else
			if not masterESP then return end
			subStates[id] = not subStates[id]
		end

		updateToggleVisuals()
		refreshAllESP()
	end)
end

createSwitchRow("ESP", "ESP", 1)
createSwitchRow("Players", "Players", 2)
createSwitchRow("Computadores", "Computadores", 3)
createSwitchRow("Capsulas", "Cápsulas", 4)

updateToggleVisuals()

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
	if carregando then return end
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
	spectateContainer.Position = UDim2.new(1, math.floor(-231 * currentScale), 1, math.floor(-56 * currentScale))
	spectateContainer.BackgroundTransparency = 1
	spectateContainer.Parent = ScreenGui
	applyScale(spectateContainer, true)

	btnToggleSpectate = Instance.new("TextButton")
	btnToggleSpectate.Name = "SpectateButton"
	btnToggleSpectate.Size = UDim2.new(1, 0, 1, 0)
	btnToggleSpectate.Parent = spectateContainer
	styleFloatingButton(btnToggleSpectate, "Spectate")
	btnToggleSpectate.TextSize = 15
	btnToggleSpectate.Active = false
	btnToggleSpectate.BackgroundColor3 = Color3.fromRGB(25, 22, 30)
	btnToggleSpectate.TextColor3 = Color3.fromRGB(100, 95, 110)
	table.insert(botoesCarregamento, btnToggleSpectate)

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
		bb.Size = UDim2.new(0, 110, 0, 42)
		bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.AlwaysOnTop = true
		bb.Parent = screen

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 22)
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 15
		lbl.TextStrokeColor3 = Color3.fromRGB(15, 5, 25)
		lbl.TextStrokeTransparency = 0
		lbl.Parent = bb

		local timeLbl = Instance.new("TextLabel")
		timeLbl.Size = UDim2.new(1, 0, 0, 18)
		timeLbl.Position = UDim2.new(0, 0, 0, 20)
		timeLbl.BackgroundTransparency = 1
		timeLbl.Font = Enum.Font.GothamBold
		timeLbl.TextSize = 12
		timeLbl.TextStrokeColor3 = Color3.fromRGB(15, 5, 25)
		timeLbl.TextStrokeTransparency = 0
		timeLbl.Parent = bb

		trackedComputers[obj] = {
			progress = isComputerDone(screen) and 100 or 0,
			billboard = bb,
			label = lbl,
			timeLabel = timeLbl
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

local function liberarBotoes()
	carregando = false
	for _, btn in ipairs(botoesCarregamento) do
		btn.Active = true
	end
	pcall(updateToggleVisuals)
	pcall(updateSpectateBtnVisual)
end

task.spawn(function()
	local etapas = {
		function()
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
		end,
		function()
			for _, player in ipairs(Players:GetPlayers()) do
				setupPlayerESP(player)
			end
		end,
		function()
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
		end,
	}
	for _, etapa in ipairs(etapas) do
		if not sessionAlive then return end
		pcall(etapa)
		task.wait(0.04)
	end
	if sessionAlive then
		liberarBotoes()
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

	if ScreenGui then
		ScreenGui:Destroy()
	end
end

if getgenv then
	getgenv().EFleeCleanup = cleanupAll
end
_G.EFleeCleanup = cleanupAll
