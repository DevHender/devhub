local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer or Players.PlayerAdded:Wait()

if getgenv and type(getgenv().DevHubCleanup) == "function" then
	pcall(getgenv().DevHubCleanup)
elseif type(_G.DevHubCleanup) == "function" then
	pcall(_G.DevHubCleanup)
end

local function getSafeGuiParent()
	local ok, result = pcall(function()
		local _ = CoreGui:GetChildren()
		return CoreGui
	end)
	if ok and result then
		return result
	end
	if gethui then
		local okHui, hui = pcall(gethui)
		if okHui and hui then
			return hui
		end
	end
	return player:WaitForChild("PlayerGui")
end

local pGui = getSafeGuiParent()

for _, gui in pairs(pGui:GetChildren()) do
	if gui.Name == "DevHender_Clean" or gui.Name == "BoostGui" or gui.Name == "TimeSliderGui" or gui.Name == "NoclipBtnGui" or gui.Name == "TPBtnGui" or gui.Name
	== "PropBtnGui" or gui.Name == "TesteWebhook" then
		pcall(function() gui:Destroy() end)
	end
end

local GlobalConnections = {}
local function trackConn(conn)
	if conn then
		table.insert(GlobalConnections, conn)
	end
	return conn
end

local loadingButtons = {}
local loadingReleased = false

local function setButtonLoading(btn)
	if loadingReleased or not btn then return end
	table.insert(loadingButtons, {btn = btn, active = btn.Active, bg = btn.BackgroundColor3, textColor = btn.TextColor3})
	btn.Active = false
	btn.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
	btn.TextColor3 = Color3.fromRGB(220, 180, 255)
end

local function releaseLoadingButtons()
	if loadingReleased then return end
	loadingReleased = true
	for _, data in ipairs(loadingButtons) do
		if data.btn and data.btn.Parent then
			data.btn.Active = data.active
			data.btn.BackgroundColor3 = data.bg
			data.btn.TextColor3 = data.textColor
		end
	end
end

task.delay(4, releaseLoadingButtons)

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
local hubZoom = 1

if getgenv then
	getgenv().DevHubFloatingZoom = getgenv().DevHubFloatingZoom or 1
	getgenv().DevHubRegisteredScales = getgenv().DevHubRegisteredScales or {}
	getgenv().DevHubFloatingScales = getgenv().DevHubFloatingScales or {}
end

local floatingBtnZoom = (getgenv and getgenv().DevHubFloatingZoom) or 1
local MainUIScale = nil
local registeredScales = (getgenv and getgenv().DevHubRegisteredScales) or {}
local floatingScales = (getgenv and getgenv().DevHubFloatingScales) or {}

local function getScreenScale()
	if not isMobileMode then
		return 1
	end
	local cam = Workspace.CurrentCamera
	if not cam then return 1 end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return 1 end
	local baseScale = math.min(vp.X / PC_BASE_WIDTH, vp.Y / PC_BASE_HEIGHT)
	return math.clamp(baseScale * SCALE_MULTIPLIER, 0.28, 1.35)
end

local function applyScale(uiElement, isFloatingBtn)
	local uiScale = uiElement:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	floatingBtnZoom = (getgenv and getgenv().DevHubFloatingZoom) or floatingBtnZoom
	if isFloatingBtn then
		uiScale.Scale = currentScale * floatingBtnZoom
		floatingScales[uiScale] = true
	else
		uiScale.Scale = currentScale
	end
	uiScale.Parent = uiElement
	if not table.find(registeredScales, uiScale) then
		table.insert(registeredScales, uiScale)
	end
	return uiScale
end

local function updateAllScales()
	currentScale = getScreenScale()
	floatingBtnZoom = (getgenv and getgenv().DevHubFloatingZoom) or floatingBtnZoom
	for i = #registeredScales, 1, -1 do
		local s = registeredScales[i]
		if s and s.Parent then
			if s == MainUIScale then
				s.Scale = currentScale * hubZoom
			elseif floatingScales[s] then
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

if getgenv then
	getgenv().DevHubApplyScale = applyScale
	getgenv().DevHubUpdateScales = updateAllScales
	getgenv().DevHubGetScreenScale = getScreenScale
end

currentScale = getScreenScale()
if Workspace.CurrentCamera then
	trackConn(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateAllScales))
end

local function getMoveVector()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local cam = Workspace.CurrentCamera
	if humanoid and cam then
		local moveDir = humanoid.MoveDirection
		if moveDir.Magnitude > 0 then
			local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			local flatRight = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			if flatLook.Magnitude > 0 then flatLook = flatLook.Unit end
			if flatRight.Magnitude > 0 then flatRight = flatRight.Unit end

			local forward = moveDir:Dot(flatLook)
			local right = moveDir:Dot(flatRight)
			return Vector3.new(right, 0, -forward)
		end
	end
	return Vector3.new(0, 0, 0)
end

local function attachSharedDrag(containerFrame, buttonList, onClickCallbacks, trackGlobal)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false
	local connections = {}

	for idx, btn in ipairs(buttonList) do
		local c1 = btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragInput = input
				dragStart = input.Position
				startPos = containerFrame.Position
				moved = false
			end
		end)

		local c2 = btn.InputEnded:Connect(function(input)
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
		if trackGlobal then
			trackConn(c1)
			trackConn(c2)
		end
	end

	local c3 = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if not containerFrame or not containerFrame.Parent then
				dragging = false
				return
			end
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
	if trackGlobal then
		trackConn(c3)
	end

	return connections
end

local ActiveConnections = {
	Speed = nil, SpeedInput = nil, SpeedDrag = {},
	Noclip = {},
	TP = nil, TPDrag = {},
	PropDrag = {}, PropInput = nil,
	ESP = {Highlights = {}, Connections = {}},
	FullBright = false,
	FullBrightLoop = nil,
	FullBrightConnections = nil,
	OriginalLighting = nil,
	BTool = {Connections = {}, Highlight = nil, ModifiedParts = {}},
	Telekinesis = {Connections = {}, Target = nil, Holding = false},
	FreeCam = nil
}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DevHender_Clean"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = pGui

local BASE_WIDTH = 230
local BASE_HEIGHT = 435

local MainFrameUI = Instance.new("Frame")
MainFrameUI.Name = "MainFrame"
MainFrameUI.Parent = ScreenGui
MainFrameUI.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
MainFrameUI.BackgroundTransparency = 0.3
MainFrameUI.BorderSizePixel = 0
MainFrameUI.AnchorPoint = Vector2.new(1, 0)
MainFrameUI.Position = isMobileMode and UDim2.new(1, math.floor(-20 * currentScale), 0, math.floor(80 * currentScale)) or UDim2.new(1, -20, 0, 100)
MainFrameUI.Size = UDim2.new(0, BASE_WIDTH, 0, BASE_HEIGHT)
MainFrameUI.Active = true
MainFrameUI.Draggable = true
MainFrameUI.Visible = true
MainUIScale = applyScale(MainFrameUI)

local UICornerUI = Instance.new("UICorner")
UICornerUI.CornerRadius = UDim.new(0, 15)
UICornerUI.Parent = MainFrameUI

local UIStrokeFrame = Instance.new("UIStroke")
UIStrokeFrame.Color = Color3.fromRGB(100, 40, 180)
UIStrokeFrame.Thickness = 1
UIStrokeFrame.Transparency = 0.5
UIStrokeFrame.Parent = MainFrameUI

local btnMinimize = Instance.new("TextButton")
btnMinimize.Name = "Btn_Minimize"
btnMinimize.Size = UDim2.new(0, 26, 0, 22)
btnMinimize.Position = UDim2.new(1, -10, 0, 8)
btnMinimize.AnchorPoint = Vector2.new(1, 0)
btnMinimize.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
btnMinimize.TextColor3 = Color3.fromRGB(200, 150, 255)
btnMinimize.Text = "—"
btnMinimize.Font = Enum.Font.GothamBold
btnMinimize.TextSize = 13
btnMinimize.AutoButtonColor = false
btnMinimize.ZIndex = 5
btnMinimize.Parent = MainFrameUI
setButtonLoading(btnMinimize)

local cornerMin = Instance.new("UICorner")
cornerMin.CornerRadius = UDim.new(0, 6)
cornerMin.Parent = btnMinimize

local strokeMin = Instance.new("UIStroke")
strokeMin.Color = Color3.fromRGB(100, 40, 180)
strokeMin.Thickness = 1
strokeMin.Transparency = 0.4
strokeMin.Parent = btnMinimize

local miniContainer = Instance.new("Frame")
miniContainer.Name = "MiniHubContainer"
miniContainer.Size = UDim2.new(0, 62, 0, 62)
miniContainer.AnchorPoint = Vector2.new(1, 0)
miniContainer.Position = isMobileMode and UDim2.new(1, math.floor(-20 * currentScale), 0, math.floor(80 * currentScale)) or UDim2.new(1, -23, 0, 100)
miniContainer.BackgroundTransparency = 1
miniContainer.Visible = false
miniContainer.Parent = ScreenGui
applyScale(miniContainer)

local miniBtn = Instance.new("TextButton")
miniBtn.Name = "MiniHubBtn"
miniBtn.Size = UDim2.new(1, 0, 1, 0)
miniBtn.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
miniBtn.BackgroundTransparency = 0.15
miniBtn.Text = ""
miniBtn.AutoButtonColor = false
miniBtn.Parent = miniContainer
setButtonLoading(miniBtn)

local miniCorner = Instance.new("UICorner")
miniCorner.CornerRadius = UDim.new(0, 12)
miniCorner.Parent = miniBtn

local miniStroke = Instance.new("UIStroke")
miniStroke.Color = Color3.fromRGB(100, 40, 180)
miniStroke.Thickness = 1.5
miniStroke.Parent = miniBtn

local miniIcon = Instance.new("ImageLabel")
miniIcon.Size = UDim2.new(1, -8, 1, -8)
miniIcon.Position = UDim2.new(0, 4, 0, 4)
miniIcon.BackgroundTransparency = 1
miniIcon.Image = "rbxthumb://type=Asset&id=128784016779806&w=150&h=150"
miniIcon.ScaleType = Enum.ScaleType.Fit
miniIcon.Active = false
miniIcon.Parent = miniBtn

local miniIconCorner = Instance.new("UICorner")
miniIconCorner.CornerRadius = UDim.new(0, 8)
miniIconCorner.Parent = miniIcon

local function minimizeHub()
	MainFrameUI.Visible = false
	miniContainer.Visible = true
end

local function restoreHub()
	miniContainer.Visible = false
	MainFrameUI.Visible = true
end

btnMinimize.MouseButton1Click:Connect(minimizeHub)
attachSharedDrag(miniContainer, {miniBtn}, {restoreHub}, true)

task.wait(0.3)
if not ScreenGui.Parent then return end

local GridFrame = Instance.new("Frame")
GridFrame.Name = "GridFrame"
GridFrame.Size = UDim2.new(1, 0, 1, -65)
GridFrame.Position = UDim2.new(0, 0, 0, 28)
GridFrame.BackgroundTransparency = 1
GridFrame.Parent = MainFrameUI

local UIGrid = Instance.new("UIGridLayout")
UIGrid.Parent = GridFrame
UIGrid.CellPadding = UDim2.new(0, 10, 0, 10)
UIGrid.CellSize = UDim2.new(0, 60, 0, 80)
UIGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIGrid.VerticalAlignment = Enum.VerticalAlignment.Center
UIGrid.SortOrder = Enum.SortOrder.LayoutOrder

local btnMaisScripts = Instance.new("TextButton")
btnMaisScripts.Name = "Btn_MaisScripts"
btnMaisScripts.Size = UDim2.new(0, 95, 0, 22)
btnMaisScripts.Position = UDim2.new(1, -106, 1, -8)
btnMaisScripts.AnchorPoint = Vector2.new(1, 1)
btnMaisScripts.BackgroundColor3 = Color3.fromRGB(30, 15, 45)
btnMaisScripts.TextColor3 = Color3.fromRGB(200, 150, 255)
btnMaisScripts.Text = "Outros Hubs"
btnMaisScripts.Font = Enum.Font.GothamMedium
btnMaisScripts.TextSize = 13
btnMaisScripts.AutoButtonColor = false
btnMaisScripts.Parent = MainFrameUI
setButtonLoading(btnMaisScripts)

local cornerMais = Instance.new("UICorner")
cornerMais.CornerRadius = UDim.new(1, 0)
cornerMais.Parent = btnMaisScripts

local btnAntiAFK = Instance.new("TextButton")
btnAntiAFK.Name = "Btn_AntiAFK"
btnAntiAFK.Size = UDim2.new(0, 92, 0, 22)
btnAntiAFK.Position = UDim2.new(1, -10, 1, -8)
btnAntiAFK.AnchorPoint = Vector2.new(1, 1)
btnAntiAFK.BackgroundColor3 = Color3.fromRGB(30, 15, 45)
btnAntiAFK.TextColor3 = Color3.fromRGB(200, 150, 255)
btnAntiAFK.Text = "AntiAFK"
btnAntiAFK.Font = Enum.Font.GothamMedium
btnAntiAFK.TextSize = 13
btnAntiAFK.AutoButtonColor = false
btnAntiAFK.Parent = MainFrameUI
setButtonLoading(btnAntiAFK)

local cornerAntiAFK = Instance.new("UICorner")
cornerAntiAFK.CornerRadius = UDim.new(1, 0)
cornerAntiAFK.Parent = btnAntiAFK

local MainResizeBtn = Instance.new("TextButton")
MainResizeBtn.Name = "Btn_ResizeMain"
MainResizeBtn.Size = UDim2.new(0, 20, 0, 20)
MainResizeBtn.Position = UDim2.new(0, 4, 1, -6)
MainResizeBtn.AnchorPoint = Vector2.new(0, 1)
MainResizeBtn.BackgroundTransparency = 1
MainResizeBtn.Text = "↙"
MainResizeBtn.TextColor3 = Color3.fromRGB(180, 110, 255)
MainResizeBtn.Font = Enum.Font.GothamBold
MainResizeBtn.TextSize = 18
MainResizeBtn.ZIndex = 10
MainResizeBtn.Parent = MainFrameUI

local isDraggingResize = false
local resizeDragStartPos = nil
local resizeStartScale = 1
local resizeMoved = false

trackConn(MainResizeBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDraggingResize = true
		resizeDragStartPos = input.Position
		resizeStartScale = hubZoom
		resizeMoved = false
		MainFrameUI.Draggable = false
	end
end))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if isDraggingResize and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local rawDelta = input.Position - resizeDragStartPos
		if rawDelta.Magnitude > 5 then
			resizeMoved = true
		end
		local safeScale = (currentScale and currentScale > 0) and currentScale or 1
		local delta = rawDelta / safeScale
		local scaleDelta = ((-delta.X / BASE_WIDTH) + (delta.Y / BASE_HEIGHT)) / 2
		hubZoom = math.clamp(resizeStartScale + scaleDelta, 1, 3)
		if MainUIScale and MainUIScale.Parent then
			MainUIScale.Scale = safeScale * hubZoom
		end
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if isDraggingResize then
			isDraggingResize = false
			MainFrameUI.Draggable = true
			if not resizeMoved then
				local nextScale = hubZoom + 0.5
				if nextScale > 3 then
					nextScale = 1
				end
				hubZoom = nextScale
				if MainUIScale and MainUIScale.Parent then
					MainUIScale.Scale = currentScale * hubZoom
				end
			end
		end
	end
end))

task.wait(0.3)
if not ScreenGui.Parent then return end

local scriptsPanel = Instance.new("Frame")
scriptsPanel.Name = "ScriptsPanel"
scriptsPanel.Size = UDim2.new(0, 750, 0, 505)
scriptsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
scriptsPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
scriptsPanel.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
scriptsPanel.BackgroundTransparency = 0
scriptsPanel.BorderSizePixel = 0
scriptsPanel.Active = true
scriptsPanel.Draggable = true
scriptsPanel.Visible = false
scriptsPanel.Parent = ScreenGui
applyScale(scriptsPanel)

local strokePanel = Instance.new("UIStroke")
strokePanel.Color = Color3.fromRGB(100, 40, 180)
strokePanel.Thickness = 1
strokePanel.Parent = scriptsPanel

local cornerPanel = Instance.new("UICorner")
cornerPanel.CornerRadius = UDim.new(0, 12)
cornerPanel.Parent = scriptsPanel

local buttonsContainer = Instance.new("Frame")
buttonsContainer.Size = UDim2.new(1, 0, 1, 0)
buttonsContainer.BackgroundTransparency = 1
buttonsContainer.Parent = scriptsPanel

local gridLayoutHubs = Instance.new("UIGridLayout")
gridLayoutHubs.Parent = buttonsContainer
gridLayoutHubs.CellSize = UDim2.new(0, 230, 0, 230)
gridLayoutHubs.CellPadding = UDim2.new(0, 15, 0, 15)
gridLayoutHubs.FillDirection = Enum.FillDirection.Horizontal
gridLayoutHubs.FillDirectionMaxCells = 3
gridLayoutHubs.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayoutHubs.VerticalAlignment = Enum.VerticalAlignment.Center
gridLayoutHubs.SortOrder = Enum.SortOrder.LayoutOrder

local function createHubButton(name, imageId, mainText, subText, parent, order)
	local btn = Instance.new("TextButton")
	btn.Name = "Btn_" .. name
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0, 230, 0, 230)
	btn.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ClipsDescendants = true
	btn.Parent = parent
	setButtonLoading(btn)

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	local btnStroke = Instance.new("UIStroke")
	btnStroke.Color = Color3.fromRGB(100, 40, 180)
	btnStroke.Thickness = 1
	btnStroke.Parent = btn

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -20, 0, 160)
	img.Position = UDim2.new(0.5, 0, 0, 10)
	img.AnchorPoint = Vector2.new(0.5, 0)
	img.BackgroundTransparency = 1
	img.Image = "rbxthumb://type=Asset&id=" .. imageId .. "&w=150&h=150"
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = btn

	local bottomArea = Instance.new("Frame")
	bottomArea.Size = UDim2.new(1, 0, 0, 60)
	bottomArea.Position = UDim2.new(0, 0, 1, -60)
	bottomArea.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	bottomArea.BorderSizePixel = 0
	bottomArea.Parent = btn

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, 0, 1, 0)
	txt.BackgroundTransparency = 1
	txt.RichText = true
	txt.Text = "<b>" .. mainText .. "</b>\n<font size='13' color='#c896ff'>" .. subText .. "</font>"
	txt.TextSize = 22
	txt.TextColor3 = Color3.fromRGB(255, 255, 255)
	txt.Font = Enum.Font.GothamBold
	txt.Parent = bottomArea

	return btn
end

task.wait(0.3)
if not ScreenGui.Parent then return end

local btnPiggy = createHubButton("Piggy", "90856774837785", "EPiggy", "Piggy", buttonsContainer, 1)
local btnBaB = createHubButton("BaB", "140589416797845", "EBoat", "Build a Boat for Treasure", buttonsContainer, 2)
local btnFlee = createHubButton("Flee", "125246378728665", "EFlee", "Flee The Facility", buttonsContainer, 3)
task.wait(0.3)
if not ScreenGui.Parent then return end
local btnMurder = createHubButton("Murder", "122400827805945", "EMurder", "Murder Mystery 2", buttonsContainer, 4)
local btnSugestao = createHubButton("Sugestao", "11568842183", "Sugestão", "Enviar Ideia", buttonsContainer, 5)

task.wait(0.3)
if not ScreenGui.Parent then return end

local confirmBox = Instance.new("Frame")
confirmBox.Size = UDim2.new(1, 0, 1, 0)
confirmBox.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
confirmBox.BackgroundTransparency = 0.1
confirmBox.ZIndex = 5
confirmBox.Visible = false
confirmBox.Parent = scriptsPanel

local cornerConfirm = Instance.new("UICorner")
cornerConfirm.CornerRadius = UDim.new(0, 12)
cornerConfirm.Parent = confirmBox

local confirmLabel = Instance.new("TextLabel")
confirmLabel.Size = UDim2.new(1, 0, 0.4, 0)
confirmLabel.Position = UDim2.new(0, 0, 0.15, 0)
confirmLabel.Text = "Deseja injetar\no script?"
confirmLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmLabel.BackgroundTransparency = 1
confirmLabel.Font = Enum.Font.GothamBold
confirmLabel.TextSize = 24
confirmLabel.ZIndex = 6
confirmLabel.Parent = confirmBox

local btnYes = Instance.new("TextButton")
btnYes.Size = UDim2.new(0.3, 0, 0, 45)
btnYes.Position = UDim2.new(0.15, 0, 0.55, 0)
btnYes.Text = "Sim"
btnYes.TextSize = 18
btnYes.TextColor3 = Color3.fromRGB(255, 255, 255)
btnYes.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
btnYes.Font = Enum.Font.GothamBold
btnYes.ZIndex = 6
btnYes.Parent = confirmBox
setButtonLoading(btnYes)
local cornerYes = Instance.new("UICorner")
cornerYes.CornerRadius = UDim.new(0, 8)
cornerYes.Parent = btnYes

local btnNo = Instance.new("TextButton")
btnNo.Size = UDim2.new(0.3, 0, 0, 45)
btnNo.Position = UDim2.new(0.55, 0, 0.55, 0)
btnNo.Text = "Não"
btnNo.TextSize = 18
btnNo.TextColor3 = Color3.fromRGB(255, 255, 255)
btnNo.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
btnNo.Font = Enum.Font.GothamBold
btnNo.ZIndex = 6
btnNo.Parent = confirmBox
setButtonLoading(btnNo)
local cornerNo = Instance.new("UICorner")
cornerNo.CornerRadius = UDim.new(0, 8)
cornerNo.Parent = btnNo

local currentInject = ""
local isInjecting = false

local function safeInjectScript(url)
	if isInjecting then return end
	isInjecting = true

	local env = (getgenv and getgenv()) or _G
	if type(env.DevHubExecuteUrl) == "function" then
		env.DevHubExecuteUrl(url)
		task.delay(1, function()
			isInjecting = false
		end)
		return
	end

	task.spawn(function()
		task.wait(0.15)
		local success, response = pcall(function()
			return game:HttpGet(url, true)
		end)

		if not (success and type(response) == "string" and #response > 0) then
			local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
			if req then
				local okReq, res = pcall(function()
					return req({ Url = url, Method = "GET" })
				end)
				if okReq and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
					success = true
					response = res.Body
				end
			end
		end

		if success and type(response) == "string" and #response > 0 then
			local func = loadstring(response)
			if type(func) == "function" then
				task.spawn(func)
			end
		end

		task.wait(1)
		isInjecting = false
	end)
end

local function showPopupMessage(text, duration, yScale)
	task.spawn(function()
		local msgGui = Instance.new("ScreenGui")
		msgGui.Name = "DevHubPopupMsg"
		msgGui.ResetOnSpawn = false
		msgGui.Parent = pGui

		local textLabel = Instance.new("TextLabel", msgGui)
		textLabel.Size = UDim2.new(0, 450, 0, 80)
		textLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		textLabel.Position = UDim2.new(0.5, 0, yScale or 0.5, 0)
		textLabel.Text = text
		textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		textLabel.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
		textLabel.BackgroundTransparency = 0.3
		textLabel.TextSize = 20
		textLabel.Font = Enum.Font.GothamBold

		local msgScale = Instance.new("UIScale")
		msgScale.Scale = currentScale
		msgScale.Parent = textLabel

		local cornerMsg = Instance.new("UICorner", textLabel)
		cornerMsg.CornerRadius = UDim.new(0, 12)

		local strokeMsg = Instance.new("UIStroke", textLabel)
		strokeMsg.Color = Color3.fromRGB(100, 40, 180)
		strokeMsg.Thickness = 1

		task.wait(duration or 5)
		if msgGui and msgGui.Parent then
			msgGui:Destroy()
		end
	end)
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

local function updateMaisScriptsBtn()
	if scriptsPanel.Visible then
		btnMaisScripts.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
		btnMaisScripts.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		btnMaisScripts.BackgroundColor3 = Color3.fromRGB(30, 15, 45)
		btnMaisScripts.TextColor3 = Color3.fromRGB(200, 150, 255)
	end
end

btnMaisScripts.MouseButton1Click:Connect(function()
	scriptsPanel.Visible = not scriptsPanel.Visible
	updateMaisScriptsBtn()
end)

btnPiggy.MouseButton1Click:Connect(function()
	currentInject = "Piggy"
	confirmBox.Visible = true
end)

btnBaB.MouseButton1Click:Connect(function()
	currentInject = "BaB"
	confirmBox.Visible = true
end)

btnFlee.MouseButton1Click:Connect(function()
	currentInject = "Flee"
	confirmBox.Visible = true
end)

btnMurder.MouseButton1Click:Connect(function()
	currentInject = "Murder"
	confirmBox.Visible = true
end)

btnSugestao.MouseButton1Click:Connect(function()
	if pGui:FindFirstChild("TesteWebhook") then
		pGui.TesteWebhook:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "TesteWebhook"
	gui.ResetOnSpawn = false
	gui.AutoLocalize = false
	gui.Parent = pGui

	local frame = Instance.new("Frame", gui)
	frame.Size = UDim2.new(0, 320, 0, 348)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	frame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
	frame.BackgroundTransparency = 0.1
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
	applyScale(frame)

	local strokeFrame = Instance.new("UIStroke", frame)
	strokeFrame.Color = Color3.fromRGB(100, 40, 180)
	strokeFrame.Thickness = 1

	local titulo = Instance.new("TextLabel", frame)
	titulo.Size = UDim2.new(1, 0, 0, 32)
	titulo.Position = UDim2.new(0, 0, 0, 8)
	titulo.BackgroundTransparency = 1
	titulo.TextColor3 = Color3.fromRGB(255, 255, 255)
	titulo.Text = "Deixe sua Sugestão"
	titulo.Font = Enum.Font.GothamBold
	titulo.TextSize = 18
	titulo.AutoLocalize = false

	local function criarRotulo(texto, posY)
		local rotulo = Instance.new("TextLabel", frame)
		rotulo.Size = UDim2.new(0.9, 0, 0, 18)
		rotulo.Position = UDim2.new(0.05, 0, 0, posY)
		rotulo.BackgroundTransparency = 1
		rotulo.TextColor3 = Color3.fromRGB(200, 150, 255)
		rotulo.Text = texto
		rotulo.Font = Enum.Font.GothamBold
		rotulo.TextSize = 13
		rotulo.TextXAlignment = Enum.TextXAlignment.Left
		rotulo.AutoLocalize = false
		return rotulo
	end

	local function criarCaixa(posY, altura, placeholder, multilinha)
		local caixa = Instance.new("TextBox", frame)
		caixa.Size = UDim2.new(0.9, 0, 0, altura)
		caixa.Position = UDim2.new(0.05, 0, 0, posY)
		caixa.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
		caixa.TextColor3 = Color3.fromRGB(255, 255, 255)
		caixa.PlaceholderColor3 = Color3.fromRGB(150, 100, 200)
		caixa.Text = ""
		caixa.PlaceholderText = placeholder
		caixa.TextWrapped = true
		caixa.ClearTextOnFocus = false
		caixa.Font = Enum.Font.Gotham
		caixa.TextSize = 14
		caixa.TextStrokeTransparency = 1
		caixa.TextXAlignment = Enum.TextXAlignment.Left
		caixa.AutoLocalize = false
		if multilinha then
			caixa.MultiLine = true
			caixa.TextYAlignment = Enum.TextYAlignment.Top
		end
		local padding = Instance.new("UIPadding", caixa)
		padding.PaddingLeft = UDim.new(0, 10)
		padding.PaddingRight = UDim.new(0, 10)
		if multilinha then
			padding.PaddingTop = UDim.new(0, 8)
		end
		Instance.new("UICorner", caixa).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", caixa)
		stroke.Color = Color3.fromRGB(100, 40, 180)
		stroke.Thickness = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		return caixa
	end

	criarRotulo("Nome do jogo *", 46)
	local caixaJogo = criarCaixa(66, 34, "Ex: Piggy", false)

	criarRotulo("Descreva as funções *", 108)
	local caixaTexto = criarCaixa(128, 84, "Ex: ESP de itens", true)

	criarRotulo("Nick do Discord (opcional)", 220)
	local caixaDiscord = criarCaixa(240, 34, "Ex: devhender", false)

	local botaoEnviar = Instance.new("TextButton", frame)
	botaoEnviar.Size = UDim2.new(0.9, 0, 0, 36)
	botaoEnviar.Position = UDim2.new(0.05, 0, 0, 290)
	botaoEnviar.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
	botaoEnviar.TextColor3 = Color3.fromRGB(255, 255, 255)
	botaoEnviar.Text = "Enviar Sugestão"
	botaoEnviar.Font = Enum.Font.GothamBold
	botaoEnviar.TextSize = 14
	botaoEnviar.AutoLocalize = false
	Instance.new("UICorner", botaoEnviar).CornerRadius = UDim.new(0, 8)

	local botaoFechar = Instance.new("TextButton", frame)
	botaoFechar.Size = UDim2.new(0, 30, 0, 30)
	botaoFechar.Position = UDim2.new(1, -35, 0, 5)
	botaoFechar.BackgroundTransparency = 1
	botaoFechar.TextColor3 = Color3.fromRGB(200, 150, 255)
	botaoFechar.Text = "X"
	botaoFechar.Font = Enum.Font.GothamBold
	botaoFechar.TextSize = 18
	botaoFechar.AutoLocalize = false

	botaoFechar.MouseButton1Click:Connect(function()
		gui:Destroy()
	end)

	local enviando = false

	botaoEnviar.MouseButton1Click:Connect(function()
		local texto = caixaTexto.Text
		local nomeJogo = caixaJogo.Text:gsub("^%s*(.-)%s*$", "%1")
		local nickDiscord = caixaDiscord.Text:gsub("^%s*(.-)%s*$", "%1")

		if enviando then return end

		if nomeJogo == "" or texto:gsub("%s+", "") == "" then
			botaoEnviar.Text = "Preencha jogo e funções!"
			botaoEnviar.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
			task.delay(2, function()
				if gui.Parent and not enviando then
					botaoEnviar.Text = "Enviar Sugestão"
					botaoEnviar.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
				end
			end)
			return
		end

		enviando = true
		botaoEnviar.Text = "Enviando..."

		task.spawn(function()
			local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request
			local webhookUrl = "https://discord.com/api/webhooks/1564263409393074361/_tOk8jAJFtp1srJlNg4UgrROiMLMYGftJwU3jgv9T8IvpyNNoQatzRuGoo72RisMtrL0"

			if not httpRequest then
				if gui.Parent then
					botaoEnviar.Text = "Sem suporte HTTP!"
					botaoEnviar.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
				end
				task.wait(2)
				if gui.Parent then
					botaoEnviar.Text = "Enviar Sugestão"
					botaoEnviar.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
					enviando = false
				end
				return
			end

			local nickJogador = player.DisplayName .. " (@" .. player.Name .. ")"
			local mensagemSugestao = "**Nick do Roblox:** " .. nickJogador .. "\n**Jogo:** " .. nomeJogo .. "\n**Funções:** " .. texto
			if nickDiscord ~= "" then
				mensagemSugestao = mensagemSugestao .. "\n**Nick do Discord:** " .. nickDiscord
			end
			local textoPlataforma = isMobileMode and "Um jogador mobile enviou uma ideia pelo script:" or "Um jogador enviou uma ideia pelo script:"

			local okEncode, payload = pcall(function()
				return HttpService:JSONEncode({
					["embeds"] = {{
						["title"] = "💡 Nova Sugestão Recebida!",
						["description"] = textoPlataforma .. "\n\n" .. mensagemSugestao,
						["color"] = 9843455,
						["footer"] = {
							["text"] = "DevHender Hub • In-Game Sugestão"
						},
						["timestamp"] = DateTime.now():ToIsoDate()
					}}
				})
			end)

			local sucesso, resposta = false, nil
			if okEncode and payload then
				sucesso, resposta = pcall(function()
					return httpRequest({
						Url = webhookUrl,
						Method = "POST",
						Headers = {["Content-Type"] = "application/json"},
						Body = payload
					})
				end)
			end

			if gui.Parent then
				if sucesso and resposta and (resposta.StatusCode == 200 or resposta.StatusCode == 204) then
					botaoEnviar.Text = "Enviado com Sucesso!"
					botaoEnviar.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
					caixaTexto.Text = ""
					caixaJogo.Text = ""
					caixaDiscord.Text = ""
				else
					botaoEnviar.Text = "Erro ao enviar"
					botaoEnviar.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
				end
			end

			task.wait(2)
			if gui.Parent then
				botaoEnviar.Text = "Enviar Sugestão"
				botaoEnviar.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
				enviando = false
			end
		end)
	end)
end)

btnYes.MouseButton1Click:Connect(function()
	if isInjecting then return end
	confirmBox.Visible = false
	scriptsPanel.Visible = false
	updateMaisScriptsBtn()

	if currentInject == "BaB" then
		safeInjectScript("https://raw.githubusercontent.com/DevHender/devhub/main/EBoat.lua")
	elseif currentInject == "Piggy" then
		safeInjectScript("https://raw.githubusercontent.com/DevHender/devhub/main/EPiggy.lua")
	elseif currentInject == "Flee" then
		safeInjectScript("https://raw.githubusercontent.com/DevHender/devhub/main/EFlee.lua")
	elseif currentInject == "Murder" then
		safeInjectScript("https://raw.githubusercontent.com/DevHender/devhub/main/EMurder.lua")
	end
end)

btnNo.MouseButton1Click:Connect(function()
	confirmBox.Visible = false
end)

local antiAfkState = false
local antiAfkConn = nil
btnAntiAFK.MouseButton1Click:Connect(function()
	antiAfkState = not antiAfkState
	if antiAfkState then
		btnAntiAFK.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
		btnAntiAFK.TextColor3 = Color3.fromRGB(255, 255, 255)
		local okVU, vu = pcall(function() return game:GetService("VirtualUser") end)
		if okVU and vu then
			antiAfkConn = player.Idled:Connect(function()
				pcall(function()
					local cam = Workspace.CurrentCamera
					local cf = cam and cam.CFrame or CFrame.new()
					vu:Button2Down(Vector2.new(0, 0), cf)
					task.wait(1)
					vu:Button2Up(Vector2.new(0, 0), cf)
				end)
			end)
		end
	else
		btnAntiAFK.BackgroundColor3 = Color3.fromRGB(30, 15, 45)
		btnAntiAFK.TextColor3 = Color3.fromRGB(200, 150, 255)
		if antiAfkConn then
			antiAfkConn:Disconnect()
			antiAfkConn = nil
		end
	end
end)

local buttons = {}
local states = {}

local function toggleButton(id)
	states[id] = not states[id]
	local isActive = states[id]
	local btn = buttons[id]

	if btn then
		if isActive then
			btn.Circle.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
			btn.Circle.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			btn.Circle.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
			btn.Circle.TextColor3 = Color3.fromRGB(200, 150, 255)
		end
	end

	if id == "1" then
		if isActive then
			local currentBoost = 0
			local maxLimit = 300
			local baseSpeed = 16

			local screenGui = pGui:FindFirstChild("BoostGui") or Instance.new("ScreenGui")
			screenGui.Name = "BoostGui"
			screenGui.ResetOnSpawn = false
			screenGui.Parent = pGui

			local boostLabel = screenGui:FindFirstChild("BoostLabel") or Instance.new("TextLabel")
			boostLabel.Name = "BoostLabel"
			boostLabel.AnchorPoint = Vector2.new(1, 1)
			boostLabel.Size = UDim2.new(0, 180, 0, 45)
			boostLabel.Position = UDim2.new(1, math.floor(-20 * currentScale), 1, math.floor(-15 * currentScale))
			boostLabel.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
			boostLabel.BackgroundTransparency = 0.3
			boostLabel.TextColor3 = Color3.fromRGB(150, 50, 255)
			boostLabel.TextScaled = true
			boostLabel.Font = Enum.Font.GothamBold
			boostLabel.Parent = screenGui
			applyScale(boostLabel)

			local boostCorner = boostLabel:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", boostLabel)
			boostCorner.CornerRadius = UDim.new(0, 8)

			local boostStroke = boostLabel:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", boostLabel)
			boostStroke.Color = Color3.fromRGB(100, 40, 180)
			boostStroke.Thickness = 1

			local function updateUI()
				currentBoost = math.clamp(currentBoost, 0, maxLimit)
				boostLabel.Text = "BOOST: " .. currentBoost
			end

			local function getStep(current, increasing)
				if increasing then
					if current < 20 then return 5 elseif current < 50 then return 10 elseif current < 100 then return 25 else return 100 end
				else
					if current <= 20 then return 5 elseif current <= 50 then return 10 elseif current <= 100 then return 25 else return 100 end
				end
			end

			local function increaseBoost()
				currentBoost = currentBoost + getStep(currentBoost, true)
				updateUI()
			end

			local function decreaseBoost()
				currentBoost = currentBoost - getStep(currentBoost, false)
				updateUI()
			end

			if isMobileMode then
				local pairContainer = Instance.new("Frame")
				pairContainer.Name = "SpeedPairContainer"
				pairContainer.Size = UDim2.new(0, 134, 0, 58)
				pairContainer.AnchorPoint = Vector2.new(0.5, 0.5)
				pairContainer.Position = UDim2.new(0.5, 0, 0.78, 0)
				pairContainer.BackgroundTransparency = 1
				pairContainer.Parent = screenGui
				applyScale(pairContainer, true)

				local btnMinus = Instance.new("TextButton")
				btnMinus.Name = "SpeedMinusBtn"
				btnMinus.Size = UDim2.new(0, 58, 0, 58)
				btnMinus.Position = UDim2.new(0, 0, 0, 0)
				btnMinus.Parent = pairContainer
				styleFloatingButton(btnMinus, "-")
				btnMinus.TextSize = 26

				local btnPlus = Instance.new("TextButton")
				btnPlus.Name = "SpeedPlusBtn"
				btnPlus.Size = UDim2.new(0, 58, 0, 58)
				btnPlus.Position = UDim2.new(0, 76, 0, 0)
				btnPlus.Parent = pairContainer
				styleFloatingButton(btnPlus, "+")
				btnPlus.TextSize = 26

				ActiveConnections.SpeedDrag = attachSharedDrag(pairContainer, {btnMinus, btnPlus}, {decreaseBoost, increaseBoost})
			end

			ActiveConnections.Speed = RunService.Stepped:Connect(function()
				local character = player.Character
				if character then
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.WalkSpeed ~= (baseSpeed + currentBoost) then
						humanoid.WalkSpeed = baseSpeed + currentBoost
					end
				end
			end)

			ActiveConnections.SpeedInput = UserInputService.InputBegan:Connect(function(input, gameProcessed)
				if gameProcessed then return end
				if input.KeyCode == Enum.KeyCode.KeypadPlus then
					increaseBoost()
				elseif input.KeyCode == Enum.KeyCode.KeypadMinus then
					decreaseBoost()
				end
			end)

			updateUI()
			if isMobileMode then
				showPopupMessage("Speed Ativado\nUse os botões + e - para ajustar", 5, 0.5)
			else
				showPopupMessage("Speed Ativado\nUse + e - no teclado numérico para ajustar", 5, 0.5)
			end
		else
			if ActiveConnections.Speed then ActiveConnections.Speed:Disconnect() ActiveConnections.Speed = nil end
			if ActiveConnections.SpeedInput then ActiveConnections.SpeedInput:Disconnect() ActiveConnections.SpeedInput = nil end
			for _, c in ipairs(ActiveConnections.SpeedDrag) do c:Disconnect() end
			ActiveConnections.SpeedDrag = {}
			if pGui:FindFirstChild("BoostGui") then pGui.BoostGui:Destroy() end
			if player.Character then
				local hum = player.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum.WalkSpeed = 16 end
			end
		end

	elseif id == "2" then
		if isActive then
			local mouse = player:GetMouse()
			local noclip = false
			local flyNoclip = false
			local flySpeed = 0.4

			for _, conn in pairs(ActiveConnections.Noclip) do conn:Disconnect() end
			ActiveConnections.Noclip = {}

			local btnToggleNoclip = nil
			local function updateNoclipBtnVisual()
				if not btnToggleNoclip then return end
				if flyNoclip then
					btnToggleNoclip.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
					btnToggleNoclip.TextColor3 = Color3.fromRGB(255, 255, 255)
				else
					btnToggleNoclip.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
					btnToggleNoclip.TextColor3 = Color3.fromRGB(200, 150, 255)
				end
			end

			local function toggleFlyNoclip()
				flyNoclip = not flyNoclip
				noclip = false
				updateNoclipBtnVisual()
			end

			if isMobileMode then
				local noclipGui = Instance.new("ScreenGui")
				noclipGui.Name = "NoclipBtnGui"
				noclipGui.ResetOnSpawn = false
				noclipGui.Parent = pGui

				local noclipContainer = Instance.new("Frame")
				noclipContainer.Size = UDim2.new(0, 80, 0, 58)
				noclipContainer.AnchorPoint = Vector2.new(0.5, 0.5)
				noclipContainer.Position = UDim2.new(0.35, 0, 0.65, 0)
				noclipContainer.BackgroundTransparency = 1
				noclipContainer.Parent = noclipGui
				applyScale(noclipContainer, true)

				btnToggleNoclip = Instance.new("TextButton")
				btnToggleNoclip.Size = UDim2.new(1, 0, 1, 0)
				btnToggleNoclip.Parent = noclipContainer
				styleFloatingButton(btnToggleNoclip, "Noclip")
				btnToggleNoclip.TextSize = 15

				local dragConns = attachSharedDrag(noclipContainer, {btnToggleNoclip}, {toggleFlyNoclip})
				for _, c in ipairs(dragConns) do table.insert(ActiveConnections.Noclip, c) end
			end

			local stepConn = RunService.Stepped:Connect(function()
				local character = player.Character
				if not character then return end
				local root = character:FindFirstChild("HumanoidRootPart")
				if not root then return end
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local camera = Workspace.CurrentCamera
				if not camera then return end

				if noclip or flyNoclip then
					for _, part in ipairs(character:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							part.CanCollide = false
						end
					end
				end

				local bv = root:FindFirstChild("NoclipFlyVelocity")
				if flyNoclip then
					if not bv then
						bv = Instance.new("BodyVelocity")
						bv.Name = "NoclipFlyVelocity"
						bv.Parent = root
					end
					if humanoid then humanoid.PlatformStand = true end
					bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
					local moveDir = Vector3.new(0, 0, 0)

					local moveVec = isMobileMode and getMoveVector() or Vector3.new(0, 0, 0)
					if moveVec.Magnitude > 0 then
						moveDir = (camera.CFrame.LookVector * -moveVec.Z) + (camera.CFrame.RightVector * moveVec.X)
					else
						if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
						if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
						if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
						if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
					end

					bv.Velocity = moveDir * (flySpeed * 100)
					root.RotVelocity = Vector3.new(0, 0, 0)
				else
					if bv then
						bv.MaxForce = Vector3.new(0, 0, 0)
					end
					if not noclip and humanoid and humanoid.PlatformStand then
						humanoid.PlatformStand = false
					end
				end
			end)
			table.insert(ActiveConnections.Noclip, stepConn)

			local inputConn = UserInputService.InputBegan:Connect(function(input, processed)
				if processed then return end
				if not isMobileMode and input.KeyCode == Enum.KeyCode.F then
					pcall(function()
						if player.Character and player.Character:FindFirstChild("HumanoidRootPart") and mouse and mouse.Hit then
							player.Character.HumanoidRootPart.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
						end
					end)
				elseif input.KeyCode == Enum.KeyCode.N then
					toggleFlyNoclip()
				end
			end)
			table.insert(ActiveConnections.Noclip, inputConn)

			if isMobileMode then
				showPopupMessage("Noclip Ativado\nUse o botão flutuante para ativar/desativar", 5, 0.5)
			else
				showPopupMessage("Noclip Ativado\nF: Teleportar para o cursor | N: Ativar noclip", 5, 0.5)
			end
		else
			for _, conn in pairs(ActiveConnections.Noclip) do conn:Disconnect() end
			ActiveConnections.Noclip = {}
			if pGui:FindFirstChild("NoclipBtnGui") then pGui.NoclipBtnGui:Destroy() end
			if player.Character then
				local root = player.Character:FindFirstChild("HumanoidRootPart")
				if root and root:FindFirstChild("NoclipFlyVelocity") then root.NoclipFlyVelocity:Destroy() end
				local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then humanoid.PlatformStand = false end
			end
		end

	elseif id == "3" then
		if isActive then
			local savedCFrame = nil
			local btnSave = nil

			local function savePosition()
				local char = player.Character
				if char and char:FindFirstChild("HumanoidRootPart") then
					savedCFrame = char.HumanoidRootPart.CFrame
					if btnSave then
						btnSave.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
						btnSave.TextColor3 = Color3.fromRGB(255, 255, 255)
						task.delay(0.25, function()
							if btnSave and btnSave.Parent then
								btnSave.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
								btnSave.TextColor3 = Color3.fromRGB(200, 150, 255)
							end
						end)
					end
				end
			end

			local function goPosition()
				local char = player.Character
				if char and char:FindFirstChild("HumanoidRootPart") and savedCFrame then
					char.HumanoidRootPart.CFrame = savedCFrame
				end
			end

			if isMobileMode then
				local tpGui = Instance.new("ScreenGui")
				tpGui.Name = "TPBtnGui"
				tpGui.ResetOnSpawn = false
				tpGui.Parent = pGui

				local tpContainer = Instance.new("Frame")
				tpContainer.Name = "TPPairContainer"
				tpContainer.Size = UDim2.new(0, 154, 0, 58)
				tpContainer.AnchorPoint = Vector2.new(0.5, 0.5)
				tpContainer.Position = UDim2.new(0.65, 0, 0.65, 0)
				tpContainer.BackgroundTransparency = 1
				tpContainer.Parent = tpGui
				applyScale(tpContainer, true)

				btnSave = Instance.new("TextButton")
				btnSave.Name = "TPSaveBtn"
				btnSave.Size = UDim2.new(0, 68, 0, 58)
				btnSave.Position = UDim2.new(0, 0, 0, 0)
				btnSave.Parent = tpContainer
				styleFloatingButton(btnSave, "Save")
				btnSave.TextSize = 16

				local btnGo = Instance.new("TextButton")
				btnGo.Name = "TPGoBtn"
				btnGo.Size = UDim2.new(0, 68, 0, 58)
				btnGo.Position = UDim2.new(0, 86, 0, 0)
				btnGo.Parent = tpContainer
				styleFloatingButton(btnGo, "Go")
				btnGo.TextSize = 16

				ActiveConnections.TPDrag = attachSharedDrag(tpContainer, {btnSave, btnGo}, {savePosition, goPosition})
			end

			ActiveConnections.TP = UserInputService.InputBegan:Connect(function(input, gameProcessed)
				if gameProcessed then return end
				if input.KeyCode == Enum.KeyCode.T then
					savePosition()
				elseif input.KeyCode == Enum.KeyCode.Y then
					goPosition()
				end
			end)

			if isMobileMode then
				showPopupMessage("Teleporte Ativado\nSave: Salvar Posição | Go: Teleportar", 5, 0.5)
			else
				showPopupMessage("Teleporte Ativado\nT: Salvar Posição atual | Y: Teleportar", 5, 0.5)
			end
		else
			if ActiveConnections.TP then ActiveConnections.TP:Disconnect() ActiveConnections.TP = nil end
			for _, c in ipairs(ActiveConnections.TPDrag) do c:Disconnect() end
			ActiveConnections.TPDrag = {}
			if pGui:FindFirstChild("TPBtnGui") then pGui.TPBtnGui:Destroy() end
		end

	elseif id == "4" then
		if isActive then
			local Settings = {
				FillColor = Color3.fromRGB(150, 50, 255),
				OutlineColor = Color3.fromRGB(255, 255, 255),
				FillTransparency = 0.5,
				OutlineTransparency = 0,
			}

			if ActiveConnections.ESP.Highlights then
				for _, h in pairs(ActiveConnections.ESP.Highlights) do
					if h and h.Parent then h:Destroy() end
				end
			end
			if ActiveConnections.ESP.Connections then
				for _, c in pairs(ActiveConnections.ESP.Connections) do
					if c then c:Disconnect() end
				end
			end
			ActiveConnections.ESP = {Highlights = {}, Connections = {}}

			local function AddHighlight(targetPlayer)
				if targetPlayer == player then return end

				local function ApplyToCharacter(character)
					if not character or not character.Parent then return end
					local old = character:FindFirstChild("ESPHighlight")
					if old then old:Destroy() end

					local highlight = Instance.new("Highlight")
					highlight.Name = "ESPHighlight"
					highlight.Adornee = character
					highlight.FillColor = Settings.FillColor
					highlight.OutlineColor = Settings.OutlineColor
					highlight.FillTransparency = Settings.FillTransparency
					highlight.OutlineTransparency = Settings.OutlineTransparency
					highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					highlight.Parent = character

					table.insert(ActiveConnections.ESP.Highlights, highlight)
				end

				if targetPlayer.Character then ApplyToCharacter(targetPlayer.Character) end
				local conn = targetPlayer.CharacterAdded:Connect(function(char)
					task.wait(0.1)
					if states["4"] then
						ApplyToCharacter(char)
					end
				end)
				table.insert(ActiveConnections.ESP.Connections, conn)
			end

			local addedConn = Players.PlayerAdded:Connect(function(p)
				if states["4"] then
					AddHighlight(p)
				end
			end)
			table.insert(ActiveConnections.ESP.Connections, addedConn)
			local espTable = ActiveConnections.ESP
			local scannedSinceYield = 0
			for _, p in ipairs(Players:GetPlayers()) do
				AddHighlight(p)
				scannedSinceYield = scannedSinceYield + 1
				if scannedSinceYield >= 6 then
					scannedSinceYield = 0
					task.wait(0.03)
					if not states["4"] or ActiveConnections.ESP ~= espTable then return end
				end
			end
		else
			if ActiveConnections.ESP.Highlights then
				for _, highlight in pairs(ActiveConnections.ESP.Highlights) do
					if highlight and highlight.Parent then highlight:Destroy() end
				end
			end
			if ActiveConnections.ESP.Connections then
				for _, conn in pairs(ActiveConnections.ESP.Connections) do
					if conn then conn:Disconnect() end
				end
			end
			ActiveConnections.ESP = {Highlights = {}, Connections = {}}
		end

	elseif id == "5" then
		if isActive then
			if not ActiveConnections.OriginalLighting then
				ActiveConnections.OriginalLighting = {
					Brightness = Lighting.Brightness,
					ClockTime = Lighting.ClockTime,
					FogEnd = Lighting.FogEnd,
					FogStart = Lighting.FogStart,
					GlobalShadows = Lighting.GlobalShadows,
					Ambient = Lighting.Ambient,
					OutdoorAmbient = Lighting.OutdoorAmbient
				}
				local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
				if atmosphere then
					ActiveConnections.OriginalLighting.AtmosphereDensity = atmosphere.Density
				end
			end

			local currentClockTime = 14
			ActiveConnections.FullBright = true
			ActiveConnections.FullBrightConnections = {}

			local screenGui = Instance.new("ScreenGui")
			screenGui.Name = "TimeSliderGui"
			screenGui.ResetOnSpawn = false
			screenGui.Parent = pGui

			local frame = Instance.new("Frame", screenGui)
			frame.Size = UDim2.new(0, 300, 0, 80)
			frame.AnchorPoint = Vector2.new(0.5, 0)
			frame.Position = UDim2.new(0.5, 0, 0, math.floor(20 * currentScale))
			frame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
			frame.BackgroundTransparency = 0.3
			frame.Active = true
			frame.Draggable = true
			applyScale(frame)

			local corner = Instance.new("UICorner", frame)
			corner.CornerRadius = UDim.new(0, 12)
			local stroke = Instance.new("UIStroke", frame)
			stroke.Color = Color3.fromRGB(100, 40, 180)
			stroke.Thickness = 1

			local titleLabel = Instance.new("TextLabel", frame)
			titleLabel.Size = UDim2.new(1, 0, 0.4, 0)
			titleLabel.Position = UDim2.new(0, 0, 0.1, 0)
			titleLabel.BackgroundTransparency = 1
			titleLabel.Text = "Horário: 14h"
			titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			titleLabel.Font = Enum.Font.GothamBold
			titleLabel.TextSize = 18

			local barBg = Instance.new("TextButton", frame)
			barBg.Size = UDim2.new(0.8, 0, 0.2, 0)
			barBg.Position = UDim2.new(0.1, 0, 0.6, 0)
			barBg.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
			barBg.Text = ""
			barBg.AutoButtonColor = false
			local barCorner = Instance.new("UICorner", barBg)
			barCorner.CornerRadius = UDim.new(1, 0)

			local fill = Instance.new("Frame", barBg)
			fill.Size = UDim2.new(14 / 24, 0, 1, 0)
			fill.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
			local fillCorner = Instance.new("UICorner", fill)
			fillCorner.CornerRadius = UDim.new(1, 0)

			local whiteAmbient = Color3.fromRGB(255, 255, 255)
			local function applyBright()
				if not ActiveConnections.FullBright then return end
				if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end
				if Lighting.ClockTime ~= currentClockTime then Lighting.ClockTime = currentClockTime end
				if Lighting.FogEnd ~= 100000 then Lighting.FogEnd = 100000 end
				if Lighting.FogStart ~= 100000 then Lighting.FogStart = 100000 end
				if Lighting.GlobalShadows ~= false then Lighting.GlobalShadows = false end
				if Lighting.Ambient ~= whiteAmbient then Lighting.Ambient = whiteAmbient end
				if Lighting.OutdoorAmbient ~= whiteAmbient then Lighting.OutdoorAmbient = whiteAmbient end
				local atm = Lighting:FindFirstChildOfClass("Atmosphere")
				if atm and atm.Density ~= 0 then atm.Density = 0 end
			end

			local dragging = false

			local function updateSlider(input)
				local barPos = barBg.AbsolutePosition.X
				local barSize = barBg.AbsoluteSize.X
				if barSize <= 0 then return end
				local mousePos = input.Position.X
				local percent = math.clamp((mousePos - barPos) / barSize, 0, 1)
				local hours = math.floor(percent * 24 + 0.5)
				percent = hours / 24
				fill.Size = UDim2.new(percent, 0, 1, 0)
				currentClockTime = hours
				titleLabel.Text = "Horário: " .. hours .. "h"
				applyBright()
			end

			local c1 = barBg.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					updateSlider(input)
				end
			end)

			local c2 = UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)

			local c3 = UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					updateSlider(input)
				end
			end)

			table.insert(ActiveConnections.FullBrightConnections, c1)
			table.insert(ActiveConnections.FullBrightConnections, c2)
			table.insert(ActiveConnections.FullBrightConnections, c3)

			applyBright()

			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("Brightness"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("ClockTime"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("FogEnd"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("FogStart"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("GlobalShadows"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("Ambient"):Connect(applyBright))
			table.insert(ActiveConnections.FullBrightConnections, Lighting:GetPropertyChangedSignal("OutdoorAmbient"):Connect(applyBright))
			local function watchAtmosphere(atm)
				if atm and atm:IsA("Atmosphere") then
					table.insert(ActiveConnections.FullBrightConnections, atm:GetPropertyChangedSignal("Density"):Connect(applyBright))
					applyBright()
				end
			end
			watchAtmosphere(Lighting:FindFirstChildOfClass("Atmosphere"))
			table.insert(ActiveConnections.FullBrightConnections, Lighting.ChildAdded:Connect(watchAtmosphere))
		else
			ActiveConnections.FullBright = false

			if ActiveConnections.FullBrightLoop then
				ActiveConnections.FullBrightLoop:Disconnect()
				ActiveConnections.FullBrightLoop = nil
			end

			if ActiveConnections.FullBrightConnections then
				for _, c in pairs(ActiveConnections.FullBrightConnections) do c:Disconnect() end
				ActiveConnections.FullBrightConnections = nil
			end

			if pGui:FindFirstChild("TimeSliderGui") then
				pGui.TimeSliderGui:Destroy()
			end

			if ActiveConnections.OriginalLighting then
				Lighting.Brightness = ActiveConnections.OriginalLighting.Brightness
				Lighting.ClockTime = ActiveConnections.OriginalLighting.ClockTime
				Lighting.FogEnd = ActiveConnections.OriginalLighting.FogEnd
				Lighting.FogStart = ActiveConnections.OriginalLighting.FogStart
				Lighting.GlobalShadows = ActiveConnections.OriginalLighting.GlobalShadows
				Lighting.Ambient = ActiveConnections.OriginalLighting.Ambient
				Lighting.OutdoorAmbient = ActiveConnections.OriginalLighting.OutdoorAmbient

				local atm = Lighting:FindFirstChildOfClass("Atmosphere")
				if atm and ActiveConnections.OriginalLighting.AtmosphereDensity then
					atm.Density = ActiveConnections.OriginalLighting.AtmosphereDensity
				end

				ActiveConnections.OriginalLighting = nil
			end
		end

	elseif id == "7" and not isMobileMode then
		if isActive then
			local mouse = player:GetMouse()
			local highlight = Instance.new("Highlight")
			highlight.Name = "BToolHover"
			highlight.FillColor = Color3.fromRGB(150, 50, 255)
			highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
			highlight.FillTransparency = 0.5
			highlight.OutlineTransparency = 0
			highlight.Parent = pGui

			ActiveConnections.BTool.Highlight = highlight

			ActiveConnections.BTool.Connections["Hover"] = RunService.RenderStepped:Connect(function()
				if not highlight or not highlight.Parent then return end
				local target = mouse and mouse.Target
				if target and target:IsA("BasePart") and not (player.Character and target:IsDescendantOf(player.Character)) then
					highlight.Adornee = target
				else
					highlight.Adornee = nil
				end
			end)

			ActiveConnections.BTool.Connections["Click"] = mouse.Button1Down:Connect(function()
				local target = mouse and mouse.Target
				if target and target:IsA("BasePart") and not (player.Character and target:IsDescendantOf(player.Character)) and not
				ActiveConnections.BTool.ModifiedParts[target] then
					local originalTransparency = target.Transparency
					local originalCanCollide = target.CanCollide
					ActiveConnections.BTool.ModifiedParts[target] = true

					target.Transparency = 0.3
					target.CanCollide = false

					task.delay(5, function()
						if target and target.Parent then
							target.Transparency = originalTransparency
							target.CanCollide = originalCanCollide
						end
						ActiveConnections.BTool.ModifiedParts[target] = nil
					end)
				end
			end)
		else
			if ActiveConnections.BTool.Highlight then
				ActiveConnections.BTool.Highlight:Destroy()
				ActiveConnections.BTool.Highlight = nil
			end
			for _, conn in pairs(ActiveConnections.BTool.Connections) do conn:Disconnect() end
			ActiveConnections.BTool.Connections = {}
		end

	elseif id == "9" and not isMobileMode then
		if isActive then
			local power = 100
			local mouse = player:GetMouse()
			ActiveConnections.Telekinesis.Target = nil
			ActiveConnections.Telekinesis.Holding = false

			local clickConn = mouse.Button1Down:Connect(function()
				if ActiveConnections.Telekinesis.Target then
					ActiveConnections.Telekinesis.Holding = false
					mouse.TargetFilter = nil
					local t = ActiveConnections.Telekinesis.Target
					if t and t.Parent then
						if t:FindFirstChild("TelekinesisForce") then t.TelekinesisForce:Destroy() end
						if t:FindFirstChild("TelekinesisGyro") then t.TelekinesisGyro:Destroy() end
					end
					ActiveConnections.Telekinesis.Target = nil
				else
					local target = mouse and mouse.Target
					if target and target:IsA("BasePart") and not target.Anchored then
						ActiveConnections.Telekinesis.Target = target
						ActiveConnections.Telekinesis.Holding = true
						if target.Parent and target.Parent:IsA("Model") then
							mouse.TargetFilter = target.Parent
						else
							mouse.TargetFilter = target
						end
						target.CanCollide = true

						local bv = target:FindFirstChild("TelekinesisForce") or Instance.new("BodyVelocity")
						bv.Name = "TelekinesisForce"
						bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
						bv.Velocity = Vector3.new(0, 0, 0)
						bv.Parent = target

						local bg = target:FindFirstChild("TelekinesisGyro") or Instance.new("BodyGyro")
						bg.Name = "TelekinesisGyro"
						bg.MaxForce = Vector3.new(9e9, 9e9, 9e9)
						bg.P = 3000
						bg.CFrame = target.CFrame
						bg.Parent = target
					end
				end
			end)

			local loopConn = RunService.RenderStepped:Connect(function()
				local target = ActiveConnections.Telekinesis.Target
				local holding = ActiveConnections.Telekinesis.Holding
				if holding and target and target.Parent and mouse and mouse.Hit then
					local pos = mouse.Hit.Position
					local force = target:FindFirstChild("TelekinesisForce")
					local gyro = target:FindFirstChild("TelekinesisGyro")
					if force then force.Velocity = (pos - target.Position) * power end
					if gyro then gyro.CFrame = target.CFrame end
				else
					ActiveConnections.Telekinesis.Holding = false
				end
			end)
			table.insert(ActiveConnections.Telekinesis.Connections, clickConn)
			table.insert(ActiveConnections.Telekinesis.Connections, loopConn)
		else
			for _, conn in pairs(ActiveConnections.Telekinesis.Connections) do conn:Disconnect() end
			ActiveConnections.Telekinesis.Connections = {}
			local t = ActiveConnections.Telekinesis.Target
			if t and t.Parent then
				if t:FindFirstChild("TelekinesisForce") then t.TelekinesisForce:Destroy() end
				if t:FindFirstChild("TelekinesisGyro") then t.TelekinesisGyro:Destroy() end
			end
			pcall(function() player:GetMouse().TargetFilter = nil end)
			ActiveConnections.Telekinesis.Target = nil
			ActiveConnections.Telekinesis.Holding = false
		end

	elseif id == "0" then
		if isActive then
			local cam = Workspace.CurrentCamera
			if not cam then
				states[id] = false
				return
			end
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")

			if hrp then hrp.Anchored = true end

			local oldFc = Workspace:FindFirstChild("DevHender_Freecam")
			if oldFc then oldFc:Destroy() end

			local fcPart = Instance.new("Part")
			fcPart.Name = "DevHender_Freecam"
			fcPart.Size = Vector3.new(1, 1, 1)
			fcPart.Transparency = 1
			fcPart.CanCollide = false
			fcPart.Anchored = true
			fcPart.CFrame = cam.CFrame
			fcPart.Parent = Workspace

			cam.CameraSubject = fcPart

			ActiveConnections.FreeCam = { Part = fcPart, Keys = {}, Connections = {} }

			local c1 = UserInputService.InputBegan:Connect(function(input, gpe)
				if not gpe and ActiveConnections.FreeCam then
					ActiveConnections.FreeCam.Keys[input.KeyCode] = true
				end
			end)
			local c2 = UserInputService.InputEnded:Connect(function(input, gpe)
				if not gpe and ActiveConnections.FreeCam then
					ActiveConnections.FreeCam.Keys[input.KeyCode] = nil
				end
			end)

			local c3 = RunService.RenderStepped:Connect(function()
				local currentCam = Workspace.CurrentCamera
				if not currentCam or not fcPart or not fcPart.Parent or not ActiveConnections.FreeCam then return end

				local move = Vector3.new(0, 0, 0)
				local keys = ActiveConnections.FreeCam.Keys
				local moveVec = isMobileMode and getMoveVector() or Vector3.new(0, 0, 0)

				if moveVec.Magnitude > 0 then
					move = (currentCam.CFrame.LookVector * -moveVec.Z) + (currentCam.CFrame.RightVector * moveVec.X)
				else
					if keys[Enum.KeyCode.W] then move = move + currentCam.CFrame.LookVector end
					if keys[Enum.KeyCode.S] then move = move - currentCam.CFrame.LookVector end
					if keys[Enum.KeyCode.A] then move = move - currentCam.CFrame.RightVector end
					if keys[Enum.KeyCode.D] then move = move + currentCam.CFrame.RightVector end
					if not isMobileMode then
						if keys[Enum.KeyCode.E] then move = move + Vector3.new(0, 1, 0) end
						if keys[Enum.KeyCode.Q] then move = move - Vector3.new(0, 1, 0) end
					end
				end

				local speed = keys[Enum.KeyCode.LeftShift] and 3 or 1
				fcPart.Position = fcPart.Position + (move * speed)
			end)

			table.insert(ActiveConnections.FreeCam.Connections, c1)
			table.insert(ActiveConnections.FreeCam.Connections, c2)
			table.insert(ActiveConnections.FreeCam.Connections, c3)

			if isMobileMode then
				showPopupMessage("FreeCam Ativada\nUse o analógico para mover nos 4 lados", 5, 0.12)
			else
				showPopupMessage("FreeCam Ativada\nWASD mover | Q Descer | E Subir", 5, 0.12)
			end
		else
			if ActiveConnections.FreeCam then
				for _, conn in pairs(ActiveConnections.FreeCam.Connections) do conn:Disconnect() end
				if ActiveConnections.FreeCam.Part and ActiveConnections.FreeCam.Part.Parent then
					ActiveConnections.FreeCam.Part:Destroy()
				end
				ActiveConnections.FreeCam = nil
			end

			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			if hrp then hrp.Anchored = false end

			if hum and Workspace.CurrentCamera then
				Workspace.CurrentCamera.CameraSubject = hum
			end
		end

	elseif id == "comma" and isMobileMode then
		if isActive then
			local propGui = pGui:FindFirstChild("PropBtnGui") or Instance.new("ScreenGui")
			propGui.Name = "PropBtnGui"
			propGui.ResetOnSpawn = false
			propGui.Parent = pGui

			local propLabel = propGui:FindFirstChild("PropLabel") or Instance.new("TextLabel")
			propLabel.Name = "PropLabel"
			propLabel.AnchorPoint = Vector2.new(1, 1)
			propLabel.Size = UDim2.new(0, 180, 0, 45)
			propLabel.Position = UDim2.new(1, math.floor(-20 * currentScale), 1, math.floor(-68 * currentScale))
			propLabel.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
			propLabel.BackgroundTransparency = 0.3
			propLabel.TextColor3 = Color3.fromRGB(150, 50, 255)
			propLabel.TextScaled = true
			propLabel.Font = Enum.Font.GothamBold
			propLabel.Parent = propGui
			applyScale(propLabel)

			local propCorner = propLabel:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", propLabel)
			propCorner.CornerRadius = UDim.new(0, 8)

			local propStroke = propLabel:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", propLabel)
			propStroke.Color = Color3.fromRGB(100, 40, 180)
			propStroke.Thickness = 1

			local function updatePropUI()
				floatingBtnZoom = math.clamp(math.floor(floatingBtnZoom * 100 + 0.5) / 100, 0.5, 2.5)
				if getgenv then
					getgenv().DevHubFloatingZoom = floatingBtnZoom
				end
				propLabel.Text = "PROP: " .. math.floor(floatingBtnZoom * 100 + 0.5) .. "%"
				updateAllScales()
			end

			local function increaseProp()
				floatingBtnZoom = floatingBtnZoom + 0.15
				updatePropUI()
			end

			local function decreaseProp()
				floatingBtnZoom = floatingBtnZoom - 0.15
				updatePropUI()
			end

			local pairContainer = Instance.new("Frame")
			pairContainer.Name = "PropPairContainer"
			pairContainer.Size = UDim2.new(0, 134, 0, 58)
			pairContainer.AnchorPoint = Vector2.new(0.5, 0.5)
			pairContainer.Position = UDim2.new(0.5, 0, 0.88, 0)
			pairContainer.BackgroundTransparency = 1
			pairContainer.Parent = propGui
			applyScale(pairContainer, true)

			local btnMinus = Instance.new("TextButton")
			btnMinus.Name = "PropMinusBtn"
			btnMinus.Size = UDim2.new(0, 58, 0, 58)
			btnMinus.Position = UDim2.new(0, 0, 0, 0)
			btnMinus.Parent = pairContainer
			styleFloatingButton(btnMinus, "-")
			btnMinus.TextSize = 26

			local btnPlus = Instance.new("TextButton")
			btnPlus.Name = "PropPlusBtn"
			btnPlus.Size = UDim2.new(0, 58, 0, 58)
			btnPlus.Position = UDim2.new(0, 76, 0, 0)
			btnPlus.Parent = pairContainer
			styleFloatingButton(btnPlus, "+")
			btnPlus.TextSize = 26

			ActiveConnections.PropDrag = attachSharedDrag(pairContainer, {btnMinus, btnPlus}, {decreaseProp, increaseProp})

			updatePropUI()
			showPopupMessage("Proporção Ativada\nUse + e - para ajustar o tamanho dos botões flutuantes", 5, 0.5)
		else
			for _, c in ipairs(ActiveConnections.PropDrag) do c:Disconnect() end
			ActiveConnections.PropDrag = {}
			if pGui:FindFirstChild("PropBtnGui") then pGui.PropBtnGui:Destroy() end
		end
	end
end

local function createButton(id, label, order, isWide)
	states[id] = false
	local container = Instance.new("Frame")
	container.BackgroundTransparency = 1
	container.LayoutOrder = order
	container.Parent = GridFrame

	local circleBtn = Instance.new("TextButton")
	circleBtn.Name = "Btn_" .. id
	circleBtn.Parent = container

	local isEmpty = (label == "Empty")

	if isEmpty then
		circleBtn.BackgroundColor3 = Color3.fromRGB(15, 10, 25)
	else
		circleBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	end

	circleBtn.BackgroundTransparency = 0

	if isWide then
		circleBtn.Size = UDim2.new(0, 125, 0, 55)
		circleBtn.Position = UDim2.new(0, 2.5, 0, 0)
		circleBtn.AnchorPoint = Vector2.new(0, 0)
	else
		circleBtn.Size = UDim2.new(0, 55, 0, 55)
		circleBtn.Position = UDim2.new(0.5, 0, 0, 0)
		circleBtn.AnchorPoint = Vector2.new(0.5, 0)
	end

	circleBtn.Font = Enum.Font.GothamBold
	circleBtn.Text = (id == "comma") and "," or id

	if isEmpty then
		circleBtn.TextColor3 = Color3.fromRGB(80, 50, 110)
	else
		circleBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
	end

	circleBtn.TextSize = 24
	circleBtn.AutoLocalize = false
	setButtonLoading(circleBtn)

	local circleCorner = Instance.new("UICorner")
	circleCorner.CornerRadius = UDim.new(0, 12)
	circleCorner.Parent = circleBtn

	local labelTxt = Instance.new("TextLabel")
	labelTxt.Parent = container
	labelTxt.BackgroundTransparency = 1
	if isWide then
		labelTxt.Position = UDim2.new(0, 2.5, 0, 60)
		labelTxt.Size = UDim2.new(0, 125, 0, 20)
	else
		labelTxt.Position = UDim2.new(0, 0, 0, 60)
		labelTxt.Size = UDim2.new(1, 0, 0, 20)
	end
	labelTxt.Font = Enum.Font.GothamMedium
	labelTxt.Text = label

	if isEmpty then
		labelTxt.TextColor3 = Color3.fromRGB(100, 70, 130)
	else
		labelTxt.TextColor3 = Color3.fromRGB(220, 180, 255)
	end

	labelTxt.TextSize = 12
	labelTxt.AutoLocalize = false

	buttons[id] = {Circle = circleBtn}

	if not isEmpty then
		circleBtn.MouseButton1Click:Connect(function()
			toggleButton(id)
		end)
	end
end

local function createSpacer(order)
	local spacer = Instance.new("Frame")
	spacer.BackgroundTransparency = 1
	spacer.LayoutOrder = order
	spacer.Parent = GridFrame
end

task.wait(0.3)
if not ScreenGui.Parent then return end
pcall(function()
	createButton("7", isMobileMode and "Empty" or "BTools", 1)
	createButton("8", "Empty", 2)
	createButton("9", isMobileMode and "Empty" or "Telecinese", 3)
end)

task.wait(0.3)
if not ScreenGui.Parent then return end
pcall(function()
	createButton("4", "ESP", 4)
	createButton("5", "FullBright", 5)
	createButton("6", "Empty", 6)
end)

task.wait(0.3)
if not ScreenGui.Parent then return end
pcall(function()
	createButton("1", "Speed", 7)
	createButton("2", "Noclip", 8)
	createButton("3", "TP", 9)
end)

task.wait(0.3)
if not ScreenGui.Parent then return end
pcall(function()
	createButton("0", "FreeCam", 10, true)
	createSpacer(11)
	createButton("comma", isMobileMode and "Proporção" or "Empty", 12)
end)

trackConn(UserInputService.InputBegan:Connect(function(input, gpe)
	if not gpe then
		local code = input.KeyCode

		if MainFrameUI and MainFrameUI.Parent and MainFrameUI.Visible then
			if code == Enum.KeyCode.KeypadOne then toggleButton("1") end
			if code == Enum.KeyCode.KeypadTwo then toggleButton("2") end
			if code == Enum.KeyCode.KeypadThree then toggleButton("3") end
			if code == Enum.KeyCode.KeypadFour then toggleButton("4") end
			if code == Enum.KeyCode.KeypadFive then toggleButton("5") end
			if not isMobileMode and code == Enum.KeyCode.KeypadSeven then toggleButton("7") end
			if not isMobileMode and code == Enum.KeyCode.KeypadNine then toggleButton("9") end
			if code == Enum.KeyCode.KeypadZero then toggleButton("0") end
			if isMobileMode and (code == Enum.KeyCode.KeypadPeriod or code == Enum.KeyCode.Comma) then toggleButton("comma") end
		end
	end
end))

local function cleanupHub()
	for id, active in pairs(states) do
		if active then
			pcall(toggleButton, id)
		end
	end

	if antiAfkConn then
		pcall(function() antiAfkConn:Disconnect() end)
		antiAfkConn = nil
	end

	for i = #GlobalConnections, 1, -1 do
		local conn = GlobalConnections[i]
		if conn then
			pcall(function() conn:Disconnect() end)
		end
		GlobalConnections[i] = nil
	end
end

if getgenv then
	getgenv().DevHubCleanup = cleanupHub
end
_G.DevHubCleanup = cleanupHub
pcall(releaseLoadingButtons)
