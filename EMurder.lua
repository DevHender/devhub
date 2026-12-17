local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local devHubGuiParent = pcall(function() return CoreGui.Name end) and CoreGui or playerGui

if getgenv and type(getgenv().EMurderCleanup) == "function" then
	pcall(getgenv().EMurderCleanup)
elseif type(_G.EMurderCleanup) == "function" then
	pcall(_G.EMurderCleanup)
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
	Arma = true
}

local isSpectatingMurder = false
local trackedGuns = {}
local toggleUIElements = {}
local carregando = true
local botoesCarregamento = {}
local playersConfigurados = {}

local COLORS = {
	Murder = Color3.fromRGB(255, 0, 0),
	Xerife = Color3.fromRGB(0, 120, 255),
	Sobrevivente = Color3.fromRGB(0, 255, 0),
	Arma = Color3.fromRGB(255, 230, 0),	SelfSpectate = Color3.fromRGB(255, 255, 0)
}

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
MainFrame.Size = UDim2.new(0, 230, 0, 182)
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

local function hasTool(player, character, toolNames)
	if character then
		for _, name in ipairs(toolNames) do
			if character:FindFirstChild(name) then
				return true
			end
		end
	end
	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		for _, name in ipairs(toolNames) do
			if backpack:FindFirstChild(name) then
				return true
			end
		end
	end
	return false
end

local function isPlayerMurder(player, character)
	return hasTool(player, character, {"Knife", "Faca", "Slasher"})
end

local function isPlayerSheriff(player, character)
	return hasTool(player, character, {"Gun", "Revolver", "Arma"})
end

local function createESP(target, color, isGun)
	if not target then return end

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

	if isGun and not target:FindFirstChild("GunTag_ESP") then
		local bgui = Instance.new("BillboardGui")
		bgui.Name = "GunTag_ESP"
		bgui.Adornee = target
		bgui.Size = UDim2.new(0, 80, 0, 25)
		bgui.StudsOffset = Vector3.new(0, 2, 0)
		bgui.AlwaysOnTop = true
		bgui.Parent = target

		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, 0, 1, 0)
		text.BackgroundTransparency = 1
		text.Text = "Arma"
		text.TextColor3 = color
		text.TextStrokeTransparency = 0
		text.Font = Enum.Font.GothamBold
		text.TextSize = 13
		text.Parent = bgui
	end
end

local function removeESP(target)
	if not target then return end
	if target:FindFirstChild("MM2_ESP") then
		target.MM2_ESP:Destroy()
	end
	if target:FindFirstChild("GunTag_ESP") then
		target.GunTag_ESP:Destroy()
	end
end

local function updateSinglePlayerESP(player)
	if player == LocalPlayer then return end
	local character = player.Character
	if not character then return end

	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		removeESP(character)
		return
	end

	if masterESP and subStates.Players then
		if isPlayerMurder(player, character) then
			createESP(character, COLORS.Murder, false)
		elseif isPlayerSheriff(player, character) then
			createESP(character, COLORS.Xerife, false)
		else
			createESP(character, COLORS.Sobrevivente, false)
		end
	else
		removeESP(character)
	end
end

local function updateSingleGunESP(obj)
	if not obj or not obj.Parent then return end

	if masterESP and subStates.Arma then
		createESP(obj, COLORS.Arma, true)
	else
		removeESP(obj)
	end
end

local function refreshAllESP()
	for _, player in ipairs(Players:GetPlayers()) do
		updateSinglePlayerESP(player)
	end
	for obj, _ in pairs(trackedGuns) do
		if obj and obj.Parent then
			updateSingleGunESP(obj)
		else
			trackedGuns[obj] = nil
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
createSwitchRow("Arma", "Arma", 3)

updateToggleVisuals()

local function getMurderCharacter()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character and isPlayerMurder(player, player.Character) then
			return player.Character
		end
	end
	return nil
end

local btnToggleSpectate = nil

local function updateSpectateBtnVisual()
	if not btnToggleSpectate then return end
	if isSpectatingMurder then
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
	isSpectatingMurder = false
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

local function toggleSpectateMurder()
	if carregando then return end
	if isSpectatingMurder then
		stopSpectating()
	else
		local murderChar = getMurderCharacter()
		local murderHum = murderChar and murderChar:FindFirstChildOfClass("Humanoid")

		if murderHum then
			isSpectatingMurder = true
			updateSpectateBtnVisual()
			Workspace.CurrentCamera.CameraSubject = murderHum

			if LocalPlayer.Character then
				createESP(LocalPlayer.Character, COLORS.SelfSpectate, false)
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

	attachSharedDrag(spectateContainer, {btnToggleSpectate}, {toggleSpectateMurder})
end

hook(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.R then
		toggleSpectateMurder()
	end
end)

local function isDroppedGunObject(obj)
	return obj.Name == "GunDrop" or obj.Name == "DroppedGun"
end

local function setupObjectESP(obj)
	if isDroppedGunObject(obj) and (obj:IsA("BasePart") or obj:IsA("Model")) then
		if trackedGuns[obj] then return end
		trackedGuns[obj] = true
		updateSingleGunESP(obj)

		hook(obj.AncestryChanged, function(_, parent)
			if not parent then
				trackedGuns[obj] = nil
			end
		end)
	end
end

local function setupPlayerESP(player)
	if player == LocalPlayer then return end
	if playersConfigurados[player] then return end
	playersConfigurados[player] = true

	local function updateRole()
		local character = player.Character
		if not character then return end

		if not isPlayerMurder(player, character) then
			if isSpectatingMurder and Workspace.CurrentCamera.CameraSubject and Workspace.CurrentCamera.CameraSubject:IsDescendantOf(character) then
				stopSpectating()
			end
		end

		updateSinglePlayerESP(player)
	end

	local function onRoleChildChanged(child)
		local name = child.Name
		if name == "Knife" or name == "Faca" or name == "Slasher" or name == "Gun" or name == "Revolver" or name == "Arma" then
			updateRole()
		end
	end

	local function hookBackpack(backpack)
		hook(backpack.ChildAdded, onRoleChildChanged)
		hook(backpack.ChildRemoved, onRoleChildChanged)
	end

	local function onCharacterAdded(character)
		task.wait(0.4)
		if not sessionAlive then return end
		updateRole()

		hook(character.ChildAdded, onRoleChildChanged)
		hook(character.ChildRemoved, onRoleChildChanged)

		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum then
			hook(hum.Died, function()
				removeESP(character)
				if isSpectatingMurder and Workspace.CurrentCamera.CameraSubject == hum then
					stopSpectating()
				end
			end)
		end

		local backpack = player:FindFirstChild("Backpack")
		if backpack then
			hookBackpack(backpack)
		end
	end

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
	hook(player.CharacterAdded, onCharacterAdded)

	hook(player.ChildAdded, function(child)
		if child.Name == "Backpack" then
			hookBackpack(child)
			updateRole()
		end
	end)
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
				if (obj.Name == "GunDrop" or obj.Name == "DroppedGun") and (obj:IsA("BasePart") or obj:IsA("Model")) then
					task.spawn(function()
						task.wait(0.1)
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
					if (obj.Name == "GunDrop" or obj.Name == "DroppedGun") and (obj:IsA("BasePart") or obj:IsA("Model")) then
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
		function()
			task.spawn(function()
				while sessionAlive and task.wait(1) do
					if masterESP then
						refreshAllESP()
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

	if isSpectatingMurder then
		pcall(stopSpectating)
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			removeESP(player.Character)
		end
	end
	for obj, _ in pairs(trackedGuns) do
		removeESP(obj)
		trackedGuns[obj] = nil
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
	getgenv().EMurderCleanup = cleanupAll
end
_G.EMurderCleanup = cleanupAll
