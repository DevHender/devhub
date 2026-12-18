local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
if env.DevHubBuildModeTesteCleanup then
	pcall(env.DevHubBuildModeTesteCleanup)
end
local connections = {}
local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end
local presets = {0.1, 0.25, 0.5, 1, 2, 4.5, 9}
local moveStuds = 1
local resizeStuds = 1
local minStuds = 0.1
local maxStuds = 50
local keywords = {"grid", "step", "snap", "increment", "move", "resize", "scale"}
local foundTargets = {}
local candidateLines = {}
local function clampStuds(value)
	value = tonumber(value) or 1
	return math.clamp(value, minStuds, maxStuds)
end
local function formatStuds(value)
	if value == math.floor(value) then
		return tostring(math.floor(value)) .. " studs"
	end
	return string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "") .. " studs"
end
local function nextPreset(value, direction)
	if direction > 0 then
		for _, preset in ipairs(presets) do
			if preset > value + 0.001 then
				return preset
			end
		end
		return presets[1]
	end
	for index = #presets, 1, -1 do
		if presets[index] < value - 0.001 then
			return presets[index]
		end
	end
	return presets[#presets]
end
local function nameMatches(name)
	local lower = string.lower(tostring(name))
	for _, keyword in ipairs(keywords) do
		if string.find(lower, keyword, 1, true) then
			return true, lower
		end
	end
	return false, lower
end
local function kindForName(lower)
	local isMove = string.find(lower, "move", 1, true) ~= nil
	local isResize = string.find(lower, "resize", 1, true) ~= nil or string.find(lower, "scale", 1, true) ~= nil
	if isMove and not isResize then
		return "move"
	end
	if isResize and not isMove then
		return "resize"
	end
	return "both"
end
local function shortPath(object)
	local ok, path = pcall(function()
		return object:GetFullName()
	end)
	if ok and path then
		if #path > 58 then
			return "..." .. string.sub(path, -55)
		end
		return path
	end
	return tostring(object)
end
local function addCandidate(line)
	if #candidateLines < 14 then
		table.insert(candidateLines, line)
	end
end
local function considerNumber(kind, label, value, setter)
	if type(value) ~= "number" then
		return
	end
	local close = math.abs(value - 4.5) < 0.01
	local near = math.abs(value - 4.5) < 1.5
	if close or near then
		table.insert(foundTargets, {kind = kind, label = label, setter = setter, strong = close})
	else
		addCandidate(label .. " = " .. tostring(value))
	end
end
local function scanInstance(root, limit)
	local count = 0
	local ok, descendants = pcall(function()
		return root:GetDescendants()
	end)
	if not ok or not descendants then
		return
	end
	for _, object in ipairs(descendants) do
		count += 1
		if count > limit then
			break
		end
		local matched, lower = nameMatches(object.Name)
		if matched and (object:IsA("NumberValue") or object:IsA("IntValue")) then
			local target = object
			considerNumber(kindForName(lower), shortPath(object), object.Value, function(newValue)
				target.Value = newValue
			end)
		end
		if matched then
			local okAttrs, attributes = pcall(function()
				return object:GetAttributes()
			end)
			if okAttrs and attributes then
				for attrName, attrValue in pairs(attributes) do
					local attrMatched, attrLower = nameMatches(attrName)
					if attrMatched and type(attrValue) == "number" then
						local target = object
						local key = attrName
						considerNumber(kindForName(attrLower), shortPath(object) .. " @" .. key, attrValue, function(newValue)
							target:SetAttribute(key, newValue)
						end)
					end
				end
			end
		end
	end
end
local gui = Instance.new("ScreenGui")
gui.Name = "DevHubBuildModeTeste"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
local parentGui = playerGui
pcall(function()
	if gethui then
		parentGui = gethui()
	end
end)
gui.Parent = parentGui
local function makeCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end
local function makeStroke(parent, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
	return stroke
end
local function makeLabel(parent, text, size, position, textSize, color, bold)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	label.TextSize = textSize or 14
	label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	label.Parent = parent
	return label
end
local function makeButton(parent, text, size, position, background)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = background or Color3.fromRGB(100, 40, 180)
	button.Size = size
	button.Position = position
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 15
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = parent
	makeCorner(button, 8)
	return button
end
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(310, 356)
frame.Position = UDim2.new(0.5, -155, 0.5, -178)
frame.BorderSizePixel = 0
frame.Parent = gui
makeCorner(frame, 14)
makeStroke(frame, Color3.fromRGB(100, 40, 180), 2)
local title = makeLabel(frame, "Build Mode Livre", UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 2), 18, Color3.fromRGB(255, 255, 255), true)
title.Name = "Title"
local hint = makeLabel(frame, "Use as ferramentas 5 e 6 do Piggy", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 34), 12, Color3.fromRGB(200, 150, 255), false)
hint.Name = "Hint"
local editor = Instance.new("Frame")
editor.Name = "Editor"
editor.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
editor.Size = UDim2.fromOffset(260, 132)
editor.Position = UDim2.fromOffset(25, 70)
editor.BorderSizePixel = 0
editor.Visible = false
editor.ZIndex = 10
editor.Parent = frame
makeCorner(editor, 12)
makeStroke(editor, Color3.fromRGB(150, 50, 255), 2)
local editorTitle = makeLabel(editor, "Studs", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 6), 16, Color3.fromRGB(255, 255, 255), true)
editorTitle.ZIndex = 11
local editorHint = makeLabel(editor, "Mínimo 0.1  •  Máximo 50", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 34), 12, Color3.fromRGB(200, 150, 255), false)
editorHint.ZIndex = 11
local editorBox = Instance.new("TextBox")
editorBox.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
editorBox.Size = UDim2.fromOffset(150, 36)
editorBox.Position = UDim2.fromOffset(55, 60)
editorBox.Text = "1"
editorBox.PlaceholderText = "Digite os studs"
editorBox.TextColor3 = Color3.fromRGB(255, 255, 255)
editorBox.PlaceholderColor3 = Color3.fromRGB(170, 140, 210)
editorBox.TextSize = 16
editorBox.Font = Enum.Font.GothamBold
editorBox.ClearTextOnFocus = false
editorBox.ZIndex = 11
editorBox.Parent = editor
makeCorner(editorBox, 8)
local editorOk = makeButton(editor, "OK", UDim2.fromOffset(90, 32), UDim2.fromOffset(35, 104), Color3.fromRGB(100, 40, 180))
editorOk.ZIndex = 11
local editorCancel = makeButton(editor, "Cancelar", UDim2.fromOffset(90, 32), UDim2.fromOffset(135, 104), Color3.fromRGB(65, 35, 95))
editorCancel.ZIndex = 11
local status = makeLabel(frame, "Procurando o passo do jogo...", UDim2.new(1, -24, 0, 92), UDim2.fromOffset(12, 252), 11, Color3.fromRGB(220, 180, 255), false)
status.Name = "Status"
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
local editing = nil
local refreshValues = nil
local applySteps = nil
local function closeEditor()
	editor.Visible = false
	editing = nil
end
local function openEditor(kind)
	editing = kind
	if kind == "move" then
		editorTitle.Text = "Mover quantos studs?"
		editorBox.Text = tostring(moveStuds)
	else
		editorTitle.Text = "Redimensionar quantos studs?"
		editorBox.Text = tostring(resizeStuds)
	end
	editor.Visible = true
	editorBox:CaptureFocus()
end
local function applyEditor()
	local value = clampStuds(editorBox.Text)
	if editing == "move" then
		moveStuds = value
	elseif editing == "resize" then
		resizeStuds = value
	end
	if refreshValues then
		refreshValues()
	end
	closeEditor()
	if applySteps then
		applySteps(false)
	end
end
connect(editorOk.MouseButton1Click, applyEditor)
connect(editorCancel.MouseButton1Click, closeEditor)
connect(editorBox.FocusLost, function(enterPressed)
	if enterPressed and editor.Visible then
		applyEditor()
	end
end)
local function scanAll()
	foundTargets = {}
	candidateLines = {}
	scanInstance(ReplicatedStorage, 4000)
	scanInstance(playerGui, 4000)
	scanInstance(Workspace, 2500)
	pcall(function()
		for key, value in pairs(env) do
			local matched, lower = nameMatches(key)
			if matched and type(value) == "number" then
				local envKey = key
				considerNumber(kindForName(lower), "getgenv." .. tostring(key), value, function(newValue)
					env[envKey] = newValue
				end)
			end
		end
	end)
	pcall(function()
		for key, value in pairs(_G) do
			local matched, lower = nameMatches(key)
			if matched and type(value) == "number" then
				local envKey = key
				considerNumber(kindForName(lower), "_G." .. tostring(key), value, function(newValue)
					_G[envKey] = newValue
				end)
			end
		end
	end)
end
applySteps = function(rescan)
	if rescan or #foundTargets == 0 then
		scanAll()
	end
	if #foundTargets == 0 then
		local text = "Não achei o passo de 4.5 studs. As ferramentas 5 e 6 podem guardar o passo dentro do código, sem valor visível."
		if #candidateLines > 0 then
			text = text .. "\nCandidatos: " .. table.concat(candidateLines, " | ")
		else
			text = text .. "\nNenhum candidato com grid/step/snap/move/resize/scale."
		end
		status.Text = text
		return
	end
	local changed = {}
	for _, target in ipairs(foundTargets) do
		local value = moveStuds
		if target.kind == "resize" then
			value = resizeStuds
		end
		local ok = pcall(target.setter, value)
		if ok then
			table.insert(changed, target.label .. " -> " .. tostring(value))
		end
	end
	status.Text = "Alterei " .. tostring(#changed) .. " valor(es): " .. table.concat(changed, " | ") .. "\nTesta as ferramentas 5 e 6 agora."
end
local function makeControl(y, labelText, kind)
	local label = makeLabel(frame, labelText, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, y), 14, Color3.fromRGB(255, 255, 255), true)
	label.TextXAlignment = Enum.TextXAlignment.Left
	local left = makeButton(frame, "◀", UDim2.fromOffset(58, 38), UDim2.fromOffset(14, y + 26), Color3.fromRGB(100, 40, 180))
	local middle = makeButton(frame, "1 studs", UDim2.fromOffset(154, 38), UDim2.fromOffset(78, y + 26), Color3.fromRGB(65, 35, 95))
	local right = makeButton(frame, "▶", UDim2.fromOffset(58, 38), UDim2.fromOffset(238, y + 26), Color3.fromRGB(100, 40, 180))
	connect(left.MouseButton1Click, function()
		if kind == "move" then
			moveStuds = nextPreset(moveStuds, -1)
		else
			resizeStuds = nextPreset(resizeStuds, -1)
		end
		refreshValues()
		applySteps(false)
	end)
	connect(right.MouseButton1Click, function()
		if kind == "move" then
			moveStuds = nextPreset(moveStuds, 1)
		else
			resizeStuds = nextPreset(resizeStuds, 1)
		end
		refreshValues()
		applySteps(false)
	end)
	connect(middle.MouseButton1Click, function()
		openEditor(kind)
	end)
	return middle
end
local moveValue = makeControl(58, "MOVER (ferramenta 6)", "move")
local resizeValue = makeControl(130, "REDIMENSIONAR (ferramenta 5)", "resize")
refreshValues = function()
	moveValue.Text = formatStuds(moveStuds)
	resizeValue.Text = formatStuds(resizeStuds)
end
refreshValues()
local rescanButton = makeButton(frame, "Procurar de novo e aplicar", UDim2.fromOffset(282, 34), UDim2.fromOffset(14, 208), Color3.fromRGB(100, 40, 180))
connect(rescanButton.MouseButton1Click, function()
	applySteps(true)
end)
local dragging = false
local dragStart = nil
local frameStart = nil
connect(title.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		frameStart = frame.Position
	end
end)
connect(UserInputService.InputChanged, function(input)
	if not dragging then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local delta = input.Position - dragStart
	frame.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
end)
connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
env.DevHubBuildModeTesteCleanup = function()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(connections)
	if gui then
		gui:Destroy()
	end
end
task.spawn(function()
	task.wait(0.3)
	applySteps(true)
end)
