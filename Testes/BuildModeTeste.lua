local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
if env.DevHubBuildModeDiag2Cleanup then
	pcall(env.DevHubBuildModeDiag2Cleanup)
end
local connections = {}
local watchConnections = {}
local function connect(list, signal, callback)
	local connection = signal:Connect(callback)
	table.insert(list, connection)
	return connection
end
local function fmtVector(value)
	return string.format("(%.3f, %.3f, %.3f)", value.X, value.Y, value.Z)
end
local gui = Instance.new("ScreenGui")
gui.Name = "DevHubBuildModeDiag2"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
local parentGui = playerGui
pcall(function()
	if gethui then
		parentGui = gethui()
	end
end)
gui.Parent = parentGui
local highlight = Instance.new("SelectionBox")
highlight.Name = "DevHubBuildModeDiag2Highlight"
highlight.Color3 = Color3.fromRGB(150, 50, 255)
highlight.LineThickness = 0.08
highlight.SurfaceColor3 = Color3.fromRGB(150, 50, 255)
highlight.SurfaceTransparency = 0.8
highlight.Parent = Workspace
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(300, 176)
frame.Position = UDim2.new(0.5, -150, 0.18, 0)
frame.BorderSizePixel = 0
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = frame
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(100, 40, 180)
stroke.Thickness = 2
stroke.Parent = frame
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, 0, 0, 34)
title.Position = UDim2.fromOffset(0, 2)
title.Text = "Build Mode Diag 2"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.Parent = frame
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -24, 0, 66)
status.Position = UDim2.fromOffset(12, 38)
status.Text = "Clique no botão e depois clique numa peça do mapa. Aí mova com a 6 e redimensione com a 5 olhando o F9."
status.TextColor3 = Color3.fromRGB(220, 180, 255)
status.TextSize = 13
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
status.Parent = frame
local button = Instance.new("TextButton")
button.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
button.Size = UDim2.fromOffset(264, 40)
button.Position = UDim2.fromOffset(18, 118)
button.Text = "Observar peça clicada"
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.TextSize = 15
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = true
button.Parent = frame
local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 8)
buttonCorner.Parent = button
local arming = false
local selected = nil
local lastPosition = nil
local lastSize = nil
local changeCount = 0
local function stopWatching()
	for _, connection in ipairs(watchConnections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(watchConnections)
end
local function watchPart(part)
	stopWatching()
	selected = part
	highlight.Adornee = part
	lastPosition = part.Position
	lastSize = part.Size
	changeCount = 0
	status.Text = "Observando: " .. part:GetFullName() .. "\nAgora mova com a 6 e redimensione com a 5."
	print("[BuildModeDiag2] observando " .. part:GetFullName() .. " Position=" .. fmtVector(part.Position) .. " Size=" .. fmtVector(part.Size))
	connect(watchConnections, part:GetPropertyChangedSignal("Position"), function()
		local current = part.Position
		if lastPosition and (current - lastPosition).Magnitude < 0.001 then
			return
		end
		local delta = lastPosition and (current - lastPosition) or Vector3.zero
		lastPosition = current
		changeCount += 1
		print("[BuildModeDiag2] Position #" .. tostring(changeCount) .. " " .. fmtVector(current) .. " delta=" .. fmtVector(delta))
	end)
	connect(watchConnections, part:GetPropertyChangedSignal("Size"), function()
		local current = part.Size
		if lastSize and (current - lastSize).Magnitude < 0.001 then
			return
		end
		local delta = lastSize and (current - lastSize) or Vector3.zero
		lastSize = current
		changeCount += 1
		print("[BuildModeDiag2] Size #" .. tostring(changeCount) .. " " .. fmtVector(current) .. " delta=" .. fmtVector(delta))
	end)
	connect(watchConnections, part.AncestryChanged, function(_, newParent)
		if not newParent then
			print("[BuildModeDiag2] peça observada saiu do mapa")
			status.Text = "A peça observada saiu do mapa. Selecione outra."
			highlight.Adornee = nil
			selected = nil
			stopWatching()
		end
	end)
end
connect(connections, button.MouseButton1Click, function()
	arming = true
	button.Text = "Agora clique numa peça..."
	status.Text = "Clique numa peça do mapa para observar."
	print("[BuildModeDiag2] aguardando clique numa peça")
end)
connect(connections, UserInputService.InputBegan, function(input, gameProcessed)
	if not arming or gameProcessed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	arming = false
	button.Text = "Observar peça clicada"
	if result and result.Instance and result.Instance:IsA("BasePart") then
		watchPart(result.Instance)
	else
		status.Text = "Não pegou nenhuma peça. Tente de novo."
		print("[BuildModeDiag2] clique não pegou peça")
	end
end)
local dragging = false
local dragStart = nil
local frameStart = nil
connect(connections, title.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		frameStart = frame.Position
	end
end)
connect(connections, UserInputService.InputChanged, function(input)
	if not dragging then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local delta = input.Position - dragStart
	frame.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
end)
connect(connections, UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
env.DevHubBuildModeDiag2Cleanup = function()
	stopWatching()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(connections)
	if gui then
		gui:Destroy()
	end
	if highlight then
		highlight:Destroy()
	end
end
print("[BuildModeDiag2] iniciado - clique no botão, selecione uma peça, mova com a 6 e redimensione com a 5")
