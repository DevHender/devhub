local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local savedSkins = {}

local function cleanText(value)
	return string.gsub(string.lower(tostring(value or "")), "[%s_%-]", "")
end

local gui = Instance.new("ScreenGui")
gui.Name = "DevHubSkinTeste"
gui.ResetOnSpawn = false
gui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 300, 0, 360)
frame.Position = UDim2.new(0, 15, 0, 80)
frame.BackgroundColor3 = Color3.fromRGB(15, 8, 25)
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(100, 40, 180)
stroke.Thickness = 1.5
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 35)
title.Position = UDim2.new(0, 10, 0, 5)
title.BackgroundTransparency = 1
title.Text = "Teste de Skin - Piggy"
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 70)
status.Position = UDim2.new(0, 10, 0, 40)
status.BackgroundTransparency = 1
status.Text = "Equipa uma skin no jogo e clica em Capturar ID."
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.TextColor3 = Color3.fromRGB(210, 190, 255)
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
status.Parent = frame

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -20, 0, 40)
box.Position = UDim2.new(0, 10, 0, 112)
box.BackgroundColor3 = Color3.fromRGB(30, 18, 48)
box.Text = ""
box.PlaceholderText = "Cola o ID ou nome da skin"
box.Font = Enum.Font.Gotham
box.TextSize = 14
box.TextColor3 = Color3.fromRGB(255, 255, 255)
box.ClearTextOnFocus = false
box.Parent = frame

local boxCorner = Instance.new("UICorner")
boxCorner.CornerRadius = UDim.new(0, 8)
boxCorner.Parent = box

local function makeButton(text, y)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -20, 0, 38)
	button.Position = UDim2.new(0, 10, 0, y)
	button.BackgroundColor3 = Color3.fromRGB(70, 30, 130)
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Parent = frame
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = button
	return button
end

local captureButton = makeButton("Capturar ID da skin equipada", 160)
local applyButton = makeButton("Aplicar ID colado", 205)
local saveButton = makeButton("Salvar ID na lista", 250)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 0, 55)
list.Position = UDim2.new(0, 10, 0, 295)
list.BackgroundColor3 = Color3.fromRGB(22, 12, 35)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

local function findSkinValues()
	local found = {}
	local roots = {}
	local data = LocalPlayer:FindFirstChild("Data")
	if data then table.insert(roots, data) end
	if LocalPlayer.Character then table.insert(roots, LocalPlayer.Character) end
	table.insert(roots, LocalPlayer)
	for _, root in ipairs(roots) do
		for _, obj in ipairs(root:GetDescendants()) do
			if obj:IsA("ValueBase") then
				local name = cleanText(obj.Name)
				local path = cleanText(obj:GetFullName())
				if name == "skinequipped" then
					table.insert(found, 1, obj)
				elseif string.find(name, "skin") and type(obj.Value) == "string" and not string.find(name, "quest") then
					table.insert(found, obj)
				end
			end
		end
	end
	return found
end

local function captureSkin()
	local values = findSkinValues()
	if #values == 0 then
		local attrs = {}
		local function readAttrs(obj)
			if not obj then return end
			for name, value in pairs(obj:GetAttributes()) do
				local cleanName = cleanText(name)
				if string.find(cleanName, "skin") then
					table.insert(attrs, name .. " = " .. tostring(value))
				end
			end
		end
		readAttrs(LocalPlayer)
		readAttrs(LocalPlayer.Character)
		readAttrs(LocalPlayer:FindFirstChild("Data"))
		if #attrs > 0 then
			status.Text = table.concat(attrs, "\n")
		else
			status.Text = "Não achei valor de skin nos dados. Equipa outra skin e tenta de novo, ou me manda print dessa tela."
		end
		return
	end
	local lines = {}
	for _, obj in ipairs(values) do
		table.insert(lines, obj.Name .. " = " .. tostring(obj.Value))
	end
	box.Text = tostring(values[1].Value)
	status.Text = "Achei:\n" .. table.concat(lines, "\n")
	if type(setclipboard) == "function" then
		pcall(setclipboard, box.Text)
		status.Text = status.Text .. "\nID copiado."
	end
end


local function applyLocalMorph(id)
	local character = LocalPlayer.Character
	if not character then return false, "sem personagem" end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false, "sem HumanoidRootPart" end
	local model = nil
	local roots = {ReplicatedStorage, game:GetService("Workspace")}
	for _, root in ipairs(roots) do
		for _, obj in ipairs(root:GetDescendants()) do
			if obj:IsA("Model") and cleanText(obj.Name) == cleanText(id) and not obj:IsDescendantOf(character) then
				model = obj
				break
			end
		end
		if model then break end
	end
	if not model then return false, "modelo não encontrado no cliente" end
	local old = character:FindFirstChild("DevHubSkinMorph")
	if old then old:Destroy() end
	local clone = model:Clone()
	clone.Name = "DevHubSkinMorph"
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("Humanoid") or obj:IsA("Script") or obj:IsA("LocalScript") then
			obj:Destroy()
		end
	end
	local aliases = {
		head = {"Head"},
		torso = {"Torso", "UpperTorso", "LowerTorso"},
		uppertorso = {"UpperTorso", "Torso"},
		lowertorso = {"LowerTorso", "Torso"},
		leftarm = {"Left Arm", "LeftUpperArm", "LeftLowerArm", "LeftHand"},
		rightarm = {"Right Arm", "RightUpperArm", "RightLowerArm", "RightHand"},
		leftupperarm = {"LeftUpperArm", "Left Arm"},
		leftlowerarm = {"LeftLowerArm", "Left Arm"},
		lefthand = {"LeftHand", "Left Arm"},
		rightupperarm = {"RightUpperArm", "Right Arm"},
		rightlowerarm = {"RightLowerArm", "Right Arm"},
		righthand = {"RightHand", "Right Arm"},
		leftleg = {"Left Leg", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
		rightleg = {"Right Leg", "RightUpperLeg", "RightLowerLeg", "RightFoot"},
		leftupperleg = {"LeftUpperLeg", "Left Leg"},
		leftlowerleg = {"LeftLowerLeg", "Left Leg"},
		leftfoot = {"LeftFoot", "Left Leg"},
		rightupperleg = {"RightUpperLeg", "Right Leg"},
		rightlowerleg = {"RightLowerLeg", "Right Leg"},
		rightfoot = {"RightFoot", "Right Leg"}
	}
	local function findCharacterPart(name)
		local options = aliases[cleanText(name)] or {name}
		for _, option in ipairs(options) do
			local part = character:FindFirstChild(option)
			if part and part:IsA("BasePart") and not part:IsDescendantOf(clone) then
				return part
			end
		end
		return nil
	end
	local function copyAppearance(source, target)
		target.Color = source.Color
		target.Material = source.Material
		target.Transparency = source.Transparency
		if target:IsA("MeshPart") and source:IsA("MeshPart") then
			pcall(function() target.MeshId = source.MeshId end)
			pcall(function() target.TextureID = source.TextureID end)
		end
		for _, child in ipairs(target:GetChildren()) do
			if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then
				child:Destroy()
			end
		end
		for _, child in ipairs(source:GetChildren()) do
			if child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture") then
				child:Clone().Parent = target
			end
		end
	end
	local extras = Instance.new("Folder")
	extras.Name = "DevHubSkinMorph"
	extras.Parent = character
	local copied = 0
	local welded = 0
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("BasePart") and cleanText(obj.Name) ~= "humanoidrootpart" then
			local target = findCharacterPart(obj.Name)
			if target and aliases[cleanText(obj.Name)] then
				copyAppearance(obj, target)
				target.Transparency = obj.Transparency
				copied = copied + 1
			else
				local extra = obj:Clone()
				extra.Anchored = false
				extra.CanCollide = false
				extra.CanQuery = false
				extra.CanTouch = false
				extra.Massless = true
				extra.Parent = extras
				local anchor = hrp
				local cleanName = cleanText(obj.Name)
				if string.find(cleanName, "head") or string.find(cleanName, "ear") or string.find(cleanName, "eye") or string.find(cleanName, "hat") then
					anchor = character:FindFirstChild("Head") or hrp
				elseif string.find(cleanName, "arm") or string.find(cleanName, "hand") or string.find(cleanName, "weapon") or string.find(cleanName, "bat") then
					anchor = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightHand") or hrp
				elseif string.find(cleanName, "leg") or string.find(cleanName, "foot") or string.find(cleanName, "dress") or string.find(cleanName, "skirt") then
					anchor = character:FindFirstChild("Torso") or character:FindFirstChild("LowerTorso") or hrp
				end
				extra.CFrame = anchor.CFrame * (hrp.CFrame:Inverse() * obj.CFrame)
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = anchor
				weld.Part1 = extra
				weld.Parent = extra
				welded = welded + 1
			end
		end
	end
	clone:Destroy()
	hrp.Anchored = false
	local humanoid = character:FindFirstChildWhichIsA("Humanoid")
	if humanoid then
		humanoid.PlatformStand = false
		humanoid.Sit = false
		if humanoid.WalkSpeed <= 0 then humanoid.WalkSpeed = 16 end
	end
	return true, model:GetFullName() .. " | partes copiadas " .. copied .. " | extras " .. welded
end

local function applySkin(id)
	id = tostring(id or "")
	if id == "" then
		status.Text = "Cola um ID primeiro."
		return
	end
	local changed = 0
	for _, obj in ipairs(findSkinValues()) do
		if cleanText(obj.Name) ~= "skinequipped" then continue end
		local ok = pcall(function()
			if type(obj.Value) == "number" then
				obj.Value = tonumber(id) or obj.Value
			else
				obj.Value = id
			end
		end)
		if ok then changed = changed + 1 end
	end
	local fired = 0
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if obj:IsA("RemoteEvent") then
			local name = cleanText(obj.Name)
			if string.find(name, "skin") and (string.find(name, "equip") or string.find(name, "select") or string.find(name, "change")) then
				local ok = pcall(function() obj:FireServer(id) end)
				if ok then fired = fired + 1 end
			end
		end
	end
	local morphOk, morphInfo = applyLocalMorph(id)
	status.Text = "Tentei aplicar: " .. id .. "\nValores: " .. changed .. " | Remotes: " .. fired .. "\nMorph local: " .. tostring(morphOk) .. " (" .. tostring(morphInfo) .. ")"
end

local function refreshList()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, id in ipairs(savedSkins) do
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, -8, 0, 32)
		button.BackgroundColor3 = Color3.fromRGB(45, 25, 75)
		button.Text = id
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.Parent = list
		button.MouseButton1Click:Connect(function()
			box.Text = id
			applySkin(id)
		end)
	end
	list.CanvasSize = UDim2.new(0, 0, 0, #savedSkins * 37)
end

captureButton.MouseButton1Click:Connect(captureSkin)
applyButton.MouseButton1Click:Connect(function() applySkin(box.Text) end)
saveButton.MouseButton1Click:Connect(function()
	local id = tostring(box.Text or "")
	if id == "" then
		status.Text = "Nada pra salvar. Captura ou cola um ID antes."
		return
	end
	for _, saved in ipairs(savedSkins) do
		if saved == id then
			status.Text = "Esse ID já tá na lista."
			return
		end
	end
	table.insert(savedSkins, id)
	refreshList()
	status.Text = "Salvo na lista desta sessão: " .. id .. "\nPra ficar salvo pra todo mundo, me manda esse ID que eu coloco direto no script."
end)

refreshList()
