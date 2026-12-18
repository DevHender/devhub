local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
if env.DevHubBuildModeDiagCleanup then
	pcall(env.DevHubBuildModeDiagCleanup)
end
local connections = {}
local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end
local keywords = {"build", "move", "resize", "scale", "place", "edit", "block"}
local function nameMatches(name)
	local lower = string.lower(tostring(name))
	for _, keyword in ipairs(keywords) do
		if string.find(lower, keyword, 1, true) then
			return true
		end
	end
	return false
end
local function describe(value, depth)
	depth = depth or 0
	local valueType = typeof(value)
	if valueType == "Instance" then
		local ok, path = pcall(function()
			return value:GetFullName()
		end)
		return "Instance<" .. value.ClassName .. "> " .. tostring(ok and path or value.Name)
	elseif valueType == "Vector3" then
		return string.format("Vector3(%.3f, %.3f, %.3f)", value.X, value.Y, value.Z)
	elseif valueType == "CFrame" then
		local position = value.Position
		return string.format("CFrame(%.3f, %.3f, %.3f)", position.X, position.Y, position.Z)
	elseif valueType == "table" then
		if depth >= 2 then
			return "table{...}"
		end
		local parts = {}
		local count = 0
		for key, item in pairs(value) do
			count += 1
			if count > 12 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, tostring(key) .. "=" .. describe(item, depth + 1))
		end
		return "table{" .. table.concat(parts, ", ") .. "}"
	else
		return valueType .. "(" .. tostring(value) .. ")"
	end
end
local function describeArgs(...)
	local args = {...}
	local parts = {}
	for index, value in ipairs(args) do
		table.insert(parts, "[" .. index .. "] " .. describe(value))
	end
	if #parts == 0 then
		return "sem argumentos"
	end
	return table.concat(parts, " | ")
end
print("[BuildModeDiag] iniciado - use as ferramentas 5 e 6 e olhe aqui no F9")
local remotes = {}
local allRemotes = {}
for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
	if object:IsA("RemoteEvent") or object:IsA("RemoteFunction") then
		table.insert(allRemotes, object)
		if nameMatches(object.Name) or nameMatches(object:GetFullName()) then
			table.insert(remotes, object)
			print("[BuildModeDiag] remote candidato:", object.ClassName, object:GetFullName())
		end
	end
end
print("[BuildModeDiag] total de remotes em ReplicatedStorage:", #allRemotes, "candidatos build/move/resize:", #remotes)
if #remotes == 0 then
	print("[BuildModeDiag] nenhum candidato pelo nome, listando todos os remotes:")
	for _, object in ipairs(allRemotes) do
		print("[BuildModeDiag] remote:", object.ClassName, object:GetFullName())
	end
end
local gui = Instance.new("ScreenGui")
gui.Name = "DevHubBuildModeDiag"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
local parentGui = playerGui
pcall(function()
	if gethui then
		parentGui = gethui()
	end
end)
gui.Parent = parentGui
local frame = Instance.new("Frame")
frame.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
frame.Size = UDim2.fromOffset(300, 118)
frame.Position = UDim2.new(0.5, -150, 0, 70)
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
title.Size = UDim2.new(1, 0, 0, 32)
title.Position = UDim2.fromOffset(0, 4)
title.Text = "Build Mode Diagnóstico"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 17
title.Font = Enum.Font.GothamBold
title.Parent = frame
local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -24, 0, 72)
status.Position = UDim2.fromOffset(12, 38)
status.Text = "Abra o F9, use a ferramenta 6 pra mover e a 5 pra redimensionar uma peça. Os remotes vão aparecer no F9."
status.TextColor3 = Color3.fromRGB(220, 180, 255)
status.TextSize = 13
status.Font = Enum.Font.Gotham
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
status.Parent = frame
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
local hookInstalled = false
local oldNamecall = nil
local function installHook()
	if not hookmetamethod or not getnamecallmethod then
		print("[BuildModeDiag] executor sem hookmetamethod, hook de FireServer indisponivel")
		return
	end
	local ok, result = pcall(function()
		return hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()
			if method == "FireServer" or method == "InvokeServer" then
				local isRemote = false
				pcall(function()
					isRemote = self:IsA("RemoteEvent") or self:IsA("RemoteFunction")
				end)
				if isRemote then
					local okPath, path = pcall(function()
						return self:GetFullName()
					end)
					print("[BuildModeDiag]", method, tostring(okPath and path or self), "args:", describeArgs(...))
					status.Text = "Capturei " .. method .. " de " .. tostring(self.Name) .. " - olha o F9"
				end
			end
			return oldNamecall(self, ...)
		end)
	end)
	if ok and result then
		oldNamecall = result
		hookInstalled = true
		print("[BuildModeDiag] hook __namecall instalado, FireServer/InvokeServer serao impressos")
	else
		print("[BuildModeDiag] falhou instalar hook:", tostring(result))
	end
end
installHook()
env.DevHubBuildModeDiagCleanup = function()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(connections)
	if gui then
		gui:Destroy()
	end
	print("[BuildModeDiag] UI removida, hook continua ate fechar o jogo")
end
print("[BuildModeDiag] pronto - mova (6) e redimensione (5) uma peca agora")
