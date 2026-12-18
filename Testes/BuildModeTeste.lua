local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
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
	print("[BuildModeDiag8]", ...)
end
local functionsFolder = ReplicatedStorage:FindFirstChild("Functions") or ReplicatedStorage:FindFirstChild("Functions", true)
local commitMove = functionsFolder and functionsFolder:FindFirstChild("CommitMove")
local commitResize = functionsFolder and functionsFolder:FindFirstChild("CommitResize")
local presets = {0.1, 0.25, 0.5, 1, 2, 4.5, 9}
local moveStuds = 1
local resizeStuds = 1
local mode = nil
local selected = nil
local dragStart = nil
local dragFace = nil
local actionSeq = 0
local commitBusy = false
local clickActionName = "DevHubBuildModeLivreClick"
local function fmtVector(value)
	return string.format("(%.3f, %.3f, %.3f)", value.X, value.Y, value.Z)
end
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
local function referencePart(container)
	return filterPart(container) or largestSolid(container)
end
local function describe(container)
	local reference = referencePart(container)
	local sizeText = reference and fmtVector(reference.Size) or "sem parte"
	return "pos=" .. fmtVector(pivotOf(container).Position) .. " tamanho=" .. sizeText
end
local function syncFilter(container)
	local filter = filterPart(container)
	local reference = largestSolid(container)
	if filter and reference then
		filter.Size = reference.Size
		filter.CFrame = reference.CFrame
	end
end
local function snapshot(container)
	local data = {pivot = pivotOf(container), parts = {}}
	local reference = referencePart(container)
	data.refSize = reference and reference.Size or Vector3.new(4.5, 4.5, 4.5)
	for _, part in ipairs(solidParts(container)) do
		table.insert(data.parts, {part = part, cframe = part.CFrame, size = part.Size})
	end
	return data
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
local function axisOf(face)
	local vector = Vector3.FromNormalId(face)
	if vector.X ~= 0 then
		return "X"
	end
	if vector.Y ~= 0 then
		return "Y"
	end
	return "Z"
end
local function componentOf(vector, axis)
	if axis == "X" then
		return vector.X
	end
	if axis == "Y" then
		return vector.Y
	end
	return vector.Z
end
local function sizeWith(size, axis, value)
	if axis == "X" then
		return Vector3.new(value, size.Y, size.Z)
	end
	if axis == "Y" then
		return Vector3.new(size.X, value, size.Z)
	end
	return Vector3.new(size.X, size.Y, value)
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
	button.TextSize = 14
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = parent
	makeCorner(button, 8)
	return button
end
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(320, 540)
frame.Position = UDim2.new(0, 16, 0.5, -270)
frame.BorderSizePixel = 0
frame.Parent = gui
makeCorner(frame, 14)
makeStroke(frame, Color3.fromRGB(100, 40, 180), 2)
local title = makeLabel(frame, "Build Mode Livre (teste 8)", UDim2.new(1, -44, 0, 34), UDim2.fromOffset(0, 2), 17, Color3.fromRGB(255, 255, 255), true)
title.Active = true
local closeButton = makeButton(frame, "X", UDim2.fromOffset(32, 32), UDim2.fromOffset(280, 6), Color3.fromRGB(65, 35, 95))
local modeLabel = makeLabel(frame, "Modo: nenhum. Aperte 5 ou 6.", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 38), 13, Color3.fromRGB(200, 150, 255), true)
local resizeModeButton = makeButton(frame, "5  Redimensionar", UDim2.fromOffset(144, 38), UDim2.fromOffset(14, 64), Color3.fromRGB(65, 35, 95))
local moveModeButton = makeButton(frame, "6  Mover", UDim2.fromOffset(144, 38), UDim2.fromOffset(162, 64), Color3.fromRGB(65, 35, 95))
local editor = Instance.new("Frame")
editor.Name = "Editor"
editor.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
editor.Size = UDim2.fromOffset(260, 132)
editor.Position = UDim2.fromOffset(30, 150)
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
local status = makeLabel(frame, "Aperte 6 para mover ou 5 para redimensionar, depois clique numa peça.", UDim2.new(1, -24, 0, 74), UDim2.fromOffset(12, 456), 12, Color3.fromRGB(220, 180, 255), false)
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
local function setStatus(text)
	status.Text = text
end
local highlight = Instance.new("Highlight")
highlight.Name = "DevHubBuildModeHighlight"
highlight.FillColor = Color3.fromRGB(150, 50, 255)
highlight.FillTransparency = 0.7
highlight.OutlineColor = Color3.fromRGB(200, 150, 255)
highlight.OutlineTransparency = 0
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Parent = parentGui
local handles = nil
local handlesOk = pcall(function()
	handles = Instance.new("Handles")
	handles.Name = "DevHubBuildModeHandles"
	handles.Faces = Faces.new(Enum.NormalId.Right, Enum.NormalId.Left, Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Back, Enum.NormalId.Front)
	handles.Style = Enum.HandlesStyle.Movement
	handles.Color3 = Color3.fromRGB(150, 50, 255)
	handles.Transparency = 0
	handles.Parent = parentGui
end)
if not handlesOk then
	handles = nil
	log("Handles não criou neste executor. Use os botões de direção do painel.")
end
local function refreshHandles()
	if not handles then
		return
	end
	if mode == "resize" then
		handles.Style = Enum.HandlesStyle.Resize
	else
		handles.Style = Enum.HandlesStyle.Movement
	end
	if mode and selected and selected.Parent then
		handles.Adornee = referencePart(selected)
	else
		handles.Adornee = nil
	end
end
local function checkLater(container, actionName, expectedPivot, expectedSize, seq)
	task.spawn(function()
		task.wait(0.6)
		if seq ~= actionSeq then
			return
		end
		if not container or not container.Parent then
			log(actionName, "depois de 0.6s: peça sumiu")
			return
		end
		log(actionName, "depois de 0.6s:", describe(container))
		if expectedPivot then
			local distance = (pivotOf(container).Position - expectedPivot.Position).Magnitude
			if distance < 0.15 then
				log(actionName, "servidor MANTEVE a posição nova")
			else
				log(actionName, "servidor REVERTEU a posição, distância do alvo =", string.format("%.3f", distance))
				setStatus(actionName .. ": servidor reverteu a posição. Veja o F9.")
			end
		end
		if expectedSize then
			local reference = referencePart(container)
			if reference then
				local difference = (reference.Size - expectedSize).Magnitude
				if difference < 0.15 then
					log(actionName, "servidor MANTEVE o tamanho novo")
				else
					log(actionName, "servidor REVERTEU o tamanho, diferença =", string.format("%.3f", difference))
					setStatus(actionName .. ": servidor reverteu o tamanho. Veja o F9.")
				end
			end
		end
	end)
end
local function commitCurrent(actionName)
	if not selected or not selected.Parent then
		return
	end
	local container = selected
	local expectedPivot = pivotOf(container)
	local reference = referencePart(container)
	local expectedSize = reference and reference.Size or nil
	actionSeq += 1
	local seq = actionSeq
	log(actionName, "confirmando:", describe(container))
	task.spawn(function()
		while commitBusy do
			task.wait(0.05)
		end
		commitBusy = true
		if mode == "resize" or actionName == "Resize" then
			if commitResize then
				local args = resizeArgs(container)
				local ok, response = pcall(function()
					return commitResize:InvokeServer(container, args)
				end)
				log(actionName, "CommitResize", ok and "resposta:" or "erro:", tostring(response))
			else
				log(actionName, "CommitResize não encontrado")
			end
		else
			if commitMove then
				local ok, response = pcall(function()
					return commitMove:InvokeServer(container, expectedPivot)
				end)
				log(actionName, "CommitMove", ok and "resposta:" or "erro:", tostring(response))
			else
				log(actionName, "CommitMove não encontrado")
			end
		end
		commitBusy = false
		checkLater(container, actionName, expectedPivot, mode == "resize" and expectedSize or nil, seq)
	end)
end
local function applyMoveFrom(start, face, snapped)
	local container = selected
	local worldDir = start.pivot:VectorToWorldSpace(Vector3.FromNormalId(face))
	local target = start.pivot + worldDir * snapped
	if container:IsA("Model") then
		container:PivotTo(target)
	else
		container.CFrame = target
	end
	syncFilter(container)
end
local function applyResizeFrom(start, face, delta)
	local container = selected
	local axis = axisOf(face)
	local effective = delta
	local refAxis = componentOf(start.refSize, axis)
	if refAxis + effective < 0.1 then
		effective = 0.1 - refAxis
	end
	local worldDir = start.pivot:VectorToWorldSpace(Vector3.FromNormalId(face))
	for _, entry in ipairs(start.parts) do
		if entry.part and entry.part.Parent then
			local newAxis = math.max(0.1, componentOf(entry.size, axis) + effective)
			entry.part.Size = sizeWith(entry.size, axis, newAxis)
			entry.part.CFrame = entry.cframe + worldDir * (effective / 2)
		end
	end
	syncFilter(container)
	return effective
end
local function setSelected(container)
	selected = container
	highlight.Adornee = container
	refreshHandles()
	log("selecionado:", container:GetFullName(), describe(container))
	setStatus("Peça selecionada. Arraste as setas pela ponta ou use os botões de direção.")
end
local function resolveContainer(target)
	local buildModel = Workspace:FindFirstChild("BuildModel")
	if not buildModel then
		return nil
	end
	local current = target
	while current and current ~= Workspace do
		if current.Parent == buildModel then
			return current
		end
		current = current.Parent
	end
	return nil
end
local function mouseOverPanel(x, y)
	local pos = frame.AbsolutePosition
	local size = frame.AbsoluteSize
	return x >= pos.X - 6 and x <= pos.X + size.X + 6 and y >= pos.Y - 6 and y <= pos.Y + size.Y + 6
end
local function onOurClick(actionName, inputState, inputObject)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if not mode then
		return Enum.ContextActionResult.Pass
	end
	local x = inputObject.Position.X
	local y = inputObject.Position.Y
	if mouseOverPanel(x, y) then
		return Enum.ContextActionResult.Pass
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return Enum.ContextActionResult.Pass
	end
	local ray = camera:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	params.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if not result then
		return Enum.ContextActionResult.Pass
	end
	local container = resolveContainer(result.Instance)
	if not container then
		return Enum.ContextActionResult.Pass
	end
	setSelected(container)
	return Enum.ContextActionResult.Sink
end
local clickBound = false
local function setMode(newMode)
	if mode == newMode then
		newMode = nil
	end
	mode = newMode
	resizeModeButton.BackgroundColor3 = mode == "resize" and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(65, 35, 95)
	moveModeButton.BackgroundColor3 = mode == "move" and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(65, 35, 95)
	if mode == "resize" then
		modeLabel.Text = "Modo: REDIMENSIONAR (5). Clique numa peça."
		setStatus("Redimensionar: clique numa peça e arraste as setas pela ponta. Passo atual " .. formatStuds(resizeStuds) .. ".")
	elseif mode == "move" then
		modeLabel.Text = "Modo: MOVER (6). Clique numa peça."
		setStatus("Mover: clique numa peça e arraste as setas pela ponta. Passo atual " .. formatStuds(moveStuds) .. ".")
	else
		modeLabel.Text = "Modo: nenhum. Aperte 5 ou 6."
		setStatus("Modo nosso desligado. Aperte 6 para mover ou 5 para redimensionar.")
	end
	if mode and not clickBound then
		ContextActionService:BindActionAtPriority(clickActionName, onOurClick, false, Enum.ContextActionPriority.High.Value + 1000, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch)
		clickBound = true
	elseif not mode and clickBound then
		ContextActionService:UnbindAction(clickActionName)
		clickBound = false
	end
	refreshHandles()
	log("modo:", tostring(mode))
end
connect(resizeModeButton.MouseButton1Click, function()
	setMode("resize")
end)
connect(moveModeButton.MouseButton1Click, function()
	setMode("move")
end)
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
		log("passo de mover =", tostring(value))
	elseif editing == "resize" then
		resizeStuds = value
		log("passo de redimensionar =", tostring(value))
	end
	if refreshValues then
		refreshValues()
	end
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
	local label = makeLabel(frame, labelText, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, y), 13, Color3.fromRGB(255, 255, 255), true)
	label.TextXAlignment = Enum.TextXAlignment.Left
	local left = makeButton(frame, "◀", UDim2.fromOffset(54, 36), UDim2.fromOffset(14, y + 24), Color3.fromRGB(100, 40, 180))
	local middle = makeButton(frame, "1 studs", UDim2.fromOffset(176, 36), UDim2.fromOffset(72, y + 24), Color3.fromRGB(65, 35, 95))
	local right = makeButton(frame, "▶", UDim2.fromOffset(54, 36), UDim2.fromOffset(252, y + 24), Color3.fromRGB(100, 40, 180))
	connect(left.MouseButton1Click, function()
		if kind == "move" then
			moveStuds = nextPreset(moveStuds, -1)
		else
			resizeStuds = nextPreset(resizeStuds, -1)
		end
		refreshValues()
	end)
	connect(right.MouseButton1Click, function()
		if kind == "move" then
			moveStuds = nextPreset(moveStuds, 1)
		else
			resizeStuds = nextPreset(resizeStuds, 1)
		end
		refreshValues()
	end)
	connect(middle.MouseButton1Click, function()
		openEditor(kind)
	end)
	return middle
end
local moveValue = makeControl(108, "MOVER (tecla 6)", "move")
local resizeValue = makeControl(176, "REDIMENSIONAR (tecla 5)", "resize")
refreshValues = function()
	moveValue.Text = formatStuds(moveStuds)
	resizeValue.Text = formatStuds(resizeStuds)
end
refreshValues()
local padLabel = makeLabel(frame, "Direção: 1 passo por clique", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 244), 13, Color3.fromRGB(255, 255, 255), true)
padLabel.TextXAlignment = Enum.TextXAlignment.Left
local padHint = makeLabel(frame, "No redimensionar, + estica e o sinal oposto encolhe.", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 266), 11, Color3.fromRGB(200, 150, 255), false)
padHint.TextXAlignment = Enum.TextXAlignment.Left
local function padStep(axis, sign)
	if not mode then
		setStatus("Aperte 6 para mover ou 5 para redimensionar primeiro.")
		return
	end
	if not selected or not selected.Parent then
		setStatus("Clique numa peça primeiro.")
		return
	end
	local start = snapshot(selected)
	if mode == "move" then
		local face = Enum.NormalId.Right
		if axis == "Y" then
			face = Enum.NormalId.Top
		elseif axis == "Z" then
			face = Enum.NormalId.Back
		end
		applyMoveFrom(start, face, sign * moveStuds)
		log("Mover botão", axis, tostring(sign * moveStuds), describe(selected))
		commitCurrent("Mover")
	else
		local face = Enum.NormalId.Right
		if axis == "Y" then
			face = Enum.NormalId.Top
		elseif axis == "Z" then
			face = Enum.NormalId.Back
		end
		local effective = applyResizeFrom(start, face, sign * resizeStuds)
		log("Resize botão", axis, tostring(effective), describe(selected))
		commitCurrent("Resize")
	end
	refreshHandles()
end
local padButtons = {
	{"X-", "X", -1, 14, 292},
	{"X+", "X", 1, 162, 292},
	{"Y-", "Y", -1, 14, 336},
	{"Y+", "Y", 1, 162, 336},
	{"Z-", "Z", -1, 14, 380},
	{"Z+", "Z", 1, 162, 380},
}
for _, data in ipairs(padButtons) do
	local button = makeButton(frame, data[1], UDim2.fromOffset(144, 38), UDim2.fromOffset(data[4], data[5]), Color3.fromRGB(100, 40, 180))
	local axis = data[2]
	local sign = data[3]
	connect(button.MouseButton1Click, function()
		padStep(axis, sign)
	end)
end
if handles then
	connect(handles.MouseButton1Down, function(face)
		if not mode or not selected or not selected.Parent then
			return
		end
		dragFace = face
		dragStart = snapshot(selected)
		log("arrasto começou, modo =", mode, "face =", tostring(face), describe(selected))
	end)
	connect(handles.MouseDrag, function(face, distance)
		if not mode or not selected or not selected.Parent or not dragStart then
			return
		end
		if mode == "move" then
			local snapped = math.round(distance / moveStuds) * moveStuds
			applyMoveFrom(dragStart, face, snapped)
		else
			local snapped = math.round(distance / resizeStuds) * resizeStuds
			applyResizeFrom(dragStart, face, snapped)
		end
	end)
	connect(handles.MouseButton1Up, function(face)
		if not mode or not selected or not selected.Parent or not dragStart then
			dragStart = nil
			dragFace = nil
			return
		end
		local actionName = mode == "resize" and "Resize" or "Mover"
		log("arrasto soltou, modo =", mode, "face =", tostring(face), describe(selected))
		dragStart = nil
		dragFace = nil
		commitCurrent(actionName)
		refreshHandles()
	end)
end
connect(UserInputService.InputBegan, function(input, gameProcessed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Five or key == Enum.KeyCode.KeypadFive then
		setMode("resize")
	elseif key == Enum.KeyCode.Six or key == Enum.KeyCode.KeypadSix then
		setMode("move")
	elseif key == Enum.KeyCode.One or key == Enum.KeyCode.Two or key == Enum.KeyCode.Three or key == Enum.KeyCode.Four or key == Enum.KeyCode.Escape then
		if mode then
			setMode(mode)
		end
	elseif gameProcessed then
		return
	end
end)
local draggingPanel = false
local dragPanelStart = nil
local frameStart = nil
connect(title.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingPanel = true
		dragPanelStart = input.Position
		frameStart = frame.Position
	end
end)
connect(UserInputService.InputChanged, function(input)
	if not draggingPanel then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local delta = input.Position - dragPanelStart
	frame.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
end)
connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingPanel = false
	end
end)
local function cleanup()
	if clickBound then
		pcall(function()
			ContextActionService:UnbindAction(clickActionName)
		end)
		clickBound = false
	end
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(connections)
	if handles then
		pcall(function()
			handles:Destroy()
		end)
	end
	pcall(function()
		highlight:Destroy()
	end)
	pcall(function()
		gui:Destroy()
	end)
end
env.DevHubBuildModeTesteCleanup = cleanup
connect(closeButton.MouseButton1Click, cleanup)
log("iniciado. CommitMove =", tostring(commitMove ~= nil), "CommitResize =", tostring(commitResize ~= nil), "Handles =", tostring(handles ~= nil))
log("aperte 6 para mover ou 5 para redimensionar, clique numa peça e arraste as setas pela ponta")
