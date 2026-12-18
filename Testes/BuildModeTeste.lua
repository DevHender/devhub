local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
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
	print("[BuildModeDiag7]", ...)
end
local functionsFolder = ReplicatedStorage:FindFirstChild("Functions") or ReplicatedStorage:FindFirstChild("Functions", true)
local commitMove = functionsFolder and functionsFolder:FindFirstChild("CommitMove")
local commitResize = functionsFolder and functionsFolder:FindFirstChild("CommitResize")
local presets = {0.1, 0.25, 0.5, 1, 2, 4.5, 9}
local moveStuds = 1
local resizeStuds = 1
local gridStep = 4.5
local mouseHeld = false
local ignorePointer = false
local session = nil
local pendingEvent = nil
local processScheduled = false
local finalizeToken = 0
local watched = setmetatable({}, {__mode = "k"})
local correcting = setmetatable({}, {__mode = "k"})
local lastKnown = setmetatable({}, {__mode = "k"})
local blockState = setmetatable({}, {__mode = "k"})
local graceSession = nil
local enforceUntil = 0
local function clampStuds(value)
	value = tonumber(value) or 1
	return math.clamp(value, 0.1, 50)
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
local function fmtVector(value)
	return string.format("(%.3f, %.3f, %.3f)", value.X, value.Y, value.Z)
end
local function signOf(value)
	if value > 0.001 then
		return 1
	end
	if value < -0.001 then
		return -1
	end
	return 0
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
local function largestSolid(container)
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
local function syncFilter(container)
	local filter = filterPart(container)
	local reference = largestSolid(container)
	if filter and reference then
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
frame.Size = UDim2.fromOffset(310, 330)
frame.Position = UDim2.new(0.5, -155, 0.5, -165)
frame.BorderSizePixel = 0
frame.Parent = gui
makeCorner(frame, 14)
makeStroke(frame, Color3.fromRGB(100, 40, 180), 2)
local title = makeLabel(frame, "Build Mode Livre 7", UDim2.new(1, -44, 0, 34), UDim2.fromOffset(0, 2), 18, Color3.fromRGB(255, 255, 255), true)
title.Name = "Title"
title.Active = true
local hint = makeLabel(frame, "Use as ferramentas 5 e 6 do Piggy", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 34), 12, Color3.fromRGB(200, 150, 255), false)
hint.Name = "Hint"
local status = makeLabel(frame, "Deixe mover 1 e redimensionar 1. Arraste com a ferramenta 6, depois com a 5.", UDim2.new(1, -24, 0, 72), UDim2.fromOffset(12, 246), 12, Color3.fromRGB(220, 180, 255), false)
status.Name = "Status"
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
local function setStatus(text)
	status.Text = text
end
local editor = Instance.new("Frame")
editor.Name = "Editor"
editor.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
editor.Size = UDim2.fromOffset(260, 132)
editor.Position = UDim2.fromOffset(25, 80)
editor.BorderSizePixel = 0
editor.Visible = false
editor.ZIndex = 10
editor.Parent = frame
makeCorner(editor, 12)
makeStroke(editor, Color3.fromRGB(150, 50, 255), 2)
local editorTitle = makeLabel(editor, "Studs", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 6), 16, Color3.fromRGB(255, 255, 255), true)
editorTitle.ZIndex = 11
local editorHint = makeLabel(editor, "Mínimo 0.1, máximo 50", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 34), 12, Color3.fromRGB(200, 150, 255), false)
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
local editing = nil
local refreshValues = nil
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
	log("passo alterado: mover =", tostring(moveStuds), "redimensionar =", tostring(resizeStuds))
	setStatus("Mover " .. formatStuds(moveStuds) .. " por salto, redimensionar " .. formatStuds(resizeStuds) .. " por salto.")
	closeEditor()
end
connect(editorOk.MouseButton1Click, applyEditor)
connect(editorCancel.MouseButton1Click, closeEditor)
connect(editorBox.FocusLost, function(enterPressed)
	if enterPressed and editor.Visible then
		applyEditor()
	end
end)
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
		log("passo alterado: mover =", tostring(moveStuds), "redimensionar =", tostring(resizeStuds))
	end)
	connect(right.MouseButton1Click, function()
		if kind == "move" then
			moveStuds = nextPreset(moveStuds, 1)
		else
			resizeStuds = nextPreset(resizeStuds, 1)
		end
		refreshValues()
		log("passo alterado: mover =", tostring(moveStuds), "redimensionar =", tostring(resizeStuds))
	end)
	connect(middle.MouseButton1Click, function()
		openEditor(kind)
	end)
	return middle
end
local moveValue = makeControl(58, "MOVER (ferramenta 6)", "move")
local resizeValue = makeControl(132, "REDIMENSIONAR (ferramenta 5)", "resize")
refreshValues = function()
	moveValue.Text = formatStuds(moveStuds)
	resizeValue.Text = formatStuds(resizeStuds)
end
refreshValues()
local function applyMoveLocal(container, targetCF)
	correcting[container] = true
	if container:IsA("Model") then
		container:PivotTo(targetCF)
	else
		container.CFrame = targetCF
	end
	correcting[container] = nil
end
local function applyResizeLocal(active)
	local container = active.container
	correcting[container] = true
	local worldShift = active.rotCF:VectorToWorldSpace(active.shiftLocal)
	for _, entry in ipairs(active.startParts) do
		if entry.part.Parent and entry.part.Name ~= "MouseFilterPart" then
			local newSize = Vector3.new(
				math.max(0.05, entry.size.X + active.deltaSize.X),
				math.max(0.05, entry.size.Y + active.deltaSize.Y),
				math.max(0.05, entry.size.Z + active.deltaSize.Z)
			)
			entry.part.Size = newSize
			entry.part.CFrame = CFrame.new(entry.cframe.Position + worldShift) * entry.cframe.Rotation
		end
	end
	syncFilter(container)
	correcting[container] = nil
end
local function commitSession(active)
	local container = active.container
	if not container or not container.Parent then
		log("confirmar: peça sumiu")
		return
	end
	if active.kind == "resize" then
		applyResizeLocal(active)
		if commitResize then
			local ok, response = pcall(function()
				return commitResize:InvokeServer(container, resizeArgs(container))
			end)
			log("CommitResize", ok and "resposta:" or "erro:", tostring(response), "tamanho alvo", fmtVector(active.correctedSize), "pos alvo", fmtVector(active.correctedPos))
		else
			log("CommitResize não encontrado")
		end
	else
		applyMoveLocal(container, active.correctedCF)
		if commitMove then
			local ok, response = pcall(function()
				return commitMove:InvokeServer(container, active.correctedCF)
			end)
			log("CommitMove", ok and "resposta:" or "erro:", tostring(response), "pos alvo", fmtVector(active.correctedPos))
		else
			log("CommitMove não encontrado")
		end
	end
end
local function checkFinal(active, attempt)
	task.spawn(function()
		task.wait(0.6)
		if session then
			return
		end
		local container = active.container
		if not container or not container.Parent then
			log("checagem final: peça sumiu")
			graceSession = nil
			return
		end
		local filter = filterPart(container)
		if not filter then
			log("checagem final: sem MouseFilterPart")
			graceSession = nil
			return
		end
		local posDiff = (filter.Position - active.correctedPos).Magnitude
		local sizeDiff = (filter.Size - active.correctedSize).Magnitude
		log("checagem final: pos", fmtVector(filter.Position), "tamanho", fmtVector(filter.Size), "dif pos", string.format("%.3f", posDiff), "dif tamanho", string.format("%.3f", sizeDiff))
		if posDiff < 0.15 and sizeDiff < 0.15 then
			log("servidor MANTEVE fora da grade")
			setStatus("Funcionou: servidor manteve fora da grade. Testa a outra ferramenta.")
			graceSession = nil
			return
		end
		if attempt < 2 then
			log("servidor mudou, reaplicando e confirmando de novo")
			setStatus("Servidor mudou a peça, reaplicando uma vez. Olhe o F9.")
			graceSession = active
			enforceUntil = tick() + 1.2
			commitSession(active)
			checkFinal(active, attempt + 1)
		else
			log("servidor REVERTEU mesmo reaplicando")
			setStatus("Servidor reverteu mesmo reaplicando. Manda foto do F9.")
			graceSession = nil
		end
	end)
end
local function finalizeSession(active)
	finalizeToken = finalizeToken + 1
	local token = finalizeToken
	graceSession = active
	enforceUntil = tick() + 1.4
	task.spawn(function()
		task.wait(0.35)
		if token ~= finalizeToken or session then
			return
		end
		if not active.changed then
			log("arrasto sem salto de grade, nada para confirmar")
			graceSession = nil
			return
		end
		log("soltou, confirmando", active.kind, "saltos", fmtVector(active.ticks), "pos alvo", fmtVector(active.correctedPos), "tamanho alvo", fmtVector(active.correctedSize))
		setStatus("Confirmando no servidor...")
		commitSession(active)
		checkFinal(active, 1)
	end)
end
local function startSession(container, filter, prevPos, prevSize, gamePos, gameSize)
	graceSession = nil
	local stored = blockState[container]
	local gameStartPos = prevPos
	local gameStartSize = prevSize
	if stored and (stored.correctedPos - prevPos).Magnitude < 0.2 and (stored.correctedSize - prevSize).Magnitude < 0.2 then
		gameStartPos = stored.gamePos
		gameStartSize = stored.gameSize
	end
	local rotation = filter.CFrame.Rotation
	local startParts = {}
	for _, part in ipairs(partsOf(container)) do
		local startSize = Vector3.new(
			math.max(0.05, part.Size.X - (gameSize.X - prevSize.X)),
			math.max(0.05, part.Size.Y - (gameSize.Y - prevSize.Y)),
			math.max(0.05, part.Size.Z - (gameSize.Z - prevSize.Z))
		)
		table.insert(startParts, {
			part = part,
			cframe = CFrame.new(part.CFrame.Position - (gamePos - prevPos)) * part.CFrame.Rotation,
			size = startSize,
		})
	end
	local active = {
		container = container,
		filter = filter,
		kind = "move",
		startPos = prevPos,
		startSize = prevSize,
		gameStartPos = gameStartPos,
		gameStartSize = gameStartSize,
		rotation = rotation,
		rotCF = CFrame.new(Vector3.zero) * rotation,
		pivotOffset = pivotOf(container).Position - gamePos,
		startParts = startParts,
		ticks = Vector3.zero,
		deltaSize = Vector3.zero,
		shiftLocal = Vector3.zero,
		dirLocal = Vector3.zero,
		dirSet = {},
		correctedPos = prevPos,
		correctedSize = prevSize,
		correctedCF = CFrame.new(prevPos + (pivotOf(container).Position - gamePos)) * rotation,
		changed = false,
	}
	session = active
	log("arrasto começou em", container:GetFullName(), "pos inicial", fmtVector(prevPos), "tamanho inicial", fmtVector(prevSize), "grade inicial", fmtVector(gameStartPos), fmtVector(gameStartSize))
	setStatus("Arrastando: corrigindo para o passo escolhido...")
	return active
end
local function processGameState(active, gamePos, gameSize)
	local container = active.container
	local filter = active.filter
	if not container.Parent or not filter.Parent then
		return
	end
	local sizeTicks = Vector3.new(
		math.round((gameSize.X - active.gameStartSize.X) / gridStep),
		math.round((gameSize.Y - active.gameStartSize.Y) / gridStep),
		math.round((gameSize.Z - active.gameStartSize.Z) / gridStep)
	)
	if sizeTicks.Magnitude > 0 or active.kind == "resize" then
		active.kind = "resize"
		local centerLocalDelta = active.rotCF:VectorToObjectSpace(gamePos - active.gameStartPos)
		local dir = active.dirLocal
		local dirX, dirY, dirZ = dir.X, dir.Y, dir.Z
		if sizeTicks.X ~= 0 and not active.dirSet.X then
			dirX = signOf(centerLocalDelta.X)
			active.dirSet.X = true
		end
		if sizeTicks.Y ~= 0 and not active.dirSet.Y then
			dirY = signOf(centerLocalDelta.Y)
			active.dirSet.Y = true
		end
		if sizeTicks.Z ~= 0 and not active.dirSet.Z then
			dirZ = signOf(centerLocalDelta.Z)
			active.dirSet.Z = true
		end
		active.dirLocal = Vector3.new(dirX, dirY, dirZ)
		local wantedSize = active.startSize + sizeTicks * resizeStuds
		local correctedSize = Vector3.new(
			math.max(0.05, wantedSize.X),
			math.max(0.05, wantedSize.Y),
			math.max(0.05, wantedSize.Z)
		)
		local effectiveDelta = correctedSize - active.startSize
		local shiftLocal = Vector3.new(
			active.dirLocal.X * effectiveDelta.X / 2,
			active.dirLocal.Y * effectiveDelta.Y / 2,
			active.dirLocal.Z * effectiveDelta.Z / 2
		)
		local changedTicks = sizeTicks ~= active.ticks
		active.ticks = sizeTicks
		active.deltaSize = effectiveDelta
		active.shiftLocal = shiftLocal
		active.correctedSize = correctedSize
		active.correctedPos = active.startPos + active.rotCF:VectorToWorldSpace(shiftLocal)
		active.correctedCF = CFrame.new(active.correctedPos + active.pivotOffset) * active.rotation
		active.changed = sizeTicks.Magnitude > 0
		applyResizeLocal(active)
		blockState[container] = {
			gamePos = active.gameStartPos + active.rotCF:VectorToWorldSpace(Vector3.new(active.dirLocal.X * sizeTicks.X * gridStep / 2, active.dirLocal.Y * sizeTicks.Y * gridStep / 2, active.dirLocal.Z * sizeTicks.Z * gridStep / 2)),
			gameSize = active.gameStartSize + sizeTicks * gridStep,
			correctedPos = active.correctedPos,
			correctedSize = active.correctedSize,
		}
		if changedTicks then
			log("resize corrigido: saltos", fmtVector(sizeTicks), "passo", tostring(resizeStuds), "direção", fmtVector(active.dirLocal), "tamanho", fmtVector(active.correctedSize), "pos", fmtVector(active.correctedPos))
		end
	else
		active.kind = "move"
		local localGameDelta = active.rotCF:VectorToObjectSpace(gamePos - active.gameStartPos)
		local ticks = Vector3.new(
			math.round(localGameDelta.X / gridStep),
			math.round(localGameDelta.Y / gridStep),
			math.round(localGameDelta.Z / gridStep)
		)
		local changedTicks = ticks ~= active.ticks
		active.ticks = ticks
		active.deltaSize = Vector3.zero
		active.shiftLocal = Vector3.zero
		active.correctedSize = active.startSize
		active.correctedPos = active.startPos + active.rotCF:VectorToWorldSpace(ticks * moveStuds)
		active.correctedCF = CFrame.new(active.correctedPos + active.pivotOffset) * active.rotation
		active.changed = ticks.Magnitude > 0
		applyMoveLocal(container, active.correctedCF)
		blockState[container] = {
			gamePos = active.gameStartPos + active.rotCF:VectorToWorldSpace(ticks * gridStep),
			gameSize = active.gameStartSize,
			correctedPos = active.correctedPos,
			correctedSize = active.correctedSize,
		}
		if changedTicks then
			log("move corrigido: saltos", fmtVector(ticks), "passo", tostring(moveStuds), "pos", fmtVector(active.correctedPos))
		end
	end
	lastKnown[filter] = {pos = filter.Position, size = filter.Size}
end
local function processEvent(event)
	local container = event.container
	local filter = event.filter
	if not container.Parent or not filter.Parent then
		return
	end
	local active = session or graceSession
	if active and active.container ~= container then
		log("ignorando mudança de outra peça durante o arrasto:", container:GetFullName())
		return
	end
	if not active then
		active = startSession(container, filter, event.prevPos, event.prevSize, event.gamePos, event.gameSize)
	end
	processGameState(active, event.gamePos, event.gameSize)
	if not mouseHeld and session == active then
		session = nil
		finalizeSession(active)
	end
end
local function scheduleProcess()
	if processScheduled then
		return
	end
	processScheduled = true
	task.spawn(function()
		task.wait()
		processScheduled = false
		local event = pendingEvent
		pendingEvent = nil
		if event then
			processEvent(event)
		end
	end)
end
local function onFilterChanged(filter)
	local container = resolveContainer(filter)
	if not container then
		return
	end
	if correcting[container] then
		return
	end
	local known = lastKnown[filter]
	if not known then
		lastKnown[filter] = {pos = filter.Position, size = filter.Size}
		return
	end
	if ignorePointer then
		lastKnown[filter] = {pos = filter.Position, size = filter.Size}
		return
	end
	if not mouseHeld and not (graceSession and graceSession.container == container) then
		lastKnown[filter] = {pos = filter.Position, size = filter.Size}
		blockState[container] = {gamePos = filter.Position, gameSize = filter.Size, correctedPos = filter.Position, correctedSize = filter.Size}
		return
	end
	local current = session or graceSession
	if current and current.container == container and (filter.Position - current.correctedPos).Magnitude < 0.02 and (filter.Size - current.correctedSize).Magnitude < 0.02 then
		lastKnown[filter] = {pos = filter.Position, size = filter.Size}
		return
	end
	if (session or graceSession) and (session or graceSession).container ~= container then
		lastKnown[filter] = {pos = filter.Position, size = filter.Size}
		return
	end
	if pendingEvent and pendingEvent.container == container then
		pendingEvent.gamePos = filter.Position
		pendingEvent.gameSize = filter.Size
	else
		pendingEvent = {
			container = container,
			filter = filter,
			prevPos = known.pos,
			prevSize = known.size,
			gamePos = filter.Position,
			gameSize = filter.Size,
		}
	end
	scheduleProcess()
end
local watchedCount = 0
local function watchFilter(filter)
	if watched[filter] then
		return
	end
	watched[filter] = true
	watchedCount = watchedCount + 1
	lastKnown[filter] = {pos = filter.Position, size = filter.Size}
	connect(filter:GetPropertyChangedSignal("Position"), function()
		onFilterChanged(filter)
	end)
	connect(filter:GetPropertyChangedSignal("Size"), function()
		onFilterChanged(filter)
	end)
end
local function scanBuildModel(buildModel)
	for _, object in ipairs(buildModel:GetDescendants()) do
		if object.Name == "MouseFilterPart" and object:IsA("BasePart") then
			watchFilter(object)
		end
	end
end
local function hookBuildModel(buildModel)
	scanBuildModel(buildModel)
	connect(buildModel.DescendantAdded, function(object)
		if object.Name == "MouseFilterPart" and object:IsA("BasePart") then
			task.defer(function()
				if object.Parent then
					watchFilter(object)
				end
			end)
		end
	end)
	log("observando BuildModel, peças com MouseFilterPart:", tostring(watchedCount))
end
local buildModel = Workspace:FindFirstChild("BuildModel")
if buildModel then
	hookBuildModel(buildModel)
else
	log("BuildModel ainda não existe, aguardando aparecer")
end
connect(Workspace.ChildAdded, function(child)
	if child.Name == "BuildModel" then
		task.defer(function()
			if child.Parent then
				hookBuildModel(child)
			end
		end)
	end
end)
connect(RunService.Heartbeat, function()
	local active = session or graceSession
	if not active then
		return
	end
	if not mouseHeld and tick() > enforceUntil then
		return
	end
	local filter = active.filter
	if not filter or not filter.Parent or correcting[active.container] then
		return
	end
	if (filter.Position - active.correctedPos).Magnitude > 0.02 or (filter.Size - active.correctedSize).Magnitude > 0.02 then
		processGameState(active, filter.Position, filter.Size)
	end
end)
local function pointerOverFrame(position)
	local framePosition = frame.AbsolutePosition
	local frameSize = frame.AbsoluteSize
	return position.X >= framePosition.X and position.X <= framePosition.X + frameSize.X and position.Y >= framePosition.Y and position.Y <= framePosition.Y + frameSize.Y
end
connect(UserInputService.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if pointerOverFrame(input.Position) then
		ignorePointer = true
		mouseHeld = false
	else
		ignorePointer = false
		mouseHeld = true
		finalizeToken = finalizeToken + 1
	end
end)
connect(UserInputService.InputEnded, function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	mouseHeld = false
	ignorePointer = false
	task.delay(0.05, function()
		if session and not mouseHeld then
			local finished = session
			session = nil
			finalizeSession(finished)
		end
	end)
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
local closeButton = makeButton(frame, "X", UDim2.fromOffset(34, 30), UDim2.fromOffset(266, 4), Color3.fromRGB(65, 35, 95))
env.DevHubBuildModeTesteCleanup = function()
	finalizeToken = finalizeToken + 1
	session = nil
	graceSession = nil
	pendingEvent = nil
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
connect(closeButton.MouseButton1Click, function()
	log("fechado pelo botão X")
	env.DevHubBuildModeTesteCleanup()
end)
log("iniciado. CommitMove =", tostring(commitMove ~= nil), "CommitResize =", tostring(commitResize ~= nil), "mover =", tostring(moveStuds), "redimensionar =", tostring(resizeStuds))
log("deixe 1 e 1, arraste com a ferramenta 6 e depois redimensione com a 5")
