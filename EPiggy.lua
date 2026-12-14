local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local LogService = game:GetService("LogService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local pGui = LocalPlayer:WaitForChild("PlayerGui")

if getgenv and type(getgenv().EPiggyCleanup) == "function" then
	pcall(getgenv().EPiggyCleanup)
elseif type(_G.EPiggyCleanup) == "function" then
	pcall(_G.EPiggyCleanup)
end

for _, gui in pairs(pGui:GetChildren()) do
	if gui.Name == "MiniHub_Hender" then
		gui:Destroy()
	end
end

local GlobalConnections = {}
local activeItemESPs = {}
local activeBotHighlights = {}

local function trackConn(conn)
	if conn then
		table.insert(GlobalConnections, conn)
	end
	return conn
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
local registeredScales = {}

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

local function applyScale(uiElement)
	local uiScale = uiElement:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	uiScale.Scale = currentScale
	uiScale.Parent = uiElement
	table.insert(registeredScales, uiScale)
	return uiScale
end

local function updateAllScales()
	currentScale = getScreenScale()
	for i = #registeredScales, 1, -1 do
		local s = registeredScales[i]
		if s and s.Parent then
			s.Scale = currentScale
		else
			table.remove(registeredScales, i)
		end
	end
end

currentScale = getScreenScale()
if Workspace.CurrentCamera then
	trackConn(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateAllScales))
end

local function attachDragAndClick(containerFrame, clickButton, onClickCallback)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false

	trackConn(clickButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragInput = input
			dragStart = input.Position
			startPos = containerFrame.Position
			moved = false
		end
	end))

	trackConn(clickButton.InputEnded:Connect(function(input)
		if input == dragInput then
			dragging = false
			if not moved and onClickCallback then
				onClickCallback()
			end
			dragInput = nil
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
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
	end))
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MiniHub_Hender"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = pGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
MainFrame.BackgroundTransparency = 0.3
MainFrame.BorderSizePixel = 0
MainFrame.AnchorPoint = Vector2.new(1, 1)
MainFrame.Position = UDim2.new(1, math.floor(-15 * currentScale), 1, math.floor(-15 * currentScale))
MainFrame.Size = isMobileMode and UDim2.new(0, 230, 0, 265) or UDim2.new(0, 230, 0, 236)
MainFrame.Active = true
MainFrame.Draggable = true
applyScale(MainFrame)

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(100, 40, 180)
UIStroke.Thickness = 1
UIStroke.Transparency = 0.5
UIStroke.Parent = MainFrame

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 15)
UICorner.Parent = MainFrame

local ButtonsParent = MainFrame

if isMobileMode then
	local MainMinBtn = Instance.new("TextButton")
	MainMinBtn.Name = "Btn_MinimizeMain"
	MainMinBtn.Size = UDim2.new(0, 26, 0, 22)
	MainMinBtn.Position = UDim2.new(1, -10, 0, 7)
	MainMinBtn.AnchorPoint = Vector2.new(1, 0)
	MainMinBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	MainMinBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
	MainMinBtn.Text = "—"
	MainMinBtn.Font = Enum.Font.GothamBold
	MainMinBtn.TextSize = 13
	MainMinBtn.AutoButtonColor = false
	MainMinBtn.ZIndex = 5
	MainMinBtn.Parent = MainFrame

	local MainMinCorner = Instance.new("UICorner")
	MainMinCorner.CornerRadius = UDim.new(0, 6)
	MainMinCorner.Parent = MainMinBtn

	local MainMinStroke = Instance.new("UIStroke")
	MainMinStroke.Color = Color3.fromRGB(100, 40, 180)
	MainMinStroke.Thickness = 1
	MainMinStroke.Transparency = 0.4
	MainMinStroke.Parent = MainMinBtn

	local ButtonsContainer = Instance.new("Frame")
	ButtonsContainer.Name = "ButtonsContainer"
	ButtonsContainer.Size = UDim2.new(1, 0, 1, -28)
	ButtonsContainer.Position = UDim2.new(0, 0, 0, 28)
	ButtonsContainer.BackgroundTransparency = 1
	ButtonsContainer.Parent = MainFrame
	ButtonsParent = ButtonsContainer

	local MiniMainContainer = Instance.new("Frame")
	MiniMainContainer.Name = "MiniMainContainer"
	MiniMainContainer.Size = UDim2.new(0, 62, 0, 62)
	MiniMainContainer.AnchorPoint = Vector2.new(1, 1)
	MiniMainContainer.Position = UDim2.new(1, math.floor(-15 * currentScale), 1, math.floor(-15 * currentScale))
	MiniMainContainer.BackgroundTransparency = 1
	MiniMainContainer.Visible = false
	MiniMainContainer.Parent = ScreenGui
	applyScale(MiniMainContainer)

	local MiniMainBtn = Instance.new("TextButton")
	MiniMainBtn.Name = "MiniMainBtn"
	MiniMainBtn.Size = UDim2.new(1, 0, 1, 0)
	MiniMainBtn.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
	MiniMainBtn.BackgroundTransparency = 0.15
	MiniMainBtn.RichText = true
	MiniMainBtn.Text = "<font color='rgb(160, 60, 255)'>E</font><font color='rgb(255, 105, 180)'>Piggy</font>"
	MiniMainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MiniMainBtn.Font = Enum.Font.GothamBold
	MiniMainBtn.TextSize = 15
	MiniMainBtn.AutoButtonColor = false
	MiniMainBtn.Parent = MiniMainContainer

	local MiniMainCorner = Instance.new("UICorner")
	MiniMainCorner.CornerRadius = UDim.new(0, 12)
	MiniMainCorner.Parent = MiniMainBtn

	local MiniMainStroke = Instance.new("UIStroke")
	MiniMainStroke.Color = Color3.fromRGB(100, 40, 180)
	MiniMainStroke.Thickness = 1.5
	MiniMainStroke.Parent = MiniMainBtn

	MainMinBtn.MouseButton1Click:Connect(function()
		MainFrame.Visible = false
		MiniMainContainer.Visible = true
	end)

	attachDragAndClick(MiniMainContainer, MiniMainBtn, function()
		MiniMainContainer.Visible = false
		MainFrame.Visible = true
	end)
end

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = ButtonsParent
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
UIListLayout.Padding = UDim.new(0, isMobileMode and 12 or 14)

local states = {BotESP = false, ItemAutoTP = false, BotTP = false}
local buttons = {}
local ActiveConnections = {BotESP = nil, AutoStart = nil, AutoStartFog = nil, ItemAutoTP = {}, BotTPLoop = false, BotTPFreeze = nil}

local ItemMainFrame = Instance.new("Frame")
ItemMainFrame.Name = "ItemAutoTPPanel"
ItemMainFrame.Parent = ScreenGui
ItemMainFrame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
ItemMainFrame.BackgroundTransparency = 0.3
ItemMainFrame.BorderSizePixel = 0
ItemMainFrame.AnchorPoint = Vector2.new(0, 1)
ItemMainFrame.Position = UDim2.new(0, math.floor(15 * currentScale), 1, math.floor(-15 * currentScale))
ItemMainFrame.Size = UDim2.new(0, 840, 0, 305)
ItemMainFrame.Active = true
ItemMainFrame.Draggable = true
ItemMainFrame.Visible = false
applyScale(ItemMainFrame)

local ItemMainStroke = Instance.new("UIStroke")
ItemMainStroke.Color = Color3.fromRGB(100, 40, 180)
ItemMainStroke.Thickness = 1
ItemMainStroke.Transparency = 0.5
ItemMainStroke.Parent = ItemMainFrame

local ItemMainCorner = Instance.new("UICorner")
ItemMainCorner.CornerRadius = UDim.new(0, 15)
ItemMainCorner.Parent = ItemMainFrame

local ItemTitle = Instance.new("TextLabel")
ItemTitle.Size = UDim2.new(1, 0, 0, 40)
ItemTitle.BackgroundTransparency = 1
ItemTitle.BorderSizePixel = 0
ItemTitle.Text = ""
ItemTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
ItemTitle.Font = Enum.Font.GothamBold
ItemTitle.TextSize = 14
ItemTitle.Parent = ItemMainFrame

local MiniItemContainer = nil
if isMobileMode then
	local ItemMinBtn = Instance.new("TextButton")
	ItemMinBtn.Name = "ItemMinBtn"
	ItemMinBtn.Size = UDim2.new(0, 28, 0, 25)
	ItemMinBtn.Position = UDim2.new(0, 10, 0, 7)
	ItemMinBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	ItemMinBtn.BorderSizePixel = 0
	ItemMinBtn.Text = "—"
	ItemMinBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
	ItemMinBtn.Font = Enum.Font.GothamBold
	ItemMinBtn.TextSize = 13
	ItemMinBtn.AutoButtonColor = false
	ItemMinBtn.ZIndex = 5
	ItemMinBtn.Parent = ItemMainFrame

	local ItemMinBtnCorner = Instance.new("UICorner")
	ItemMinBtnCorner.CornerRadius = UDim.new(0, 6)
	ItemMinBtnCorner.Parent = ItemMinBtn

	local ItemMinBtnStroke = Instance.new("UIStroke")
	ItemMinBtnStroke.Color = Color3.fromRGB(100, 40, 180)
	ItemMinBtnStroke.Thickness = 1
	ItemMinBtnStroke.Transparency = 0.4
	ItemMinBtnStroke.Parent = ItemMinBtn

	MiniItemContainer = Instance.new("Frame")
	MiniItemContainer.Name = "MiniItemContainer"
	MiniItemContainer.Size = UDim2.new(0, 62, 0, 66)
	MiniItemContainer.AnchorPoint = Vector2.new(0, 1)
	MiniItemContainer.Position = UDim2.new(0, math.floor(15 * currentScale), 1, math.floor(-15 * currentScale))
	MiniItemContainer.BackgroundTransparency = 1
	MiniItemContainer.Visible = false
	MiniItemContainer.Parent = ScreenGui
	applyScale(MiniItemContainer)

	local MiniItemBtn = Instance.new("TextButton")
	MiniItemBtn.Name = "MiniItemBtn"
	MiniItemBtn.Size = UDim2.new(1, 0, 1, 0)
	MiniItemBtn.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
	MiniItemBtn.BackgroundTransparency = 0.15
	MiniItemBtn.Text = ""
	MiniItemBtn.AutoButtonColor = false
	MiniItemBtn.Parent = MiniItemContainer

	local MiniItemCorner = Instance.new("UICorner")
	MiniItemCorner.CornerRadius = UDim.new(0, 12)
	MiniItemCorner.Parent = MiniItemBtn

	local MiniItemStroke = Instance.new("UIStroke")
	MiniItemStroke.Color = Color3.fromRGB(100, 40, 180)
	MiniItemStroke.Thickness = 1.5
	MiniItemStroke.Parent = MiniItemBtn

	local MiniItemIcon = Instance.new("ImageLabel")
	MiniItemIcon.Size = UDim2.new(0, 38, 0, 38)
	MiniItemIcon.Position = UDim2.new(0.5, -19, 0, 5)
	MiniItemIcon.BackgroundTransparency = 1
	MiniItemIcon.Image = "rbxthumb://type=Asset&id=87878569899584&w=150&h=150"
	MiniItemIcon.ScaleType = Enum.ScaleType.Fit
	MiniItemIcon.Active = false
	MiniItemIcon.Parent = MiniItemBtn

	local MiniItemLabel = Instance.new("TextLabel")
	MiniItemLabel.Size = UDim2.new(1, 0, 0, 18)
	MiniItemLabel.Position = UDim2.new(0, 0, 1, -20)
	MiniItemLabel.BackgroundTransparency = 1
	MiniItemLabel.Text = "Itens"
	MiniItemLabel.TextColor3 = Color3.fromRGB(200, 150, 255)
	MiniItemLabel.Font = Enum.Font.GothamBold
	MiniItemLabel.TextSize = 13
	MiniItemLabel.Active = false
	MiniItemLabel.Parent = MiniItemBtn

	ItemMinBtn.MouseButton1Click:Connect(function()
		ItemMainFrame.Visible = false
		MiniItemContainer.Visible = true
	end)

	attachDragAndClick(MiniItemContainer, MiniItemBtn, function()
		MiniItemContainer.Visible = false
		ItemMainFrame.Visible = true
	end)
end

local ItemESPBtn = Instance.new("TextButton")
ItemESPBtn.Size = UDim2.new(0, 65, 0, 25)
ItemESPBtn.Position = UDim2.new(1, -150, 0, 7)
ItemESPBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
ItemESPBtn.BorderSizePixel = 0
ItemESPBtn.Text = "ESP: OFF"
ItemESPBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
ItemESPBtn.Font = Enum.Font.GothamBold
ItemESPBtn.TextSize = 10
ItemESPBtn.Parent = ItemMainFrame

local ItemESPBtnCorner = Instance.new("UICorner")
ItemESPBtnCorner.CornerRadius = UDim.new(0, 6)
ItemESPBtnCorner.Parent = ItemESPBtn

local ItemRefreshBtn = Instance.new("TextButton")
ItemRefreshBtn.Size = UDim2.new(0, 70, 0, 25)
ItemRefreshBtn.Position = UDim2.new(1, -75, 0, 7)
ItemRefreshBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
ItemRefreshBtn.BorderSizePixel = 0
ItemRefreshBtn.Text = "Atualizar"
ItemRefreshBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
ItemRefreshBtn.Font = Enum.Font.Gotham
ItemRefreshBtn.TextSize = 11
ItemRefreshBtn.Parent = ItemMainFrame

local ItemRefreshBtnCorner = Instance.new("UICorner")
ItemRefreshBtnCorner.CornerRadius = UDim.new(0, 6)
ItemRefreshBtnCorner.Parent = ItemRefreshBtn

local ItemScrollFrame = Instance.new("ScrollingFrame")
ItemScrollFrame.Size = UDim2.new(1, -16, 1, -60)
ItemScrollFrame.Position = UDim2.new(0, 8, 0, 50)
ItemScrollFrame.BackgroundTransparency = 1
ItemScrollFrame.ScrollBarThickness = 4
ItemScrollFrame.ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255)
ItemScrollFrame.Parent = ItemMainFrame

local ItemUIGridLayout = Instance.new("UIGridLayout")
ItemUIGridLayout.Parent = ItemScrollFrame
ItemUIGridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
ItemUIGridLayout.CellSize = UDim2.new(0, 105, 0, 105)
ItemUIGridLayout.SortOrder = Enum.SortOrder.LayoutOrder

local ItemResizeBtn = Instance.new("TextButton")
ItemResizeBtn.Size = UDim2.new(0, 20, 0, 20)
ItemResizeBtn.Position = UDim2.new(1, -15, 1, -15)
ItemResizeBtn.BackgroundTransparency = 1
ItemResizeBtn.Text = "↘"
ItemResizeBtn.TextColor3 = Color3.fromRGB(180, 110, 255)
ItemResizeBtn.Font = Enum.Font.GothamBold
ItemResizeBtn.TextSize = 18
ItemResizeBtn.ZIndex = 10
ItemResizeBtn.Parent = ItemMainFrame

local itemIsDraggingResize = false
local itemDragStartPos
local itemStartSize
trackConn(ItemResizeBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		itemIsDraggingResize = true
		itemDragStartPos = input.Position
		itemStartSize = Vector2.new(ItemMainFrame.Size.X.Offset, ItemMainFrame.Size.Y.Offset)
	end
end))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if itemIsDraggingResize and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = (input.Position - itemDragStartPos) / currentScale
		local rawWidth = itemStartSize.X + delta.X
		local rawHeight = itemStartSize.Y + delta.Y
		local cols = math.max(1, math.floor((rawWidth - 35) / 115 + 0.5))
		local rows = math.max(1, math.floor((rawHeight - 75) / 115 + 0.5))
		ItemMainFrame.Size = UDim2.new(0, 35 + (cols * 115), 0, 75 + (rows * 115))
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		itemIsDraggingResize = false
	end
end))

local itemColors = {
	["red"] = Color3.fromRGB(255, 0, 0), ["green"] = Color3.fromRGB(0, 255, 0),
	["yellow"] = Color3.fromRGB(255, 255, 0), ["white"] = Color3.fromRGB(255, 255, 255),
	["orange"] = Color3.fromRGB(255, 128, 0), ["purple"] = Color3.fromRGB(170, 0, 255),
	["cyan"] = Color3.fromRGB(0, 255, 255)
}

local itemImages = {
	["whitekey"] = "87878569899584", ["redkey"] = "103223305333900",
	["purplekey"] = "116970325245382", ["orangekey"] = "72917115511475",
	["greenkey"] = "97417819286241", ["bluekey"] = "71767128258149",
	["cyankey"] = "71767128258149", ["yellowkey"] = "89356948785596",
	["plank"] = "102705605684854", ["board"] = "102705605684854",
	["hammer"] = "106934444257255", ["wrench"] = "119938542741789",
	["code"] = "75067846705377", ["gun"] = "77538124384956",
	["pistol"] = "77538124384956", ["ammo"] = "120104796031618",
	["geargreen"] = "96493960851982", ["gearred"] = "89367638414204"
}

local itemUseCoordinates = {
	["redkey"] = { { pos = Vector3.new(34.077164, 81.627243, -74.912277), look = Vector3.new(-0.983126, -0.073990, -0.167298) } },
	["orangekey"] = { { pos = Vector3.new(47.994766, 41.927277, -50.945976), look = Vector3.new(-0.148277, -0.128563, -0.980554) } },
	["yellowkey"] = { { pos = Vector3.new(17.093927, 41.927277, -76.323280), look = Vector3.new(-0.432658, -0.568037, -0.700101) } },
	["greenkey"] = { { pos = Vector3.new(-1.259485, 54.627502, -49.667545), look = Vector3.new(-0.989527, -0.137589, -0.043663) } },
	["cyankey"] = { { pos = Vector3.new(18.726906, 52.549984, 18.495596), look = Vector3.new(0.991648, -0.128517, 0.010838) } },
	["purplekey"] = { { pos = Vector3.new(23.984821, 41.927277, -10.268335), look = Vector3.new(-0.994855, -0.101303, -0.001505) } },
	["whitekey"] = { { pos = Vector3.new(24.264011, 54.632290, -75.541046), look = Vector3.new(0.054916, -0.245177, -0.967922) } },
	["gearred"] = { { pos = Vector3.new(19.045883, 52.549984, 18.302172), look = Vector3.new(-0.965840, -0.258316, -0.020653) } },
	["geargreen"] = { { pos = Vector3.new(19.045883, 52.549984, 18.302172), look = Vector3.new(-0.965840, -0.258316, -0.020653) } },
	["hammer"] = {
		{ pos = Vector3.new(27.536821, 41.927277, -49.699253), look = Vector3.new(0.010628, -0.249588, 0.968294) },
		{ pos = Vector3.new(21.315493, 54.627502, -78.871101), look = Vector3.new(0.009167, -0.137588, -0.990447) },
		{ pos = Vector3.new(21.315493, 54.627502, -78.871101), look = Vector3.new(0.026386, 0.221117, -0.974890) }
	},
	["plank"] = { { pos = Vector3.new(14.166810, 81.627487, -71.763634), look = Vector3.new(-0.010893, -0.518132, 0.855232) } },
	["wrench"] = {
		{ pos = Vector3.new(-5.850616, 81.627243, -60.373707), look = Vector3.new(0.004360, -0.051132, -0.998682) },
		{ pos = Vector3.new(16.252321, 54.627502, -78.942581), look = Vector3.new(0.131719, 0.198854, -0.971137) }
	},
	["code"] = { { pos = Vector3.new(31.000446, 54.627502, -79.881477), look = Vector3.new(0.050571, 0.212264, -0.975903) } }
}

local espEnabled = false
local isCollectingItem = false

local function cleanString(str) return string.gsub(string.lower(str), "[%s_]", "") end

local function getItemSortOrder(name)
	local cleanName = cleanString(name)
	if string.find(cleanName, "redkey") then return 1 end
	if string.find(cleanName, "orangekey") then return 2 end
	if string.find(cleanName, "yellowkey") then return 3 end
	if string.find(cleanName, "greenkey") then return 4 end
	if string.find(cleanName, "bluekey") or string.find(cleanName, "cyankey") then return 5 end
	if string.find(cleanName, "purplekey") then return 6 end
	if string.find(cleanName, "whitekey") then return 7 end
	if string.find(cleanName, "geargreen") or (string.find(cleanName, "gear") and string.find(cleanName, "green")) then return 10 end
	if string.find(cleanName, "gearred") or (string.find(cleanName, "gear") and not string.find(cleanName, "green")) then return 11 end
	if string.find(cleanName, "hammer") then return 12 end
	if string.find(cleanName, "plank") or string.find(cleanName, "board") then return 13 end
	if string.find(cleanName, "wrench") then return 14 end
	if string.find(cleanName, "code") then return 15 end
	if string.find(cleanName, "gun") or string.find(cleanName, "pistol") then return 98 end
	if string.find(cleanName, "ammo") then return 99 end
	return 50
end

local function getColorFromName(name)
	local cleanName = cleanString(name)
	if string.find(cleanName, "bluekey") or string.find(cleanName, "cyankey") then return Color3.fromRGB(0, 255, 255) end
	if string.find(cleanName, "plank") or string.find(cleanName, "board") then return Color3.fromRGB(120, 70, 30) end
	if string.find(cleanName, "ammo") then return Color3.fromRGB(212, 175, 55) end
	if string.find(cleanName, "geargreen") or (string.find(cleanName, "gear") and string.find(cleanName, "green")) then return Color3.fromRGB(0, 130, 0) end
	for colorName, colorValue in pairs(itemColors) do
		if string.find(cleanName, colorName) then return colorValue end
	end
	return Color3.fromRGB(150, 150, 150)
end

local function getImageFromName(name)
	local cleanName = cleanString(name)
	local id = ""
	if string.find(cleanName, "gear") or string.find(cleanName, "cog") then
		if string.find(cleanName, "green") then id = itemImages["geargreen"] else id = itemImages["gearred"] end
	else
		for key, imgId in pairs(itemImages) do
			if string.find(cleanName, key) then id = imgId break end
		end
	end
	if id ~= "" then return "rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150" end
	return ""
end

local function identifyItem(part)
	local color = string.lower(tostring(part.BrickColor))
	local meshId = ""
	if part:IsA("MeshPart") and part.MeshId ~= "" then
		meshId = string.match(part.MeshId, "%d+") or ""
	else
		local specialMesh = part:FindFirstChildWhichIsA("SpecialMesh")
		if specialMesh and specialMesh.MeshId ~= "" then
			meshId = string.match(specialMesh.MeshId, "%d+") or ""
		end
	end

	local name, display = "unknown", "Desconhecido"
	if meshId == "456878024" then
		if string.find(color, "red") then name = "redkey"; display = "Red Key"
		elseif string.find(color, "blue") or string.find(color, "cyan") or string.find(color, "teal") or string.find(color, "toothpaste") then name = "cyankey"; display = "Cyan Key"
		elseif string.find(color, "green") or string.find(color, "lime") then name = "greenkey"; display = "Green Key"
		elseif string.find(color, "yellow") or string.find(color, "yeller") or string.find(color, "gold") then name = "yellowkey"; display = "Yellow Key"
		elseif string.find(color, "purple") or string.find(color, "magenta") or string.find(color, "plum") or string.find(color, "alder") then name = "purplekey"; display = "Purple Key"
		elseif string.find(color, "orange") then name = "orangekey"; display = "Orange Key"
		elseif string.find(color, "white") or string.find(color, "pearl") or string.find(color, "institutional") then name = "whitekey"; display = "White Key"
		else name = "whitekey"; display = "Key (" .. color .. ")" end
	elseif meshId == "524706126" then
		if string.find(color, "green") or string.find(color, "lime") or string.find(color, "olive") or string.find(color, "camo") or string.find(color, "mint") or string.find(color, "shamrock") then name = "geargreen"; display = "Green Gear"
		else name = "gearred"; display = "Red Gear" end
	elseif meshId == "16198309" then name = "hammer"; display = "Hammer"
	elseif meshId == "16884681" then name = "wrench"; display = "Wrench"
	elseif meshId == "" then
		if string.find(color, "sienna") or string.find(color, "brown") or string.find(color, "wood") then name = "plank"; display = "Plank"
		elseif string.find(color, "white") then name = "code"; display = "Code"
		else name = "paper"; display = "Item (" .. color .. ")" end
	else
		name = "gun"; display = "Item"
	end
	return name, display
end

local function clearESP()
	for i = #activeItemESPs, 1, -1 do
		local espObj = activeItemESPs[i]
		if espObj and espObj.Parent then
			espObj:Destroy()
		end
		activeItemESPs[i] = nil
	end
end

local function clearBotESP()
	for i = #activeBotHighlights, 1, -1 do
		local hl = activeBotHighlights[i]
		if hl and hl.Parent then
			hl:Destroy()
		end
		activeBotHighlights[i] = nil
	end
end

local function applyESP(visualPart, internalName)
	if not espEnabled then return end
	if not visualPart or not visualPart:IsA("BasePart") then return end

	local old = visualPart:FindFirstChild("DevHenderESP_Text")
	if old then old:Destroy() end

	local itemColor = getColorFromName(internalName)
	local itemImage = getImageFromName(internalName)

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DevHenderESP_Text"
	billboard.Adornee = visualPart
	local espSize = math.max(18, math.floor(40 * currentScale))
	billboard.Size = UDim2.new(0, espSize, 0, espSize)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = visualPart

	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(1, 0, 1, 0)
	iconFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	iconFrame.BorderSizePixel = 0
	iconFrame.Parent = billboard

	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, math.max(3, math.floor(6 * currentScale)))
	uiCorner.Parent = iconFrame

	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = itemColor
	uiStroke.Thickness = math.max(1, 2 * currentScale)
	uiStroke.Parent = iconFrame

	local pad = math.max(2, math.floor(4 * currentScale))
	local iconImage = Instance.new("ImageLabel")
	iconImage.Size = UDim2.new(1, -pad * 2, 1, -pad * 2)
	iconImage.Position = UDim2.new(0, pad, 0, pad)
	iconImage.BackgroundTransparency = 1
	iconImage.Image = itemImage
	iconImage.ScaleType = Enum.ScaleType.Fit
	iconImage.Parent = iconFrame

	table.insert(activeItemESPs, billboard)
end

local function teleportAndCleanClick(targetPart, internalName, itemObject)
	if isCollectingItem then return false end
	local character = LocalPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera

	if not hrp or not camera or not targetPart or not targetPart:IsA("BasePart") then
		return false
	end

	isCollectingItem = true

	local oldMinZoom = LocalPlayer.CameraMinZoomDistance
	local oldMaxZoom = LocalPlayer.CameraMaxZoomDistance
	local oldMouseBehavior = UserInputService.MouseBehavior
	local oldCameraType = camera.CameraType
	local oldCameraSubject = camera.CameraSubject
	local oldCameraCFrame = camera.CFrame
	local hiddenParts = {}

	local function restoreHiddenParts()
		for _, data in ipairs(hiddenParts) do
			if data.obj and data.obj.Parent then
				pcall(function() data.obj.Transparency = data.transparency end)
				pcall(function() data.obj.CanCollide = data.canCollide end)
				pcall(function() data.obj.CanQuery = data.canQuery end)
			end
		end
		table.clear(hiddenParts)
	end

	local function clickCenter()
		local viewport = camera.ViewportSize
		local x = math.floor(viewport.X / 2)
		local y = math.floor(viewport.Y / 2)

		if isMobileMode then
			pcall(function()
				VirtualInputManager:SendMouseMoveEvent(x, y, game)
			end)
			task.wait(0.05)
		end

		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
		end)
		task.wait(0.12)
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
		end)
	end

	local function aimCamera(look)
		if not look or look.Magnitude < 0.001 then
			return
		end
		local camPos = hrp.Position + Vector3.new(0, 1.5, 0)
		camera.CFrame = CFrame.lookAt(camPos, camPos + look.Unit)
	end

	local function useAt(coords, skipUnanchorAnchor)
		hrp.CFrame = CFrame.new(coords.pos)
		task.wait(0.1)

		if not skipUnanchorAnchor then
			hrp.Anchored = false
			task.wait(0.05)
			hrp.Anchored = true
			hrp.CFrame = CFrame.new(coords.pos)
			task.wait(0.1)
		end

		aimCamera(coords.look)
		task.wait(0.35)
		clickCenter()
		task.wait(0.35)
	end

	local ok = pcall(function()
		local targetPos = targetPart.Position

		camera.CameraType = Enum.CameraType.Scriptable
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 0.5
		task.wait(0.05)

		hrp.Anchored = false
		hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 6, 0), targetPos)
		task.wait(0.15)
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 1.5, 3), targetPos)

		local nearbyParts = Workspace:GetPartBoundsInRadius(targetPos, 12)
		for _, part in ipairs(nearbyParts) do
			if part:IsA("BasePart") and part ~= targetPart and not part:IsDescendantOf(character) then
				table.insert(hiddenParts, {
					obj = part,
					transparency = part.Transparency,
					canCollide = part.CanCollide,
					canQuery = part.CanQuery,
				})
				part.Transparency = 1
				part.CanCollide = false
				pcall(function() part.CanQuery = false end)
			end
		end

		task.wait(0.35)
		local toItem = targetPos - hrp.Position
		if toItem.Magnitude > 0.001 then
			local facePosition = hrp.Position + toItem.Unit * 1.5
			camera.CFrame = CFrame.lookAt(facePosition, targetPos)
		end
		task.wait(0.4)

		local prompt = itemObject and itemObject:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and type(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		else
			clickCenter()
		end
		task.wait(0.3)
		restoreHiddenParts()

		local dropOffs = itemUseCoordinates[internalName]
		if dropOffs then
			for i, coords in ipairs(dropOffs) do
				local hammerThirdPoint = internalName == "hammer" and i == 3
				useAt(coords, hammerThirdPoint)
			end
		end
	end)

	restoreHiddenParts()
	pcall(function()
		if hrp and hrp.Parent then
			hrp.Anchored = false
		end
	end)
	pcall(function() LocalPlayer.CameraMinZoomDistance = oldMinZoom end)
	pcall(function() LocalPlayer.CameraMaxZoomDistance = oldMaxZoom end)
	pcall(function() UserInputService.MouseBehavior = oldMouseBehavior end)
	pcall(function() camera.CameraSubject = oldCameraSubject end)
	pcall(function() camera.CameraType = oldCameraType end)
	if oldCameraType == Enum.CameraType.Scriptable then
		pcall(function() camera.CFrame = oldCameraCFrame end)
	end

	isCollectingItem = false

	if not ok then
		return false
	end
	return true
end

local function loadItems()
	clearESP()

	for _, child in pairs(ItemScrollFrame:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end

	local itemsFound = 0
	local itemCounts = {}

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj.Name == "ItemPickupScript" and obj.Parent then
			local itemPart = obj.Parent

			if itemPart:FindFirstChildWhichIsA("ClickDetector", true) or itemPart:FindFirstChildWhichIsA("ProximityPrompt", true) then
				local visualPart = itemPart
				if not visualPart:IsA("BasePart") then
					visualPart = itemPart:FindFirstChildWhichIsA("BasePart", true) or itemPart
				end

				local internalName, displayName = identifyItem(visualPart)
				itemsFound = itemsFound + 1

				itemCounts[displayName] = (itemCounts[displayName] or 0) + 1
				local finalDisplayName = displayName
				if itemCounts[displayName] > 1 then
					finalDisplayName = displayName .. " " .. itemCounts[displayName]
				end

				applyESP(visualPart, internalName)

				local ItemBtn = Instance.new("TextButton")
				ItemBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
				ItemBtn.BorderSizePixel = 0
				ItemBtn.Text = ""
				ItemBtn.LayoutOrder = getItemSortOrder(internalName)
				ItemBtn.Parent = ItemScrollFrame

				local BtnCorner = Instance.new("UICorner")
				BtnCorner.CornerRadius = UDim.new(0, 8)
				BtnCorner.Parent = ItemBtn

				local IconSquare = Instance.new("Frame")
				IconSquare.Size = UDim2.new(0, 60, 0, 60)
				IconSquare.Position = UDim2.new(0.5, -30, 0, 12)
				IconSquare.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
				IconSquare.BorderSizePixel = 0
				IconSquare.Parent = ItemBtn

				local SquareCorner = Instance.new("UICorner")
				SquareCorner.CornerRadius = UDim.new(0, 6)
				SquareCorner.Parent = IconSquare

				local ItemIcon = Instance.new("ImageLabel")
				ItemIcon.Size = UDim2.new(1, -6, 1, -6)
				ItemIcon.Position = UDim2.new(0, 3, 0, 3)
				ItemIcon.BackgroundTransparency = 1
				ItemIcon.Image = getImageFromName(internalName)
				ItemIcon.ScaleType = Enum.ScaleType.Fit
				ItemIcon.Parent = IconSquare

				local ItemNameText = Instance.new("TextLabel")
				ItemNameText.Size = UDim2.new(1, 0, 0, 25)
				ItemNameText.Position = UDim2.new(0, 0, 0, 75)
				ItemNameText.BackgroundTransparency = 1
				ItemNameText.Text = finalDisplayName
				ItemNameText.TextColor3 = getColorFromName(internalName)
				ItemNameText.Font = Enum.Font.GothamBold
				ItemNameText.TextSize = 13
				ItemNameText.Parent = ItemBtn

				ItemBtn.MouseButton1Click:Connect(function()
					if isCollectingItem then return end
					local targetPart
					if itemPart:IsA("BasePart") then
						targetPart = itemPart
					elseif itemPart:IsA("Model") and itemPart.PrimaryPart then
						targetPart = itemPart.PrimaryPart
					else
						targetPart = itemPart:FindFirstChildWhichIsA("BasePart", true)
					end

					if targetPart and targetPart:IsA("BasePart") then
						teleportAndCleanClick(targetPart, internalName, itemPart)

						task.spawn(function()
							task.wait(1)
							if ScreenGui.Parent and ItemMainFrame.Parent then
								loadItems()
							end
						end)
					end
				end)
			end
		end
	end

	local cols = math.max(1, math.floor((ItemMainFrame.Size.X.Offset - 35) / 115 + 0.5))
	local rows = math.ceil(itemsFound / cols)
	ItemScrollFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 115)
end

ItemESPBtn.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	if espEnabled then
		ItemESPBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
		ItemESPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		ItemESPBtn.Text = "ESP: ON"
		loadItems()
	else
		ItemESPBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
		ItemESPBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
		ItemESPBtn.Text = "ESP: OFF"
		clearESP()
	end
end)
ItemRefreshBtn.MouseButton1Click:Connect(loadItems)

local aguardarCooldown = false

ActiveConnections.AutoStartFog = trackConn(RunService.RenderStepped:Connect(function()
	if Lighting.FogEnd ~= 100000 then
		Lighting.FogEnd = 100000
	end
	if Lighting.FogStart ~= 100000 then
		Lighting.FogStart = 100000
	end
end))

local function ativarComboESkipPreciso()
	for _, remote in pairs(ReplicatedStorage:GetDescendants()) do
		if remote:IsA("RemoteEvent") then
			local nome = string.lower(remote.Name)
			if not (string.find(nome, "teleport") or string.find(nome, "book") or string.find(nome, "place")) then
				pcall(function()
					remote:FireServer("Swarm")
					remote:FireServer("SetMode", "Swarm")
					remote:FireServer("Mode", "Swarm")
					remote:FireServer("Command", "SetMode", "Swarm")
				end)
			end
		end
	end

	task.spawn(function()
		local function enviarSkip()
			if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
				local channel = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
				if channel then channel:SendAsync("/skip") end
			else
				local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
				if chatEvents and chatEvents:FindFirstChild("SayMessageRequest") then
					chatEvents.SayMessageRequest:FireServer("/skip", "All")
				end
			end
		end

		task.wait(1.5)
		enviarSkip()

		task.wait(2)
		enviarSkip()

		task.wait(5)
		enviarSkip()

		task.wait(26)
		if ScreenGui.Parent and ItemMainFrame.Parent then
			loadItems()
			task.wait(2)
			if ScreenGui.Parent and ItemMainFrame.Parent then
				loadItems()
			end
		end
	end)
end

ActiveConnections.AutoStart = trackConn(LogService.MessageOut:Connect(function(mensagem)
	if string.match(mensagem, "EnterMatch") then
		if not aguardarCooldown then
			aguardarCooldown = true
			ativarComboESkipPreciso()
			task.wait(10)
			aguardarCooldown = false
		end
	end
end))

local function toggleButton(id)
	states[id] = not states[id]
	local isActive = states[id]
	local btn = buttons[id]

	if btn then
		if isActive then
			btn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			btn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
			btn.TextColor3 = Color3.fromRGB(200, 150, 255)
		end
	end

	if id == "BotESP" then
		if isActive then
			local function applyBotESP(model)
				if model:FindFirstChild("BotESP_HL") then return end
				local highlight = Instance.new("Highlight")
				highlight.Name = "BotESP_HL"
				highlight.FillColor = Color3.fromRGB(255, 0, 0)
				highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
				highlight.FillTransparency = 0.5
				highlight.OutlineTransparency = 0
				highlight.Adornee = model
				highlight.Parent = model
				table.insert(activeBotHighlights, highlight)
			end

			local function checkAndApply(model)
				if not model or not model.Parent then return end
				if not model:IsA("Model") or not model:FindFirstChildOfClass("Humanoid") then return end
				if model:FindFirstAncestor("MainMenuScreen") then return end
				if Players:GetPlayerFromCharacter(model) then return end
				applyBotESP(model)
			end

			for _, obj in ipairs(Workspace:GetDescendants()) do
				if obj:IsA("Model") then
					checkAndApply(obj)
				end
			end

			ActiveConnections.BotESP = Workspace.DescendantAdded:Connect(function(obj)
				if not obj:IsA("Model") then return end
				if obj:FindFirstAncestor("MainMenuScreen") then return end
				task.delay(0.5, function()
					if states.BotESP then
						checkAndApply(obj)
					end
				end)
			end)
		else
			if ActiveConnections.BotESP then
				ActiveConnections.BotESP:Disconnect()
				ActiveConnections.BotESP = nil
			end
			clearBotESP()
		end
	elseif id == "ItemAutoTP" then
		ItemMainFrame.Visible = isActive
		if MiniItemContainer then
			MiniItemContainer.Visible = false
		end
		if isActive then
			loadItems()
		else
			espEnabled = false
			ItemESPBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
			ItemESPBtn.TextColor3 = Color3.fromRGB(200, 150, 255)
			ItemESPBtn.Text = "ESP: OFF"
			clearESP()
		end
	elseif id == "BotTP" then
		if isActive then
			ActiveConnections.BotTPLoop = true
			local botsFixados = {}

			ActiveConnections.BotTPFreeze = RunService.Heartbeat:Connect(function()
				for bot, cf in pairs(botsFixados) do
					if bot and bot.Parent then
						local hrp = bot:FindFirstChild("HumanoidRootPart")
						if hrp then
							hrp.Anchored = false
							hrp.CFrame = cf
							hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
							hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
						else
							botsFixados[bot] = nil
						end
					else
						botsFixados[bot] = nil
					end
				end
			end)

			task.spawn(function()
				local fallbackCFrame = CFrame.new(55, 69, 34)
				local posicoesBase = {
					CFrame.new(64, 52.4, 11),
					CFrame.new(64, 52.4, 15),
					CFrame.new(64, 52.4, 19),
					CFrame.new(64, 52.4, 23),
					CFrame.new(64, 52.4, 27)
				}
				local ultimoMinutoTeleportado = ""
				local cachedTimerLabel = nil

				while ActiveConnections.BotTPLoop do
					if not (cachedTimerLabel and cachedTimerLabel.Parent and cachedTimerLabel.Text:match("^%d+%:%d%d$")) then
						cachedTimerLabel = nil
						local pg = LocalPlayer:FindFirstChild("PlayerGui")
						if pg then
							for _, obj in ipairs(pg:GetDescendants()) do
								if obj:IsA("TextLabel") and obj.Text:match("^%d+%:%d%d$") then
									cachedTimerLabel = obj
									break
								end
							end
						end
					end

					if cachedTimerLabel then
						local textoTempo = cachedTimerLabel.Text
						if string.sub(textoTempo, -3) == ":29" or string.sub(textoTempo, -3) == ":25" then
							if ultimoMinutoTeleportado ~= textoTempo then
								ultimoMinutoTeleportado = textoTempo
								local piggyFolder = Workspace:FindFirstChild("PiggyNPC")
								if piggyFolder then
									local botsDisponiveis = {}
									for _, bot in pairs(piggyFolder:GetChildren()) do
										if bot:IsA("Model") and bot:FindFirstChild("HumanoidRootPart") then
											table.insert(botsDisponiveis, bot)
										end
									end

									local posicoesMisturadas = {}
									for i = 1, #posicoesBase do
										table.insert(posicoesMisturadas, posicoesBase[i])
									end

									for i = #posicoesMisturadas, 2, -1 do
										local j = math.random(1, i)
										posicoesMisturadas[i], posicoesMisturadas[j] = posicoesMisturadas[j], posicoesMisturadas[i]
									end

									local novosBotsFixados = {}
									for i, bot in ipairs(botsDisponiveis) do
										if i <= 5 then
											novosBotsFixados[bot] = posicoesMisturadas[i]
										else
											novosBotsFixados[bot] = fallbackCFrame
										end
									end
									botsFixados = novosBotsFixados
								end
							end
						end
					end
					task.wait(0.5)
				end
			end)
		else
			ActiveConnections.BotTPLoop = false
			if ActiveConnections.BotTPFreeze then
				ActiveConnections.BotTPFreeze:Disconnect()
				ActiveConnections.BotTPFreeze = nil
			end
		end
	end
end

local function cleanupAll()
	states.BotESP = false
	states.ItemAutoTP = false
	states.BotTP = false
	espEnabled = false
	ActiveConnections.BotTPLoop = false

	if ActiveConnections.BotESP then ActiveConnections.BotESP:Disconnect(); ActiveConnections.BotESP = nil end
	if ActiveConnections.BotTPFreeze then ActiveConnections.BotTPFreeze:Disconnect(); ActiveConnections.BotTPFreeze = nil end

	for i = #GlobalConnections, 1, -1 do
		local conn = GlobalConnections[i]
		if conn then
			pcall(function() conn:Disconnect() end)
		end
		GlobalConnections[i] = nil
	end

	clearESP()
	clearBotESP()
end

if getgenv then
	getgenv().EPiggyCleanup = cleanupAll
end
_G.EPiggyCleanup = cleanupAll

local confirmBox = Instance.new("Frame")
confirmBox.Size = UDim2.new(0, 280, 0, 160)
confirmBox.AnchorPoint = Vector2.new(0.5, 0.5)
confirmBox.Position = UDim2.new(0.5, 0, 0.5, 0)
confirmBox.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
confirmBox.BackgroundTransparency = 0.1
confirmBox.BorderSizePixel = 0
confirmBox.Visible = false
confirmBox.Parent = ScreenGui
applyScale(confirmBox)

local strokeConfirm = Instance.new("UIStroke")
strokeConfirm.Color = Color3.fromRGB(100, 40, 180)
strokeConfirm.Thickness = 1
strokeConfirm.Parent = confirmBox

local cornerConfirm = Instance.new("UICorner")
cornerConfirm.CornerRadius = UDim.new(0, 12)
cornerConfirm.Parent = confirmBox

local confirmLabel = Instance.new("TextLabel")
confirmLabel.Size = UDim2.new(1, -20, 0.5, 0)
confirmLabel.Position = UDim2.new(0, 10, 0.05, 0)
confirmLabel.Text = "Deseja iniciar a Auto Farm?\nFaça isso enquanto estiver na tela do menu principal"
confirmLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmLabel.BackgroundTransparency = 1
confirmLabel.Font = Enum.Font.GothamBold
confirmLabel.TextSize = 16
confirmLabel.TextWrapped = true
confirmLabel.Parent = confirmBox

local btnYes = Instance.new("TextButton")
btnYes.Size = UDim2.new(0.4, 0, 0, 40)
btnYes.Position = UDim2.new(0.07, 0, 0.6, 0)
btnYes.Text = "Sim"
btnYes.TextSize = 18
btnYes.TextColor3 = Color3.fromRGB(255, 255, 255)
btnYes.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
btnYes.Font = Enum.Font.GothamBold
btnYes.Parent = confirmBox

local cornerYes = Instance.new("UICorner")
cornerYes.CornerRadius = UDim.new(0, 8)
cornerYes.Parent = btnYes

local btnNo = Instance.new("TextButton")
btnNo.Size = UDim2.new(0.4, 0, 0, 40)
btnNo.Position = UDim2.new(0.53, 0, 0.6, 0)
btnNo.Text = "Não"
btnNo.TextSize = 18
btnNo.TextColor3 = Color3.fromRGB(255, 255, 255)
btnNo.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
btnNo.Font = Enum.Font.GothamBold
btnNo.Parent = confirmBox

local cornerNo = Instance.new("UICorner")
cornerNo.CornerRadius = UDim.new(0, 8)
cornerNo.Parent = btnNo

btnYes.MouseButton1Click:Connect(function()
	confirmBox.Visible = false
	cleanupAll()

	for _, gui in pairs(pGui:GetChildren()) do
		if gui:IsA("ScreenGui") and (gui.Name == "MiniHub_Hender" or gui.Name == "EPiggyItemHub") then
			gui:Destroy()
		end
	end

	task.wait(1)

	local success, scriptContent = pcall(function()
		return game:HttpGet("https://raw.githubusercontent.com/DevHender/devhub/main/AutoFarm.lua", true)
	end)

	if success and scriptContent then
		local func = loadstring(scriptContent)
		if func then
			pcall(func)
		end
	end
end)

btnNo.MouseButton1Click:Connect(function()
	confirmBox.Visible = false
end)

local function createButton(id, labelText, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 190, 0, 40)
	btn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
	btn.BackgroundTransparency = 0
	btn.Text = labelText
	btn.TextColor3 = Color3.fromRGB(200, 150, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 16
	btn.LayoutOrder = order
	btn.Parent = ButtonsParent

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	buttons[id] = btn

	btn.MouseButton1Click:Connect(function()
		if id == "AutoFarm" then
			confirmBox.Visible = true
		else
			toggleButton(id)
		end
	end)
end

createButton("BotESP", "Bot ESP", 1)
createButton("ItemAutoTP", "Item Auto TP", 2)
createButton("BotTP", "Bot TP", 3)
createButton("AutoFarm", "Auto Farm", 4)
