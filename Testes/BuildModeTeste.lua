local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
for _, key in ipairs({"DevHubBuildModeTesteCleanup", "DevHubBuildModeDiagCleanup", "DevHubBuildModeDiag2Cleanup", "DevHubBuildModeDiag3Cleanup"}) do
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
gui.Name = "DevHubBuildModeDiag3"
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
highlight.Name = "DevHubBuildModeDiag3Highlight"
highlight.Color3 = Color3.fromRGB(150, 50, 255)
highlight.LineThickness = 0.08
highlight.SurfaceColor3 = Color3.fromRGB(150, 50, 255)
highlight.SurfaceTransparency = 0.8
highlight.Parent = Workspace
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(320, 372)
frame.Position = UDim2.new(0.5, -160, 0.12, 0)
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
title.Text = "Build Mode Diag 3"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.Parent = frame
local info = Instance.new("TextLabel")
info.BackgroundTransparency = 1
info.Size = UDim2.new(1, -24, 0, 72)
info.Position = UDim2.fromOffset(12, 38)
info.Text = "Selecione uma peça descartável. Cada clique em Mover ou Redimensionar tenta UM formato novo, sempre mirando o mesmo alvo fora da grade."
info.TextColor3 = Color3.fromRGB(220, 180, 255)
info.TextSize = 13
info.Font = Enum.Font.Gotham
info.TextWrapped = true
info.TextYAlignment = Enum.TextYAlignment.Top
info.Parent = frame
local function makeButton(text, y, color)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = color or Color3.fromRGB(100, 40, 180)
	button.Size = UDim2.fromOffset(284, 40)
	button.Position = UDim2.fromOffset(18, y)
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 15
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = frame
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	return button
end
local selectButton = makeButton("Selecionar peça clicada", 116)
local moveButton = makeButton("Mover +1 X (teste)", 164)
local resizeButton = makeButton("Redimensionar +1 X (teste)", 212)
local backButton = makeButton("Voltar", 260, Color3.fromRGB(65, 35, 95))
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -24, 0, 54)
status.Position = UDim2.fromOffset(12, 308)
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
local blockId = nil
local blockIdLabel = nil
local originalPosition = nil
local originalSize = nil
local originalCFrame = nil
local moveTargetPosition = nil
local moveTargetCFrame = nil
local resizeTargetSize = nil
local resizeTargetPosition = nil
local resizeTargetCFrame = nil
local moveAttempt = 0
local resizeAttempt = 0
local backMoveAttempt = 0
local backResizeAttempt = 0
local moveSuccessFormat = nil
local resizeSuccessFormat = nil
local function refreshInfo()
	if not selectedPart then
		return
	end
	local idText = blockIdLabel and (blockIdLabel .. "=" .. tostring(blockId)) or "sem id visível"
	info.Text = "Bloco: " .. selectedBlock:GetFullName() .. "\nParte: " .. selectedPart.Name .. " | " .. idText .. "\nPosição: " .. fmtVector(selectedPart.Position) .. "\nTamanho: " .. fmtVector(selectedPart.Size)
end
local function stopWatching()
	for _, connection in ipairs(watchConnections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(watchConnections)
end
local function findBlockId(block, part)
	local candidates = {}
	local function scanAttributes(object)
		local ok, attributes = pcall(function()
			return object:GetAttributes()
		end)
		if ok and attributes then
			for name, value in pairs(attributes) do
				local lower = string.lower(name)
				print("[BuildModeDiag3] atributo " .. object.Name .. "." .. name .. " = " .. fmtValue(value))
				if string.find(lower, "id", 1, true) or string.find(lower, "guid", 1, true) or string.find(lower, "uuid", 1, true) then
					table.insert(candidates, {label = object.Name .. "@" .. name, value = value})
				end
			end
		end
	end
	scanAttributes(block)
	if part ~= block then
		scanAttributes(part)
	end
	for _, child in ipairs(block:GetChildren()) do
		print("[BuildModeDiag3] filho do bloco: " .. child.Name .. " (" .. child.ClassName .. ")")
		local lower = string.lower(child.Name)
		if (child:IsA("StringValue") or child:IsA("IntValue") or child:IsA("NumberValue")) and (string.find(lower, "id", 1, true) or string.find(lower, "guid", 1, true) or string.find(lower, "uuid", 1, true)) then
			table.insert(candidates, {label = child.Name, value = child.Value})
		end
	end
	if candidates[1] then
		return candidates[1].value, candidates[1].label
	end
	return nil, nil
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
	blockId, blockIdLabel = findBlockId(block, part)
	originalPosition = part.Position
	originalSize = part.Size
	originalCFrame = part.CFrame
	moveTargetPosition = nil
	moveTargetCFrame = nil
	resizeTargetSize = nil
	resizeTargetPosition = nil
	resizeTargetCFrame = nil
	moveAttempt = 0
	resizeAttempt = 0
	backMoveAttempt = 0
	backResizeAttempt = 0
	moveSuccessFormat = nil
	resizeSuccessFormat = nil
	highlight.Adornee = part
	refreshInfo()
	status.Text = "Peça selecionada. Clique em Mover +1 X uma vez e olhe o F9 e a peça."
	print("[BuildModeDiag3] selecionado bloco=" .. block:GetFullName() .. " parte=" .. part:GetFullName())
	print("[BuildModeDiag3] posição original=" .. fmtVector(originalPosition) .. " tamanho original=" .. fmtVector(originalSize) .. " id=" .. tostring(blockIdLabel) .. ":" .. tostring(blockId))
	connect(watchConnections, part:GetPropertyChangedSignal("Position"), refreshInfo)
	connect(watchConnections, part:GetPropertyChangedSignal("Size"), refreshInfo)
	connect(watchConnections, part.AncestryChanged, function(_, newParent)
		if not newParent then
			print("[BuildModeDiag3] peça selecionada saiu do mapa")
			status.Text = "A peça saiu do mapa. Selecione outra descartável."
			highlight.Adornee = nil
			selectedBlock = nil
			selectedPart = nil
			stopWatching()
		end
	end)
end
local function moveFormats(targetPosition, targetCFrame)
	local formats = {
		{name = "(block, cframe)", args = {selectedBlock, targetCFrame}},
		{name = "(block, position)", args = {selectedBlock, targetPosition}},
		{name = "(mouseFilterPart, cframe)", args = {selectedPart, targetCFrame}},
		{name = "(mouseFilterPart, position)", args = {selectedPart, targetPosition}},
		{name = "(cframe, block)", args = {targetCFrame, selectedBlock}},
		{name = "({Block=block, CFrame=cframe})", args = {{Block = selectedBlock, CFrame = targetCFrame}}},
	}
	if blockId ~= nil then
		table.insert(formats, 4, {name = "(blockId, cframe)", args = {blockId, targetCFrame}})
		table.insert(formats, {name = "(blockId, position)", args = {blockId, targetPosition}})
	end
	return formats
end
local function resizeFormats(targetSize, targetPosition, targetCFrame)
	local formats = {
		{name = "(block, size, cframe)", args = {selectedBlock, targetSize, targetCFrame}},
		{name = "(block, size, position)", args = {selectedBlock, targetSize, targetPosition}},
		{name = "(block, cframe, size)", args = {selectedBlock, targetCFrame, targetSize}},
		{name = "(mouseFilterPart, size, cframe)", args = {selectedPart, targetSize, targetCFrame}},
		{name = "(block, size)", args = {selectedBlock, targetSize}},
		{name = "({Block=block, Size=size, CFrame=cframe})", args = {{Block = selectedBlock, Size = targetSize, CFrame = targetCFrame}}},
	}
	if blockId ~= nil then
		table.insert(formats, 4, {name = "(blockId, size, cframe)", args = {blockId, targetSize, targetCFrame}})
	end
	return formats
end
local function invokeOnce(remote, remoteName, format, attemptNumber, totalFormats)
	print("[BuildModeDiag3] tentativa " .. tostring(attemptNumber) .. "/" .. tostring(totalFormats) .. " " .. remoteName .. ":InvokeServer" .. format.name)
	for index, arg in ipairs(format.args) do
		print("[BuildModeDiag3] arg" .. tostring(index) .. " = " .. fmtValue(arg))
	end
	local results = {pcall(function()
		return remote:InvokeServer(table.unpack(format.args))
	end)}
	local ok = table.remove(results, 1)
	if ok then
		if #results == 0 then
			print("[BuildModeDiag3] resposta: sem retorno")
		else
			for index, value in ipairs(results) do
				print("[BuildModeDiag3] resposta" .. tostring(index) .. " = " .. fmtValue(value))
			end
		end
	else
		print("[BuildModeDiag3] erro: " .. tostring(results[1]))
	end
	return ok
end
local function nearVector(a, b, tolerance)
	return (a - b).Magnitude <= tolerance
end
local function tryMove()
	if busy then
		return
	end
	if not selectedPart then
		status.Text = "Selecione uma peça descartável primeiro."
		return
	end
	if not commitMove then
		status.Text = "Não achei CommitMove em ReplicatedStorage.Functions."
		print("[BuildModeDiag3] CommitMove não encontrado")
		return
	end
	if moveSuccessFormat then
		status.Text = "Mover já deu certo com " .. moveSuccessFormat .. ". Use Voltar ou selecione outra peça."
		print("[BuildModeDiag3] mover já confirmado, não vou repetir")
		return
	end
	if not moveTargetPosition then
		moveTargetPosition = originalPosition + Vector3.new(1, 0, 0)
		moveTargetCFrame = CFrame.new(moveTargetPosition) * originalCFrame.Rotation
		print("[BuildModeDiag3] alvo fixo de mover=" .. fmtVector(moveTargetPosition) .. " (original + 1 X, fora da grade)")
	end
	local formats = moveFormats(moveTargetPosition, moveTargetCFrame)
	if moveAttempt >= #formats then
		status.Text = "Acabaram os formatos de mover. Manda foto do F9."
		print("[BuildModeDiag3] acabaram os formatos de mover")
		return
	end
	moveAttempt = moveAttempt + 1
	local format = formats[moveAttempt]
	busy = true
	status.Text = "Tentando mover, formato " .. tostring(moveAttempt) .. "/" .. tostring(#formats) .. ": " .. format.name
	task.spawn(function()
		local before = selectedPart.Position
		invokeOnce(commitMove, "CommitMove", format, moveAttempt, #formats)
		task.wait(0.5)
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag3] depois de mover: posição=" .. fmtVector(selectedPart.Position) .. " alvo=" .. fmtVector(moveTargetPosition))
		if nearVector(selectedPart.Position, moveTargetPosition, 0.1) then
			moveSuccessFormat = format.name
			status.Text = "SUCESSO aparente mover: " .. format.name .. "\nManda foto do F9 e da peça. Não clique em Mover de novo."
			print("[BuildModeDiag3] SUCESSO aparente mover com " .. format.name)
		elseif nearVector(selectedPart.Position, before, 0.01) then
			status.Text = "Formato " .. tostring(moveAttempt) .. " não mexeu. Clique em Mover de novo para o próximo formato."
			print("[BuildModeDiag3] sem mudança de posição neste formato")
		else
			status.Text = "A peça mexeu, mas não parou no alvo de +1. Não clique em Mover de novo; manda foto do F9."
			print("[BuildModeDiag3] mexeu fora do alvo, parando para não duplicar")
			moveSuccessFormat = "mexeu fora do alvo: " .. format.name
		end
	end)
end
local function tryResize()
	if busy then
		return
	end
	if not selectedPart then
		status.Text = "Selecione uma peça descartável primeiro."
		return
	end
	if not commitResize then
		status.Text = "Não achei CommitResize em ReplicatedStorage.Functions."
		print("[BuildModeDiag3] CommitResize não encontrado")
		return
	end
	if resizeSuccessFormat then
		status.Text = "Redimensionar já deu certo com " .. resizeSuccessFormat .. ". Use Voltar ou selecione outra peça."
		print("[BuildModeDiag3] redimensionar já confirmado, não vou repetir")
		return
	end
	if not resizeTargetSize then
		resizeTargetSize = originalSize + Vector3.new(1, 0, 0)
		resizeTargetPosition = originalPosition + Vector3.new(0.5, 0, 0)
		resizeTargetCFrame = CFrame.new(resizeTargetPosition) * originalCFrame.Rotation
		print("[BuildModeDiag3] alvo fixo de redimensionar tamanho=" .. fmtVector(resizeTargetSize) .. " centro=" .. fmtVector(resizeTargetPosition))
	end
	local formats = resizeFormats(resizeTargetSize, resizeTargetPosition, resizeTargetCFrame)
	if resizeAttempt >= #formats then
		status.Text = "Acabaram os formatos de redimensionar. Manda foto do F9."
		print("[BuildModeDiag3] acabaram os formatos de redimensionar")
		return
	end
	resizeAttempt = resizeAttempt + 1
	local format = formats[resizeAttempt]
	busy = true
	status.Text = "Tentando redimensionar, formato " .. tostring(resizeAttempt) .. "/" .. tostring(#formats) .. ": " .. format.name
	task.spawn(function()
		local beforeSize = selectedPart.Size
		invokeOnce(commitResize, "CommitResize", format, resizeAttempt, #formats)
		task.wait(0.5)
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag3] depois de redimensionar: tamanho=" .. fmtVector(selectedPart.Size) .. " posição=" .. fmtVector(selectedPart.Position) .. " alvo tamanho=" .. fmtVector(resizeTargetSize) .. " alvo centro=" .. fmtVector(resizeTargetPosition))
		if nearVector(selectedPart.Size, resizeTargetSize, 0.1) and nearVector(selectedPart.Position, resizeTargetPosition, 0.1) then
			resizeSuccessFormat = format.name
			status.Text = "SUCESSO aparente redimensionar: " .. format.name .. "\nManda foto do F9 e da peça."
			print("[BuildModeDiag3] SUCESSO aparente redimensionar com " .. format.name)
		elseif nearVector(selectedPart.Size, beforeSize, 0.01) then
			status.Text = "Formato " .. tostring(resizeAttempt) .. " não mudou o tamanho. Clique em Redimensionar de novo para o próximo."
			print("[BuildModeDiag3] sem mudança de tamanho neste formato")
		else
			status.Text = "O tamanho mudou fora do alvo. Não clique de novo; manda foto do F9."
			print("[BuildModeDiag3] tamanho mudou fora do alvo, parando para não duplicar")
			resizeSuccessFormat = "mudou fora do alvo: " .. format.name
		end
	end)
end
local function tryBack()
	if busy then
		return
	end
	if not selectedPart then
		status.Text = "Selecione uma peça descartável primeiro."
		return
	end
	local positionOff = not nearVector(selectedPart.Position, originalPosition, 0.1)
	local sizeOff = not nearVector(selectedPart.Size, originalSize, 0.1)
	if not positionOff and not sizeOff then
		moveTargetPosition = nil
		resizeTargetSize = nil
		moveAttempt = 0
		resizeAttempt = 0
		moveSuccessFormat = nil
		resizeSuccessFormat = nil
		status.Text = "Já está na posição e tamanho originais."
		print("[BuildModeDiag3] voltar: já está no original")
		return
	end
	busy = true
	task.spawn(function()
		if sizeOff and commitResize then
			local formats = resizeFormats(originalSize, originalPosition, originalCFrame)
			local format = nil
			if resizeSuccessFormat then
				for _, candidate in ipairs(formats) do
					if candidate.name == resizeSuccessFormat then
						format = candidate
						break
					end
				end
			end
			if not format then
				backResizeAttempt = backResizeAttempt + 1
				if backResizeAttempt > #formats then
					backResizeAttempt = 1
				end
				format = formats[backResizeAttempt]
			end
			status.Text = "Voltando tamanho com " .. format.name
			print("[BuildModeDiag3] voltar tamanho para " .. fmtVector(originalSize) .. " centro " .. fmtVector(originalPosition))
			invokeOnce(commitResize, "CommitResize", format, backResizeAttempt, #formats)
			task.wait(0.5)
		elseif positionOff and commitMove then
			local formats = moveFormats(originalPosition, originalCFrame)
			local format = nil
			if moveSuccessFormat then
				for _, candidate in ipairs(formats) do
					if candidate.name == moveSuccessFormat then
						format = candidate
						break
					end
				end
			end
			if not format then
				backMoveAttempt = backMoveAttempt + 1
				if backMoveAttempt > #formats then
					backMoveAttempt = 1
				end
				format = formats[backMoveAttempt]
			end
			status.Text = "Voltando posição com " .. format.name
			print("[BuildModeDiag3] voltar posição para " .. fmtVector(originalPosition))
			invokeOnce(commitMove, "CommitMove", format, backMoveAttempt, #formats)
			task.wait(0.5)
		end
		busy = false
		if not selectedPart then
			return
		end
		refreshInfo()
		print("[BuildModeDiag3] depois de voltar: posição=" .. fmtVector(selectedPart.Position) .. " tamanho=" .. fmtVector(selectedPart.Size))
		if nearVector(selectedPart.Position, originalPosition, 0.1) and nearVector(selectedPart.Size, originalSize, 0.1) then
			moveTargetPosition = nil
			moveTargetCFrame = nil
			resizeTargetSize = nil
			resizeTargetPosition = nil
			resizeTargetCFrame = nil
			moveAttempt = 0
			resizeAttempt = 0
			backMoveAttempt = 0
			backResizeAttempt = 0
			moveSuccessFormat = nil
			resizeSuccessFormat = nil
			status.Text = "Voltou ao original. Pode testar de novo ou selecionar outra peça."
			print("[BuildModeDiag3] voltou ao original")
		else
			status.Text = "Ainda não voltou tudo. Clique em Voltar de novo e olhe o F9."
			print("[BuildModeDiag3] ainda fora do original depois de voltar")
		end
	end)
end
connect(connections, selectButton.MouseButton1Click, function()
	arming = true
	selectButton.Text = "Agora clique numa peça..."
	status.Text = "Clique numa peça descartável do mapa."
	print("[BuildModeDiag3] aguardando clique numa peça descartável")
end)
connect(connections, moveButton.MouseButton1Click, tryMove)
connect(connections, resizeButton.MouseButton1Click, tryResize)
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
		print("[BuildModeDiag3] clique não pegou peça")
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
env.DevHubBuildModeDiag3Cleanup = function()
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
print("[BuildModeDiag3] iniciado CommitMove=" .. tostring(commitMove and commitMove:GetFullName() or "não achei") .. " CommitResize=" .. tostring(commitResize and commitResize:GetFullName() or "não achei"))
print("[BuildModeDiag3] selecione uma peça descartável, clique Mover +1 X uma vez por formato e olhe o F9")
