local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
for _, key in ipairs({"DevHubBuildModeTesteCleanup", "DevHubBuildModeDiagCleanup", "DevHubBuildModeDiag2Cleanup", "DevHubBuildModeDiag3Cleanup", "DevHubBuildModeDiag4Cleanup"}) do
	if env[key] then
		pcall(env[key])
	end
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
local function fmtValue(value)
	local kind = typeof(value)
	if kind == "Instance" then
		return "Instance:" .. value:GetFullName()
	end
	if kind == "Vector3" then
		return "Vector3" .. fmtVector(value)
	end
	if kind == "CFrame" then
		return "CFrame pos=" .. fmtVector(value.Position)
	end
	if kind == "table" then
		local parts = {}
		local count = 0
		for key, item in pairs(value) do
			count = count + 1
			if count > 12 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, tostring(key) .. "=" .. fmtValue(item))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return kind .. ":" .. tostring(value)
end
local functionsFolder = ReplicatedStorage:WaitForChild("Functions", 10)
local commitMove = functionsFolder and functionsFolder:WaitForChild("CommitMove", 10) or nil
local commitResize = functionsFolder and functionsFolder:WaitForChild("CommitResize", 10) or nil
local gui = Instance.new("ScreenGui")
gui.Name = "DevHubBuildModeDiag4"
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
highlight.Name = "DevHubBuildModeDiag4Highlight"
highlight.Color3 = Color3.fromRGB(150, 50, 255)
highlight.LineThickness = 0.08
highlight.SurfaceColor3 = Color3.fromRGB(150, 50, 255)
highlight.SurfaceTransparency = 0.8
highlight.Parent = Workspace
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(340, 452)
frame.Position = UDim2.new(0.5, -170, 0.08, 0)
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
title.Text = "Build Mode Diag 4"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.Parent = frame
local info = Instance.new("TextLabel")
info.BackgroundTransparency = 1
info.Size = UDim2.new(1, -24, 0, 66)
info.Position = UDim2.fromOffset(12, 38)
info.Text = "Selecione uma peça descartável. Primeiro teste Mover +4.5 X (grade). Se mexer, o formato está certo e o servidor barra fora da grade."
info.TextColor3 = Color3.fromRGB(220, 180, 255)
info.TextSize = 13
info.Font = Enum.Font.Gotham
info.TextWrapped = true
info.TextYAlignment = Enum.TextYAlignment.Top
info.Parent = frame
local function makeButton(text, x, y, width, color)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = color or Color3.fromRGB(100, 40, 180)
	button.Size = UDim2.fromOffset(width, 40)
	button.Position = UDim2.fromOffset(x, y)
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 14
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = frame
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	return button
end
local selectButton = makeButton("Selecionar peça clicada", 18, 108, 304)
local moveGridButton = makeButton("Mover +4.5 X (grade)", 18, 156, 148)
local moveOffButton = makeButton("Mover +1 X (fora)", 174, 156, 148)
local moveHalfButton = makeButton("Mover +2.25 X", 18, 204, 148)
local backButton = makeButton("Voltar", 174, 204, 148, Color3.fromRGB(65, 35, 95))
local resizeGridButton = makeButton("Resize +4.5 X", 18, 252, 148)
local resizeOffButton = makeButton("Resize +1 X", 174, 252, 148)
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -24, 0, 132)
status.Position = UDim2.fromOffset(12, 302)
status.Text = "Abra o F9 e selecione uma peça descartável."
status.TextColor3 = Color3.fromRGB(200, 150, 255)
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
status.Parent = frame
local arming = false
local busy = false
local selectedBlock = nil
local selectedPart = nil
local originalPosition = nil
local originalSize = nil
local originalCFrame = nil
local resizeAttempt = 0
local function refreshInfo()
	if not selectedPart then
		return
	end
	info.Text = "Bloco: " .. selectedBlock:GetFullName() .. "\nParte: " .. selectedPart.Name .. "\nPosição: " .. fmtVector(selectedPart.Position) .. "\nTamanho: " .. fmtVector(selectedPart.Size)
end
local function stopWatching()
	for _, connection in ipairs(watchConnections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(watchConnections)
end
local function selectPart(clicked)
	local block = clicked
	local current = clicked
	while current and current ~= Workspace do
		if current.Name == "Block" then
			block = current
			break
		end
		current = current.Parent
	end
	local part = clicked
	if block ~= clicked then
		local filter = block:FindFirstChild("MouseFilterPart")
		if filter and filter:IsA("BasePart") then
			part = filter
		end
	end
	stopWatching()
	selectedBlock = block
	selectedPart = part
	originalPosition = part.Position
	originalSize = part.Size
	originalCFrame = part.CFrame
	resizeAttempt = 0
	highlight.Adornee = part
	refreshInfo()
	status.Text = "Peça selecionada. Clique em Mover +4.5 X (grade) uma vez e olhe o F9 e a peça."
	print("[BuildModeDiag4] selecionado bloco=" .. block:GetFullName() .. " parte=" .. part:GetFullName())
	print("[BuildModeDiag4] posição original=" .. fmtVector(originalPosition) .. " tamanho original=" .. fmtVector(originalSize))
	local okAttrs, attributes = pcall(function()
		return block:GetAttributes()
	end)
	if okAttrs and attributes then
		for name, value in pairs(attributes) do
			print("[BuildModeDiag4] atributo Block." .. name .. " = " .. fmtValue(value))
		end
	end
	connect(watchConnections, part:GetPropertyChangedSignal("Position"), refreshInfo)
	connect(watchConnections, part:GetPropertyChangedSignal("Size"), refreshInfo)
	connect(watchConnections, part.AncestryChanged, function(_, newParent)
		if not newParent then
			print("[BuildModeDiag4] peça selecionada saiu do mapa")
			status.Text = "A peça saiu do mapa. Selecione outra descartável."
			highlight.Adornee = nil
			selectedBlock = nil
			selectedPart = nil
			stopWatching()
		end
	end)
end
local function invokePrint(remote, label, args)
	print("[BuildModeDiag4] chamando " .. label)
	for index, arg in ipairs(args) do
		print("[BuildModeDiag4] arg" .. tostring(index) .. " = " .. fmtValue(arg))
	end
	local results = {pcall(function()
		return remote:InvokeServer(table.unpack(args))
	end)}
	local ok = table.remove(results, 1)
	if ok then
		if #results == 0 then
			print("[BuildModeDiag4] resposta: sem retorno")
		else
			for index, value in ipairs(results) do
				print("[BuildModeDiag4] resposta" .. tostring(index) .. " = " .. fmtValue(value))
			end
		end
	else
		print("[BuildModeDiag4] erro: " .. tostring(results[1]))
	end
	return ok
end
local function nearVector(a, b, tolerance)
	return (a - b).Magnitude <= tolerance
end
local function ready(remote, remoteName)
	if busy then
		return false
	end
	if not selectedPart then
		status.Text = "Selecione uma peça descartável primeiro."
		return false
	end
	if not remote then
		status.Text = "Não achei " .. remoteName .. " em ReplicatedStorage.Functions."
		print("[BuildModeDiag4] " .. remoteName .. " não encontrado")
		return false
	end
	return true
end
local function tryMove(deltaX, label)
	if not ready(commitMove, "CommitMove") then
		return
	end
	local beforePosition = selectedPart.Position
	local targetPosition = beforePosition + Vector3.new(deltaX, 0, 0)
	local targetCFrame = CFrame.new(targetPosition) * selectedPart.CFrame.Rotation
	busy = true
	status.Text = label .. ": alvo " .. fmtVector(targetPosition)
	print("[BuildModeDiag4] " .. label .. " antes=" .. fmtVector(beforePosition) .. " alvo=" .. fmtVector(targetPosition))
	task.spawn(function()
		invokePrint(commitMove, "CommitMove(block, cframe)", {selectedBlock, targetCFrame})
		task.wait(0.5)
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag4] depois de " .. label .. ": posição=" .. fmtVector(selectedPart.Position) .. " alvo=" .. fmtVector(targetPosition))
		if nearVector(selectedPart.Position, targetPosition, 0.1) then
			status.Text = label .. " FUNCIONOU: parou no alvo. Manda foto do F9."
			print("[BuildModeDiag4] " .. label .. " FUNCIONOU")
		elseif nearVector(selectedPart.Position, beforePosition, 0.01) then
			status.Text = label .. " não mexeu. Manda foto do F9."
			print("[BuildModeDiag4] " .. label .. " sem mudança de posição")
		else
			status.Text = label .. " mexeu fora do alvo: " .. fmtVector(selectedPart.Position) .. ". Manda foto do F9."
			print("[BuildModeDiag4] " .. label .. " mexeu fora do alvo")
		end
	end)
end
local function resizeFormats(targetSize, targetCFrame)
	return {
		{name = "(block, cframe, size)", args = {selectedBlock, targetCFrame, targetSize}},
		{name = "(block, size)", args = {selectedBlock, targetSize}},
		{name = "(block, size, cframe)", args = {selectedBlock, targetSize, targetCFrame}},
		{name = "(block, cframe)", args = {selectedBlock, targetCFrame}},
	}
end
local function tryResize(deltaX, label)
	if not ready(commitResize, "CommitResize") then
		return
	end
	local beforePosition = selectedPart.Position
	local beforeSize = selectedPart.Size
	local targetSize = beforeSize + Vector3.new(deltaX, 0, 0)
	local centerOffset = selectedPart.CFrame.Rotation * Vector3.new(deltaX / 2, 0, 0)
	local targetPosition = beforePosition + centerOffset
	local targetCFrame = CFrame.new(targetPosition) * selectedPart.CFrame.Rotation
	local formats = resizeFormats(targetSize, targetCFrame)
	resizeAttempt = resizeAttempt + 1
	if resizeAttempt > #formats then
		resizeAttempt = 1
	end
	local format = formats[resizeAttempt]
	busy = true
	status.Text = label .. " formato " .. tostring(resizeAttempt) .. "/" .. tostring(#formats) .. " " .. format.name .. "\nalvo tamanho " .. fmtVector(targetSize) .. " centro " .. fmtVector(targetPosition)
	print("[BuildModeDiag4] " .. label .. " tentativa formato " .. tostring(resizeAttempt) .. "/" .. tostring(#formats) .. " " .. format.name)
	print("[BuildModeDiag4] antes posição=" .. fmtVector(beforePosition) .. " tamanho=" .. fmtVector(beforeSize) .. " alvo tamanho=" .. fmtVector(targetSize) .. " alvo centro=" .. fmtVector(targetPosition))
	task.spawn(function()
		invokePrint(commitResize, "CommitResize" .. format.name, format.args)
		task.wait(0.5)
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag4] depois de " .. label .. ": posição=" .. fmtVector(selectedPart.Position) .. " tamanho=" .. fmtVector(selectedPart.Size) .. " alvo tamanho=" .. fmtVector(targetSize) .. " alvo centro=" .. fmtVector(targetPosition))
		if nearVector(selectedPart.Size, targetSize, 0.1) and nearVector(selectedPart.Position, targetPosition, 0.1) then
			status.Text = label .. " FUNCIONOU com " .. format.name .. ". Manda foto do F9."
			print("[BuildModeDiag4] " .. label .. " FUNCIONOU com " .. format.name)
		elseif nearVector(selectedPart.Size, beforeSize, 0.01) then
			status.Text = label .. " formato " .. tostring(resizeAttempt) .. " não mudou o tamanho. Clique de novo para o próximo formato."
			print("[BuildModeDiag4] " .. label .. " sem mudança de tamanho neste formato")
		else
			status.Text = label .. " mudou fora do alvo: tamanho " .. fmtVector(selectedPart.Size) .. ". Manda foto do F9."
			print("[BuildModeDiag4] " .. label .. " mudou fora do alvo")
		end
	end)
end
local function tryBack()
	if not ready(commitMove, "CommitMove") then
		return
	end
	busy = true
	status.Text = "Voltando para posição " .. fmtVector(originalPosition) .. " tamanho " .. fmtVector(originalSize)
	print("[BuildModeDiag4] voltar antes posição=" .. fmtVector(selectedPart.Position) .. " tamanho=" .. fmtVector(selectedPart.Size) .. " original posição=" .. fmtVector(originalPosition) .. " tamanho=" .. fmtVector(originalSize))
	task.spawn(function()
		if commitResize and not nearVector(selectedPart.Size, originalSize, 0.01) then
			invokePrint(commitResize, "CommitResize(block, cframe, size) voltar", {selectedBlock, originalCFrame, originalSize})
			task.wait(0.5)
		end
		if selectedPart and not nearVector(selectedPart.Position, originalPosition, 0.01) then
			invokePrint(commitMove, "CommitMove(block, cframe) voltar", {selectedBlock, originalCFrame})
			task.wait(0.5)
		end
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag4] depois de voltar: posição=" .. fmtVector(selectedPart.Position) .. " tamanho=" .. fmtVector(selectedPart.Size))
		if nearVector(selectedPart.Position, originalPosition, 0.1) and nearVector(selectedPart.Size, originalSize, 0.1) then
			status.Text = "Voltou ao original."
			print("[BuildModeDiag4] voltou ao original")
		else
			status.Text = "Ainda fora do original. Manda foto do F9."
			print("[BuildModeDiag4] ainda fora do original depois de voltar")
		end
	end)
end
connect(connections, selectButton.MouseButton1Click, function()
	arming = true
	selectButton.Text = "Agora clique numa peça..."
	status.Text = "Clique numa peça descartável do mapa."
	print("[BuildModeDiag4] aguardando clique numa peça descartável")
end)
connect(connections, moveGridButton.MouseButton1Click, function()
	tryMove(4.5, "Mover +4.5 X (grade)")
end)
connect(connections, moveOffButton.MouseButton1Click, function()
	tryMove(1, "Mover +1 X (fora)")
end)
connect(connections, moveHalfButton.MouseButton1Click, function()
	tryMove(2.25, "Mover +2.25 X")
end)
connect(connections, resizeGridButton.MouseButton1Click, function()
	tryResize(4.5, "Resize +4.5 X")
end)
connect(connections, resizeOffButton.MouseButton1Click, function()
	tryResize(1, "Resize +1 X")
end)
connect(connections, backButton.MouseButton1Click, tryBack)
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
	selectButton.Text = "Selecionar peça clicada"
	if result and result.Instance and result.Instance:IsA("BasePart") then
		selectPart(result.Instance)
	else
		status.Text = "Não pegou nenhuma peça. Tente de novo."
		print("[BuildModeDiag4] clique não pegou peça")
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
env.DevHubBuildModeDiag4Cleanup = function()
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
print("[BuildModeDiag4] iniciado CommitMove=" .. tostring(commitMove and commitMove:GetFullName() or "não achei") .. " CommitResize=" .. tostring(commitResize and commitResize:GetFullName() or "não achei"))
print("[BuildModeDiag4] selecione uma peça descartável e clique Mover +4.5 X (grade) primeiro")
