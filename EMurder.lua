local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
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
local subs = {Players = true, Arma = true}
local spectating = false
local guns = {}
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

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = DARK
frame.BackgroundTransparency = 0.3
frame.BorderSizePixel = 0
frame.AnchorPoint = Vector2.new(1, 1)
frame.Position = UDim2.new(1, -15, 1, -15)
frame.Size = UDim2.new(0, 230, 0, 182)
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local stroke = Instance.new("UIStroke")
stroke.Color = BASE
stroke.Thickness = 1
stroke.Transparency = 0.5
stroke.Parent = frame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 15)
corner.Parent = frame

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 12)
layout.Parent = frame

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

local function addESP(target, color, isGun)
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
		local tag = Instance.new("BillboardGui")
		tag.Name = "GunTag_ESP"
		tag.Adornee = target
		tag.Size = UDim2.new(0, 80, 0, 25)
		tag.StudsOffset = Vector3.new(0, 2, 0)
		tag.AlwaysOnTop = true
		tag.Parent = target
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, 0, 1, 0)
		text.BackgroundTransparency = 1
		text.Text = "Arma"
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

local function updatePlayer(player)
	if player == LocalPlayer or not player.Character then
		return
	end
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not master or not subs.Players then
		removeESP(character)
		return
	end
	if isMurder(player) then
		addESP(character, Color3.fromRGB(255, 0, 0), false)
	elseif isSheriff(player) then
		addESP(character, Color3.fromRGB(0, 120, 255), false)
	else
		addESP(character, Color3.fromRGB(0, 255, 0), false)
	end
end

local function updateGun(obj)
	if master and subs.Arma then
		addESP(obj, Color3.fromRGB(255, 230, 0), true)
	else
		removeESP(obj)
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
			if master then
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

hook(Workspace.DescendantAdded, trackGun)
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

local rows = {}
local function paintRows()
	for id, row in pairs(rows) do
		local on = id == "ESP" and master or subs[id]
		local locked = id ~= "ESP" and not master
		row.Label.TextColor3 = locked and Color3.fromRGB(100, 95, 110) or (on and Color3.new(1, 1, 1) or LIGHT)
		row.Switch.BackgroundColor3 = locked and Color3.fromRGB(35, 32, 40) or (on and VIVID or Color3.fromRGB(20, 10, 35))
		row.Knob.Position = on and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		row.Knob.BackgroundColor3 = on and Color3.new(1, 1, 1) or LIGHT
	end
end

local function makeRow(id, order)
	local row = Instance.new("TextButton")
	row.Name = id .. "_Row"
	row.Size = UDim2.new(0, 196, 0, 42)
	row.BackgroundColor3 = BG
	row.BorderSizePixel = 0
	row.Text = ""
	row.AutoButtonColor = false
	row.LayoutOrder = order
	row.Parent = frame
	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = row
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -70, 1, 0)
	label.Position = UDim2.new(0, 12, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = id
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row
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
	rows[id] = {Label = label, Switch = switch, Knob = knob}
	hook(row.MouseButton1Click, function()
		if id == "ESP" then
			master = not master
			if master then
				startESP()
				scanGuns()
			end
		elseif master then
			subs[id] = not subs[id]
		else
			return
		end
		paintRows()
		refresh()
	end)
end

makeRow("ESP", 1)
makeRow("Players", 2)
makeRow("Arma", 3)
paintRows()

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
			addESP(LocalPlayer.Character, Color3.fromRGB(255, 255, 0), false)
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
	gui:Destroy()
end
