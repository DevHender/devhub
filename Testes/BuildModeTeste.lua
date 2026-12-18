local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()
local env = getgenv and getgenv() or _G
for _, key in ipairs({"DevHubBuildModeTesteCleanup", "DevHubBuildModeDiagCleanup"}) do
	if env[key] then
		pcall(env[key])
		env[key] = nil
	end
end
local connections = {}
local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end
local function log(...)
	print("[BuildModeDiag5]", ...)
end
local functionsFolder = ReplicatedStorage:FindFirstChild("Functions") or ReplicatedStorage:FindFirstChild("Functions", true)
local commitMove = functionsFolder and functionsFolder:FindFirstChild("CommitMove")
local commitResize = functionsFolder and functionsFolder:FindFirstChild("CommitResize")
local selected = nil
local original = nil
local selecting = false
local busy = false
local function fmtVector(value)
	return string.format("(%.3f, %.3f, %.3f)", value.X, value.Y, value.Z)
end
local function pivotOf(container)
	if container:IsA("Model") then
		return container:GetPivot()
	end
	return container.CFrame
end
local function partsOf(container)
	local parts = {}
	if container:IsA("BasePart") then
		table.insert(parts, container)
	end
	for _, object in ipairs(container:GetDescendants()) do
		if object:IsA("BasePart") then
			table.insert(parts, object)
		end
	end
	return parts
end
local function solidParts(container)
	local parts = {}
	for _, part in ipairs(partsOf(container)) do
		if part.Name ~= "MouseFilterPart" then
			table.insert(parts, part)
		end
	end
	return parts
end
local function filterPart(container)
	for _, part in ipairs(partsOf(container)) do
		if part.Name == "MouseFilterPart" then
			return part
		end
	end
	return nil
end
local function referencePart(container)
	local filter = filterPart(container)
	if filter then
		return filter
	end
	local best = nil
	local bestVolume = 0
	for _, part in ipairs(solidParts(container)) do
		local volume = part.Size.X * part.Size.Y * part.Size.Z
		if volume > bestVolume then
			bestVolume = volume
			best = part
		end
	end
	return best
end
local function describe(container)
	local reference = referencePart(container)
	local sizeText = reference and fmtVector(reference.Size) or "sem parte"
	return "pos=" .. fmtVector(pivotOf(container).Position) .. " tamanho=" .. sizeText
end
local function snapshot(container)
	local data = {pivot = pivotOf(container), parts = {}}
	for _, part in ipairs(partsOf(container)) do
		table.insert(data.parts, {part = part, cframe = part.CFrame, size = part.Size})
	end
	return data
end
local function syncFilter(container)
	local filter = filterPart(container)
	if not filter then
		return
	end
	local reference = nil
	local bestVolume = 0
	for _, part in ipairs(solidParts(container)) do
		local volume = part.Size.X * part.Size.Y * part.Size.Z
		if volume > bestVolume then
			bestVolume = volume
			reference = part
		end
	end
	if reference then
		filter.Size = reference.Size
		filter.CFrame = reference.CFrame
	end
end
local function resizeArgs(container)
	local args = {}
	for _, part in ipairs(solidParts(container)) do
		table.insert(args, part)
		table.insert(args, part.CFrame)
		table.insert(args, part.Size)
	end
	return args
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
end
local function makeStroke(parent, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
end
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(300, 396)
frame.Position = UDim2.new(0.5, -150, 0.5, -198)
frame.BorderSizePixel = 0
frame.Parent = gui
makeCorner(frame, 14)
makeStroke(frame, Color3.fromRGB(100, 40, 180), 2)
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, 0, 0, 34)
title.Position = UDim2.fromOffset(0, 2)
title.Text = "Build Mode Diag 5"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.Parent = frame
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -24, 0, 64)
status.Position = UDim2.fromOffset(12, 322)
status.Text = "Selecione uma peça descartável e teste mover/redimensionar. Olhe o F9."
status.TextColor3 = Color3.fromRGB(220, 180, 255)
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.Parent = frame
local function setStatus(text)
	status.Text = text
end
local function makeButton(text, y, callback)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
	button.Size = UDim2.fromOffset(272, 38)
	button.Position = UDim2.fromOffset(14, y)
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 15
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = frame
	makeCorner(button, 8)
	connect(button.MouseButton1Click, callback)
	return button
end
local function checkReady(actionName)
	if busy then
		log(actionName, "ignorado: ainda esperando o servidor do teste anterior")
		return false
	end
	if not selected or not selected.Parent then
		setStatus("Selecione uma peça descartável primeiro.")
		log(actionName, "sem peça selecionada")
		return false
	end
	return true
end
local function finishLater(container, actionName, expectedPivot, expectedSize)
	task.spawn(function()
		task.wait(0.5)
		if not container or not container.Parent then
			log(actionName, "depois de 0.5s: peça sumiu")
			busy = false
			return
		end
		local finalPivot = pivotOf(container)
		local reference = referencePart(container)
		log(actionName, "depois de 0.5s:", describe(container))
		if expectedPivot then
			local distance = (finalPivot.Position - expectedPivot.Position).Magnitude
			if distance < 0.15 then
				log(actionName, "servidor MANTEVE a posição nova")
				setStatus(actionName .. ": servidor manteve. Veja o F9.")
			else
				log(actionName, "servidor REVERTEU ou mudou a posição, distância do alvo =", string.format("%.3f", distance))
				setStatus(actionName .. ": posição final diferente do alvo. Veja o F9.")
			end
		end
		if expectedSize and reference then
			local difference = (reference.Size - expectedSize).Magnitude
			if difference < 0.15 then
				log(actionName, "servidor MANTEVE o tamanho novo")
				setStatus(actionName .. ": servidor manteve. Veja o F9.")
			else
				log(actionName, "servidor REVERTEU ou mudou o tamanho, diferença =", string.format("%.3f", difference))
				setStatus(actionName .. ": tamanho final diferente do alvo. Veja o F9.")
			end
		end
		busy = false
	end)
end
local function doMove(delta)
	local actionName = "Mover +" .. tostring(delta) .. " X"
	if not checkReady(actionName) then
		return
	end
	if not commitMove then
		log(actionName, "CommitMove não encontrado")
		setStatus("CommitMove não encontrado. Veja o F9.")
		return
	end
	busy = true
	local container = selected
	local before = pivotOf(container)
	local target = before + Vector3.new(delta, 0, 0)
	log(actionName, "antes:", describe(container))
	if container:IsA("Model") then
		container:PivotTo(target)
	else
		container.CFrame = target
	end
	syncFilter(container)
	log(actionName, "depois local, antes de confirmar:", describe(container))
	local ok, response = pcall(function()
		return commitMove:InvokeServer(container, target)
	end)
	if ok then
		log(actionName, "CommitMove resposta:", tostring(response))
	else
		log(actionName, "CommitMove erro:", tostring(response))
	end
	log(actionName, "logo após confirmar:", describe(container))
	finishLater(container, actionName, target, nil)
end
local function doResize(delta)
	local actionName = "Resize +" .. tostring(delta) .. " X"
	if not checkReady(actionName) then
		return
	end
	if not commitResize then
		log(actionName, "CommitResize não encontrado")
		setStatus("CommitResize não encontrado. Veja o F9.")
		return
	end
	busy = true
	local container = selected
	log(actionName, "antes:", describe(container))
	for _, part in ipairs(solidParts(container)) do
		local shift = part.CFrame.RightVector * (delta / 2)
		part.Size = part.Size + Vector3.new(delta, 0, 0)
		part.CFrame = part.CFrame + shift
	end
	syncFilter(container)
	local reference = referencePart(container)
	local expectedSize = reference and reference.Size or nil
	local expectedPivot = pivotOf(container)
	log(actionName, "depois local, antes de confirmar:", describe(container))
	local args = resizeArgs(container)
	log(actionName, "enviando CommitResize com", tostring(#args / 3), "parte(s)")
	local ok, response = pcall(function()
		return commitResize:InvokeServer(container, args)
	end)
	if ok then
		log(actionName, "CommitResize resposta:", tostring(response))
	else
		log(actionName, "CommitResize erro:", tostring(response))
	end
	log(actionName, "logo após confirmar:", describe(container))
	finishLater(container, actionName, expectedPivot, expectedSize)
end
local function doRestore()
	local actionName = "Voltar"
	if not checkReady(actionName) then
		return
	end
	if not original then
		setStatus("Nada para voltar: selecione uma peça primeiro.")
		return
	end
	busy = true
	local container = selected
	log(actionName, "antes:", describe(container))
	for _, entry in ipairs(original.parts) do
		if entry.part and entry.part.Parent then
			entry.part.Size = entry.size
			entry.part.CFrame = entry.cframe
		end
	end
	syncFilter(container)
	log(actionName, "depois local, antes de confirmar:", describe(container))
	if commitResize then
		local ok, response = pcall(function()
			return commitResize:InvokeServer(container, resizeArgs(container))
		end)
		log(actionName, "CommitResize", ok and "resposta:" or "erro:", tostring(response))
	end
	if commitMove then
		local ok, response = pcall(function()
			return commitMove:InvokeServer(container, original.pivot)
		end)
		log(actionName, "CommitMove", ok and "resposta:" or "erro:", tostring(response))
	end
	log(actionName, "logo após confirmar:", describe(container))
	local reference = referencePart(container)
	finishLater(container, actionName, original.pivot, reference and reference.Size or nil)
end
local function resolveContainer(target)
	local current = target
	while current and current ~= Workspace do
		local parent = current.Parent
		if parent and parent.Name == "BuildModel" then
			return current
		end
		if current.Name == "Block" and (current:IsA("Model") or current:IsA("BasePart")) then
			return current
		end
		current = parent
	end
	return nil
end
local selectButton = makeButton("Selecionar peça clicada", 42, function()
	selecting = true
	setStatus("Clique numa peça descartável do build.")
	log("aguardando clique numa peça descartável")
end)
makeButton("Mover +1 X", 88, function()
	doMove(1)
end)
makeButton("Mover +0.5 X", 134, function()
	doMove(0.5)
end)
makeButton("Resize +1 X", 180, function()
	doResize(1)
end)
makeButton("Resize +0.5 X", 226, function()
	doResize(0.5)
end)
makeButton("Voltar", 272, doRestore)
connect(UserInputService.InputBegan, function(input, processed)
	if not selecting then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local position = input.Position
	local framePosition = frame.AbsolutePosition
	local frameSize = frame.AbsoluteSize
	if position.X >= framePosition.X and position.X <= framePosition.X + frameSize.X and position.Y >= framePosition.Y and position.Y <= framePosition.Y + frameSize.Y then
		return
	end
	local target = mouse.Target
	if not target then
		log("clique sem alvo, tente de novo")
		return
	end
	local container = resolveContainer(target)
	if not container then
		log("clique em", target:GetFullName(), "não achei o bloco pai, tente outra peça")
		setStatus("Não achei o bloco dessa peça. Clique em outra.")
		return
	end
	selecting = false
	selected = container
	original = snapshot(container)
	log("selecionado:", container:GetFullName(), describe(container))
	log("original guardado para o botão Voltar:", describe(container))
	setStatus("Selecionado: " .. container:GetFullName() .. " " .. describe(container))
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
log("iniciado. CommitMove =", tostring(commitMove ~= nil), "CommitResize =", tostring(commitResize ~= nil))
log("selecione uma peça descartável, depois Mover +1 X e Resize +1 X, um de cada vez")
