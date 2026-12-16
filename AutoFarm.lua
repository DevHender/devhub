if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local okVim, VirtualInputManager = pcall(function()
	return game:GetService("VirtualInputManager")
end)
if not okVim then
	VirtualInputManager = nil
end

local player = Players.LocalPlayer or Players.PlayerAdded:Wait()
local LocalPlayer = player
local pGui = player:WaitForChild("PlayerGui")

local okCore, coreGuiService = pcall(function()
	local cg = game:GetService("CoreGui")
	local _ = cg:GetChildren()
	return cg
end)
local CoreGui = (okCore and coreGuiService) or pGui

local function getSafeEnv()
	local ok, g = pcall(function()
		return getgenv and getgenv()
	end)
	if ok and type(g) == "table" then
		return g
	end
	return _G
end

local env = getSafeEnv()

env.PiggyAutoFarmSessionId = (tonumber(env.PiggyAutoFarmSessionId) or 0) + 1
local mySession = env.PiggyAutoFarmSessionId

local isRunning = true
local GlobalConnections = {}

local function isAlive()
	return isRunning and env.PiggyAutoFarmSessionId == mySession
end

local function trackConn(conn)
	if conn then
		table.insert(GlobalConnections, conn)
	end
	return conn
end

local isMobileMode = false
if env.DevHubIsMobile ~= nil then
	isMobileMode = env.DevHubIsMobile
elseif env.DevHubDeviceMode ~= nil then
	isMobileMode = (env.DevHubDeviceMode == "Mobile")
else
	isMobileMode = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local PC_BASE_WIDTH = 1920
local PC_BASE_HEIGHT = 1080
local currentScale = 1

local function getScreenScale()
	local cam = Workspace.CurrentCamera
	if not cam then return 1 end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return 1 end
	return math.clamp(math.min(vp.X / PC_BASE_WIDTH, vp.Y / PC_BASE_HEIGHT), 0.25, 1)
end

currentScale = getScreenScale()

for _, gui in pairs(pGui:GetChildren()) do
	if gui.Name == "EPiggyItemHub"
		or gui.Name == "EPiggyVoteClicker"
		or gui.Name == "PiggyAutoFarmUI_Purple"
		or gui.Name == "HardModeSafeGui" then
		pcall(function() gui:Destroy() end)
	end
end
pcall(function()
	local oldTracker = CoreGui:FindFirstChild("PiggyAutoFarmUI_Purple")
	if oldTracker then
		oldTracker:Destroy()
	end
end)

local function garantirHardModeAtivo()
	if not isAlive() or not VirtualInputManager then return end

	local settingsUI = pGui:WaitForChild("SettingsUI", 10)
	if not settingsUI then return end
	local settingsMenu = settingsUI:WaitForChild("SettingsMenu", 10)
	if not settingsMenu then return end
	local btnBack = settingsMenu:WaitForChild("Back", 10)
	local panel = settingsMenu:WaitForChild("Panel", 10)
	local list = panel and panel:WaitForChild("List", 10)
	local scrollingFrame = list and list:WaitForChild("ScrollingFrame", 10)
	local hardModeItem = scrollingFrame and scrollingFrame:WaitForChild("HardMode", 10)
	local hardModeBody = hardModeItem and hardModeItem:WaitForChild("Body", 10)
	local toggleFrame = hardModeBody and hardModeBody:WaitForChild("Toggle", 10)
	local btnHardMode = hardModeBody and hardModeBody:WaitForChild("Button", 10)

	if not (btnBack and scrollingFrame and toggleFrame and btnHardMode) then
		return
	end

	local dataFolder = LocalPlayer:WaitForChild("Data", 10)
	local optionsFolder = dataFolder and dataFolder:WaitForChild("Options", 10)
	local valHardMode = optionsFolder and optionsFolder:WaitForChild("HardMode", 10)

	local function estaVisivel(obj)
		local atual = obj
		while atual and atual ~= pGui do
			if atual:IsA("ScreenGui") and not atual.Enabled then
				return false
			elseif atual:IsA("GuiObject") and not atual.Visible then
				return false
			end
			atual = atual.Parent
		end
		return obj.AbsoluteSize.X > 10 and obj.AbsoluteSize.Y > 10
	end

	local function encontrarBotaoConfig()
		local camera = Workspace.CurrentCamera
		local vp = camera and camera.ViewportSize or Vector2.new(1920, 1080)
		local candidatoPorPosicao = nil

		local guisParaChecar = {
			pGui:FindFirstChild("MainMenu"),
			settingsUI
		}

		local contador = 0
		for _, gui in ipairs(guisParaChecar) do
			if gui then
				for _, obj in ipairs(gui:GetDescendants()) do
					contador += 1
					if contador % 30 == 0 then
						task.wait()
					end

					if obj:IsA("GuiButton") and estaVisivel(obj) then
						local nomeMin = string.lower(obj.Name)
						local paiMin = obj.Parent and string.lower(obj.Parent.Name) or ""

						if string.find(nomeMin, "setting") or string.find(nomeMin, "config")
							or string.find(paiMin, "setting") or string.find(paiMin, "config") then
							if not obj:IsDescendantOf(settingsMenu) then
								return obj
							end
						end

						local pos = obj.AbsolutePosition
						if pos.X < vp.X * 0.15 and pos.Y > vp.Y * 0.75 and not obj:IsDescendantOf(settingsMenu) then
							candidatoPorPosicao = obj
						end
					end
				end
			end
		end

		return candidatoPorPosicao
	end

	local function hardModeEstaLigado()
		local labelOn, labelOff

		for _, obj in ipairs(toggleFrame:GetDescendants()) do
			if obj:IsA("TextLabel") or obj:IsA("TextButton") then
				local txt = string.upper(obj.Text)
				if txt == "ON" then
					labelOn = obj
				elseif txt == "OFF" then
					labelOff = obj
				end
			end
		end

		if labelOn and labelOff then
			if math.abs(labelOn.TextTransparency - labelOff.TextTransparency) > 0.05 then
				return labelOn.TextTransparency < labelOff.TextTransparency
			end

			local brilhoOn = labelOn.TextColor3.R + labelOn.TextColor3.G + labelOn.TextColor3.B
			local brilhoOff = labelOff.TextColor3.R + labelOff.TextColor3.G + labelOff.TextColor3.B
			if math.abs(brilhoOn - brilhoOff) > 0.1 then
				return brilhoOn > brilhoOff
			end
		end

		for _, obj in ipairs(toggleFrame:GetDescendants()) do
			if obj:IsA("GuiObject") and obj.Visible then
				if obj.BackgroundTransparency < 0.8 then
					local c = obj.BackgroundColor3
					if c.G > c.R + 0.12 and c.G > 0.25 then
						return true
					end
				end
				if (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and obj.ImageTransparency < 0.8 then
					local c = obj.ImageColor3
					if c.G > c.R + 0.12 and c.G > 0.25 then
						return true
					end
				end
			end
		end

		return valHardMode and valHardMode.Value == true
	end

	local function garantirVisivelNoScroll()
		local topScroll = scrollingFrame.AbsolutePosition.Y
		local bottomScroll = topScroll + scrollingFrame.AbsoluteSize.Y
		local centerY = btnHardMode.AbsolutePosition.Y + (btnHardMode.AbsoluteSize.Y / 2)

		if centerY < topScroll + 10 or centerY > bottomScroll - 10 then
			local offsetRelativo = (btnHardMode.AbsolutePosition.Y - topScroll) + scrollingFrame.CanvasPosition.Y
			local novoY = math.max(0, offsetRelativo - (scrollingFrame.AbsoluteSize.Y / 2) + (btnHardMode.AbsoluteSize.Y / 2))
			scrollingFrame.CanvasPosition = Vector2.new(scrollingFrame.CanvasPosition.X, novoY)
			task.wait(0.08)
		end
	end

	local function clicarCentro(btn)
		local pos = btn.AbsolutePosition
		local size = btn.AbsoluteSize
		local inset = GuiService:GetGuiInset()

		local x = math.floor(pos.X + (size.X / 2) + inset.X)
		local y = math.floor(pos.Y + (size.Y / 2) + inset.Y)

		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			pcall(function()
				VirtualInputManager:SendTouchEvent(1, 0, x, y)
				task.wait(0.05)
				VirtualInputManager:SendTouchEvent(1, 2, x, y)
			end)
		else
			pcall(function()
				VirtualInputManager:SendMouseMoveEvent(x, y, game)
				task.wait(0.03)
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
				task.wait(0.05)
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
		end
	end

	local function settingsEstaAberto()
		return settingsUI.Enabled and settingsMenu.Visible
	end

	if not settingsEstaAberto() then
		local btnConfig = encontrarBotaoConfig()
		if not btnConfig or not isAlive() then
			return
		end

		clicarCentro(btnConfig)

		local tempo = 0
		while not settingsEstaAberto() and tempo < 2 and isAlive() do
			task.wait(0.05)
			tempo += 0.05
		end
		task.wait(0.35)
	end

	if settingsEstaAberto() and isAlive() then
		if not hardModeEstaLigado() then
			garantirVisivelNoScroll()
			clicarCentro(btnHardMode)
			task.wait(0.25)
		end

		task.wait(0.15)
		if isAlive() then
			clicarCentro(btnBack)
			task.wait(0.25)
		end
	end
end

local cachedRemotes = {}
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 5)

if remotesFolder then
	for _, remote in ipairs(remotesFolder:GetChildren()) do
		if remote:IsA("RemoteEvent") then
			local nome = string.lower(remote.Name)
			if not (
				string.find(nome, "teleport")
				or string.find(nome, "tp")
				or string.find(nome, "rbbattle")
				or string.find(nome, "book")
				or string.find(nome, "place")
				or string.find(nome, "inventory")
				or string.find(nome, "skin")
				or string.find(nome, "death")
				or string.find(nome, "trap")
				or string.find(nome, "door")
				or string.find(nome, "currency")
				or string.find(nome, "season")
				or string.find(nome, "spectate")
				or string.find(nome, "result")
				or string.find(nome, "blueprint")
				or string.find(nome, "spotted")
				or string.find(nome, "system")
				or string.find(nome, "playerlist")
				or string.find(nome, "gift")
				or string.find(nome, "campaign")
			) then
				table.insert(cachedRemotes, remote)
			end
		end
	end
end

local function enviarSkipRemote()
	for _, remote in ipairs(cachedRemotes) do
		pcall(function() remote:FireServer("SkipTimer") end)
		pcall(function() remote:FireServer("ForceStart") end)
		pcall(function() remote:FireServer("Skip") end)
		pcall(function() remote:FireServer("SkipTimer", true) end)
	end
end

local function enviarConfigLobby()
	for _, remote in ipairs(cachedRemotes) do
		pcall(function() remote:FireServer("SetMap", "House") end)
		pcall(function() remote:FireServer("Map", "House") end)
		pcall(function() remote:FireServer("SetMode", "Bot") end)
		pcall(function() remote:FireServer("Mode", "Bot") end)
		pcall(function() remote:FireServer("Bot") end)
	end
end

local itemUseCoordinates = {
	["redkey"] = { { pos = Vector3.new(34.077164, 81.627243, -74.912277), look = Vector3.new(-0.983126, -0.073990, -0.167298) } },
	["orangekey"] = { { pos = Vector3.new(47.994766, 41.927277, -50.945976), look = Vector3.new(-0.148277, -0.128563, -0.980554) } },
	["yellowkey"] = { { pos = Vector3.new(17.093927, 41.927277, -76.323280), look = Vector3.new(-0.432658, -0.568037, -0.700101) } },
	["greenkey"] = { { pos = Vector3.new(-1.259485, 54.627502, -49.667545), look = Vector3.new(-0.989527, -0.137589, -0.043663) } },
	["cyankey"] = { { pos = Vector3.new(18.726906, 52.549984, 18.495596), look = Vector3.new(0.991648, -0.128517, 0.010838) } },
	["purplekey"] = { { pos = Vector3.new(23.984821, 41.927277, -10.268335), look = Vector3.new(-0.994855, -0.101303, -0.001505) } },
	["whitekey"] = { { pos = Vector3.new(24.264011, 54.632290, -75.541046), look = Vector3.new(0.054916, -0.245177, -0.967922) } },
	["gearred"] = { { pos = Vector3.new(19.045883, 52.549984, 18.302172), look = Vector3.new(-0.965840, -0.258316, -0.020653) } },
	["geargreen"] = { { pos = Vector3.new(19.045883, 52.549984, 18.302172), look = Vector3.new(-0.965840, -0.258316, -0.020653) } },
	["hammer"] = {
		{ pos = Vector3.new(27.536821, 41.927277, -49.699253), look = Vector3.new(0.010628, -0.249588, 0.968294) },
		{ pos = Vector3.new(21.315493, 54.627502, -78.871101), look = Vector3.new(0.009167, -0.137588, -0.990447) },
		{ pos = Vector3.new(21.315493, 54.627502, -78.871101), look = Vector3.new(0.026386, 0.221117, -0.974890) }
	},
	["plank"] = { { pos = Vector3.new(14.166810, 81.627487, -71.763634), look = Vector3.new(-0.010893, -0.518132, 0.855232) } },
	["wrench"] = {
		{ pos = Vector3.new(-5.850616, 81.627243, -60.373707), look = Vector3.new(0.004360, -0.051132, -0.998682) },
		{ pos = Vector3.new(16.252321, 54.627502, -78.942581), look = Vector3.new(0.131719, 0.198854, -0.971137) }
	},
	["code"] = { { pos = Vector3.new(31.000446, 54.627502, -79.881477), look = Vector3.new(0.050571, 0.212264, -0.975903) } }
}

local function cleanString(str)
	return string.gsub(string.lower(tostring(str or "")), "[%s_%-]", "")
end

local function normalizeFarmItemName(rawName)
	local c = cleanString(rawName)
	if string.find(c, "gun") or string.find(c, "pistol") or string.find(c, "ammo") then return nil end
	if string.find(c, "redkey") then return "redkey" end
	if string.find(c, "orangekey") then return "orangekey" end
	if string.find(c, "yellowkey") then return "yellowkey" end
	if string.find(c, "greenkey") then return "greenkey" end
	if string.find(c, "bluekey") or string.find(c, "cyankey") then return "cyankey" end
	if string.find(c, "purplekey") then return "purplekey" end
	if string.find(c, "whitekey") then return "whitekey" end
	if string.find(c, "geargreen") or (string.find(c, "gear") and string.find(c, "green")) then return "geargreen" end
	if string.find(c, "gearred") or string.find(c, "gear") or string.find(c, "cog") then return "gearred" end
	if string.find(c, "hammer") then return "hammer" end
	if string.find(c, "plank") or string.find(c, "board") then return "plank" end
	if string.find(c, "wrench") then return "wrench" end
	if string.find(c, "code") then return "code" end
	return nil
end

local function getItemSortOrder(name)
	local order = {
		redkey = 1, orangekey = 2, yellowkey = 3, greenkey = 4,
		cyankey = 5, purplekey = 6, geargreen = 10,
		gearred = 11, hammer = 12, plank = 13, wrench = 14, code = 15, whitekey = 16
	}
	return order[name] or 50
end

local function identifyFarmItem(part)
	if not part or not part:IsA("BasePart") then return nil end
	local color = string.lower(tostring(part.BrickColor))
	local meshId = ""
	if part:IsA("MeshPart") and part.MeshId ~= "" then
		meshId = string.match(part.MeshId, "%d+") or ""
	else
		local specialMesh = part:FindFirstChildWhichIsA("SpecialMesh")
		if specialMesh and specialMesh.MeshId ~= "" then
			meshId = string.match(specialMesh.MeshId, "%d+") or ""
		end
	end
	if meshId == "456878024" then
		if string.find(color, "red") then return "redkey" end
		if string.find(color, "blue") or string.find(color, "cyan") or string.find(color, "teal") or string.find(color, "toothpaste") then return "cyankey" end
		if string.find(color, "green") or string.find(color, "lime") then return "greenkey" end
		if string.find(color, "yellow") or string.find(color, "yeller") or string.find(color, "gold") then return "yellowkey" end
		if string.find(color, "purple") or string.find(color, "magenta") or string.find(color, "plum") or string.find(color, "alder") then return "purplekey" end
		if string.find(color, "orange") then return "orangekey" end
		return "whitekey"
	elseif meshId == "524706126" then
		if string.find(color, "green") or string.find(color, "lime") or string.find(color, "olive") or string.find(color, "camo") or string.find(color, "mint") or string.find(color, "shamrock") then return "geargreen" end
		return "gearred"
	elseif meshId == "16198309" then
		return "hammer"
	elseif meshId == "16884681" then
		return "wrench"
	elseif meshId == "" then
		if string.find(color, "sienna") or string.find(color, "brown") or string.find(color, "wood") then return "plank" end
		if string.find(color, "white") then return "code" end
	end
	return nil
end

local function getPrimaryBasePart(obj)
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		if obj.PrimaryPart then return obj.PrimaryPart end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function scanFarmItems()
	local foundItems = {}
	local okTag, taggedList = pcall(function()
		return CollectionService:GetTagged("Interactable")
	end)
	if not okTag or type(taggedList) ~= "table" then
		return foundItems
	end
	for _, obj in ipairs(taggedList) do
		if obj and obj.Parent and obj:IsDescendantOf(Workspace)
			and not obj:FindFirstAncestor("MainMenuScreen")
			and not obj:FindFirstAncestor("ItemsScreen")
			and not obj:FindFirstAncestor("PiggyNPC")
			and not (LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character))
		then
			local okType, itemType = pcall(function() return obj:GetAttribute("Type") end)
			local okFin, hasFinished = pcall(function() return obj:GetAttribute("HasFinished") end)
			if okType and itemType == "Pickup" and (not okFin or hasFinished ~= true) then
				local _, rawItem = pcall(function() return obj:GetAttribute("Item") end)
				local _, displayName = pcall(function() return obj:GetAttribute("DisplayName") end)
				local targetPart = getPrimaryBasePart(obj)
				local nameFound = normalizeFarmItemName(rawItem) or normalizeFarmItemName(displayName) or normalizeFarmItemName(obj.Name) or identifyFarmItem(targetPart)
				if nameFound and targetPart and targetPart:IsA("BasePart") then
					table.insert(foundItems, {
						name = nameFound,
						targetPart = targetPart,
						itemObject = obj,
						order = getItemSortOrder(nameFound)
					})
				end
			end
		end
	end
	table.sort(foundItems, function(a, b)
		if a.order == b.order then return a.name < b.name end
		return a.order < b.order
	end)
	return foundItems
end

local botTPIniciado = false
local botsFixados = {}
local function iniciarBotTP()
	if botTPIniciado then return end
	botTPIniciado = true
	local fallbackCFrame = CFrame.new(55, 69, 34)
	local posicoesBase = {
		CFrame.new(64, 52.4, 11),
		CFrame.new(64, 52.4, 15),
		CFrame.new(64, 52.4, 19),
		CFrame.new(64, 52.4, 23),
		CFrame.new(64, 52.4, 27)
	}
	trackConn(RunService.Heartbeat:Connect(function()
		if not isAlive() then return end
		for bot, cf in pairs(botsFixados) do
			if bot and bot.Parent then
				local hrp = bot:FindFirstChild("HumanoidRootPart")
				if hrp then
					hrp.Anchored = false
					hrp.CFrame = cf
					hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
				else
					botsFixados[bot] = nil
				end
			else
				botsFixados[bot] = nil
			end
		end
	end))
	task.spawn(function()
		local ultimoMinutoTeleportado = ""
		local cachedTimerLabel = nil
		while isAlive() do
			if not (cachedTimerLabel and cachedTimerLabel.Parent and cachedTimerLabel.Text:match("^%d+%:%d%d$")) then
				cachedTimerLabel = nil
				local pg = LocalPlayer:FindFirstChild("PlayerGui")
				if pg then
					for _, obj in ipairs(pg:GetDescendants()) do
						if obj:IsA("TextLabel") and obj.Text:match("^%d+%:%d%d$") then
							cachedTimerLabel = obj
							break
						end
					end
				end
			end
			if cachedTimerLabel then
				local textoTempo = cachedTimerLabel.Text
				if string.sub(textoTempo, -3) == ":29" or string.sub(textoTempo, -3) == ":25" then
					if ultimoMinutoTeleportado ~= textoTempo then
						ultimoMinutoTeleportado = textoTempo
						local piggyFolder = Workspace:FindFirstChild("PiggyNPC")
						if piggyFolder then
							local botsDisponiveis = {}
							for _, bot in pairs(piggyFolder:GetChildren()) do
								if bot:IsA("Model") and bot:FindFirstChild("HumanoidRootPart") then
									table.insert(botsDisponiveis, bot)
								end
							end
							local posicoesMisturadas = {}
							for i = 1, #posicoesBase do
								table.insert(posicoesMisturadas, posicoesBase[i])
							end
							for i = #posicoesMisturadas, 2, -1 do
								local j = math.random(1, i)
								posicoesMisturadas[i], posicoesMisturadas[j] = posicoesMisturadas[j], posicoesMisturadas[i]
							end
							local novosBotsFixados = {}
							for i, bot in ipairs(botsDisponiveis) do
								if i <= 5 then
									novosBotsFixados[bot] = posicoesMisturadas[i]
								else
									novosBotsFixados[bot] = fallbackCFrame
								end
							end
							botsFixados = novosBotsFixados
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

local function teleportAndCleanClick(targetPart, internalName, itemObject)
	if not isAlive() then return false end
	local character = LocalPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera

	if not hrp or not camera or not targetPart or not targetPart:IsA("BasePart") then
		return false
	end

	local oldMinZoom = LocalPlayer.CameraMinZoomDistance
	local oldMaxZoom = LocalPlayer.CameraMaxZoomDistance
	local hiddenParts = {}

	local function restoreHiddenParts()
		for _, data in ipairs(hiddenParts) do
			if data.obj and data.obj.Parent then
				pcall(function() data.obj.Transparency = data.transparency end)
				pcall(function() data.obj.CanCollide = data.canCollide end)
				pcall(function() data.obj.CanQuery = data.canQuery end)
			end
		end
		table.clear(hiddenParts)
	end

	local function clickCenter()
		if not VirtualInputManager or not camera then return end
		local viewport = camera.ViewportSize
		local x = math.floor(viewport.X / 2)
		local y = math.floor(viewport.Y / 2)
		pcall(function() VirtualInputManager:SendMouseMoveEvent(x, y, game) end)
		task.wait(0.05)
		pcall(function() VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
		task.wait(0.15)
		pcall(function() VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
		task.wait(0.05)
		pcall(function() VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
	end

	local function useAt(coords)
		if not isAlive() or not hrp or not hrp.Parent then return end
		hrp.Anchored = false
		camera.CameraType = Enum.CameraType.Custom
		hrp.CFrame = CFrame.new(coords.pos)
		task.wait(0.05)

		if not isAlive() or not hrp or not hrp.Parent then return end
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(coords.pos)
		task.wait(0.05)

		if coords.look and coords.look.Magnitude > 0.001 then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + coords.look.Unit)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		task.wait(0.35)
		clickCenter()
		task.wait(0.35)
	end

	local ok = pcall(function()
		local targetPos = targetPart.Position
		camera.CameraType = Enum.CameraType.Scriptable
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 0.5
		task.wait(0.05)

		if not isAlive() or not hrp or not hrp.Parent then return end
		hrp.Anchored = false
		hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 6, 0))
		task.wait(0.15)

		if not isAlive() or not hrp or not hrp.Parent then return end
		hrp.Anchored = true
		hrp.CFrame = CFrame.lookAt(targetPos + Vector3.new(0, 1.5, 3), targetPos)

		local okBounds, nearbyParts = pcall(function()
			return Workspace:GetPartBoundsInRadius(targetPos, 12)
		end)
		if okBounds and type(nearbyParts) == "table" then
			for _, part in ipairs(nearbyParts) do
				if part:IsA("BasePart") and not part:IsA("Terrain") and part ~= targetPart and not part:IsDescendantOf(character) then
					table.insert(hiddenParts, {
						obj = part,
						transparency = part.Transparency,
						canCollide = part.CanCollide,
						canQuery = part.CanQuery
					})
					pcall(function() part.Transparency = 1 end)
					pcall(function() part.CanCollide = false end)
					pcall(function() part.CanQuery = false end)
				end
			end
		end

		task.wait(0.35)
		if not isAlive() or not hrp or not hrp.Parent then return end
		local toItem = targetPos - hrp.Position
		if toItem.Magnitude > 0.001 then
			local facePosition = hrp.Position + toItem.Unit * 1.5
			camera.CFrame = CFrame.lookAt(facePosition, targetPos)
		end
		task.wait(0.4)

		local prompt = itemObject and itemObject:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and type(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		else
			clickCenter()
		end
		task.wait(0.3)
		restoreHiddenParts()

		local dropOffs = itemUseCoordinates[internalName]
		if dropOffs then
			for _, coords in ipairs(dropOffs) do
				useAt(coords)
			end
		end
	end)

	restoreHiddenParts()
	pcall(function()
		if hrp and hrp.Parent then hrp.Anchored = false end
	end)
	pcall(function() UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
	pcall(function() LocalPlayer.CameraMinZoomDistance = oldMinZoom end)
	pcall(function() LocalPlayer.CameraMaxZoomDistance = oldMaxZoom end)
	pcall(function()
		if camera and camera.Parent then
			if character and character.Parent then
				camera.CameraSubject = character:FindFirstChildWhichIsA("Humanoid")
			end
			camera.CameraType = Enum.CameraType.Custom
		end
	end)

	if not ok then
		return false
	end
	return true
end

local voteGui = Instance.new("ScreenGui")
voteGui.Name = "EPiggyVoteClicker"
voteGui.ResetOnSpawn = false
voteGui.IgnoreGuiInset = true
voteGui.Parent = pGui

local marker = Instance.new("TextButton")
marker.Name = "VoteMarker"
marker.Size = UDim2.fromOffset(42, 42)
marker.Position = UDim2.new(0.3844, math.floor(-21 * currentScale), 0.575, math.floor(-21 * currentScale))
marker.BackgroundTransparency = 1
marker.Text = ""
marker.Active = false
marker.Draggable = false
marker.ZIndex = 100
marker.Parent = voteGui

local markerUIScale = Instance.new("UIScale")
markerUIScale.Scale = currentScale
markerUIScale.Parent = marker

local circle = Instance.new("Frame")
circle.Name = "VisualCircle"
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.Size = UDim2.fromOffset(132, 132)
circle.Position = UDim2.fromScale(0.5, 0.5)
circle.BackgroundColor3 = Color3.fromRGB(100, 40, 180)
circle.BackgroundTransparency = 1
circle.BorderSizePixel = 0
circle.Active = false
circle.Selectable = false
circle.ZIndex = 101
circle.Parent = marker

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = circle

local isFarming = false
local activeTime = 0

local xpObj = nil
local xpGanho = 0

local bgColor = Color3.fromRGB(15, 8, 25)
local strokeColor = Color3.fromRGB(90, 34, 139)
local elementBgColor = Color3.fromRGB(22, 12, 35)
local xpTextColor = Color3.fromRGB(160, 60, 255)
local white = Color3.fromRGB(255, 255, 255)
local gray = Color3.fromRGB(200, 200, 200)

local trackerGui = Instance.new("ScreenGui")
trackerGui.Name = "PiggyAutoFarmUI_Purple"
trackerGui.ResetOnSpawn = false
trackerGui.Parent = pGui

local trackerMainFrame = Instance.new("Frame")
trackerMainFrame.Size = UDim2.new(0, 260, 0, 175)
trackerMainFrame.AnchorPoint = Vector2.new(1, 0)
trackerMainFrame.Position = UDim2.new(1, math.floor(-20 * currentScale), 0, math.floor(20 * currentScale))
trackerMainFrame.BackgroundColor3 = bgColor
trackerMainFrame.Active = true
trackerMainFrame.Draggable = true
trackerMainFrame.Parent = trackerGui

local trackerUIScale = Instance.new("UIScale")
trackerUIScale.Scale = currentScale
trackerUIScale.Parent = trackerMainFrame

local trackerMainCorner = Instance.new("UICorner")
trackerMainCorner.CornerRadius = UDim.new(0, 12)
trackerMainCorner.Parent = trackerMainFrame

local trackerMainStroke = Instance.new("UIStroke")
trackerMainStroke.Color = strokeColor
trackerMainStroke.Thickness = 1.5
trackerMainStroke.Parent = trackerMainFrame

local trackerTitle = Instance.new("TextLabel")
trackerTitle.Size = UDim2.new(1, 0, 0, 40)
trackerTitle.BackgroundTransparency = 1
trackerTitle.Text = "Auto Farm - Piggy"
trackerTitle.Font = Enum.Font.GothamBold
trackerTitle.TextSize = 15
trackerTitle.TextColor3 = white
trackerTitle.Parent = trackerMainFrame

local trackerSubtitle = Instance.new("TextLabel")
trackerSubtitle.Size = UDim2.new(1, 0, 0, 20)
trackerSubtitle.Position = UDim2.new(0, 0, 0, 22)
trackerSubtitle.BackgroundTransparency = 1
trackerSubtitle.Text = "Para desligar, feche o jogo"
trackerSubtitle.Font = Enum.Font.GothamBold
trackerSubtitle.TextSize = 12
trackerSubtitle.TextColor3 = gray
trackerSubtitle.Parent = trackerMainFrame

local statsFrame = Instance.new("Frame")
statsFrame.Size = UDim2.new(1, -30, 0, 110)
statsFrame.Position = UDim2.new(0, 15, 0, 50)
statsFrame.BackgroundColor3 = elementBgColor
statsFrame.Parent = trackerMainFrame

local statsCorner = Instance.new("UICorner")
statsCorner.CornerRadius = UDim.new(0, 8)
statsCorner.Parent = statsFrame

local statsStroke = Instance.new("UIStroke")
statsStroke.Color = strokeColor
statsStroke.Thickness = 1.5
statsStroke.Parent = statsFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = statsFrame
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
listLayout.Padding = UDim.new(0, 8)

local xpLabel = Instance.new("TextLabel")
xpLabel.BackgroundTransparency = 1
xpLabel.Size = UDim2.new(1, 0, 0, 20)
xpLabel.Text = "XP: procurando"
xpLabel.Font = Enum.Font.GothamBold
xpLabel.TextSize = 15
xpLabel.TextColor3 = xpTextColor
xpLabel.LayoutOrder = 1
xpLabel.Parent = statsFrame

local timerLabel = Instance.new("TextLabel")
timerLabel.BackgroundTransparency = 1
timerLabel.Size = UDim2.new(1, 0, 0, 20)
timerLabel.Text = "00:00:00"
timerLabel.Font = Enum.Font.Gotham
timerLabel.TextSize = 14
timerLabel.TextColor3 = gray
timerLabel.LayoutOrder = 2
timerLabel.Parent = statsFrame

local rateLabel = Instance.new("TextLabel")
rateLabel.BackgroundTransparency = 1
rateLabel.Size = UDim2.new(1, 0, 0, 20)
rateLabel.Text = "≈ 0 XP/h"
rateLabel.Font = Enum.Font.GothamBold
rateLabel.TextSize = 14
rateLabel.TextColor3 = white
rateLabel.LayoutOrder = 3
rateLabel.Parent = statsFrame

local function updateAllScales()
	if not isAlive() then return end
	currentScale = getScreenScale()
	if markerUIScale and markerUIScale.Parent then
		markerUIScale.Scale = currentScale
	end
	if trackerUIScale and trackerUIScale.Parent then
		trackerUIScale.Scale = currentScale
	end
end

if Workspace.CurrentCamera then
	local vpConn
	vpConn = Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if not isAlive() then
			if vpConn then pcall(function() vpConn:Disconnect() end) end
			return
		end
		updateAllScales()
	end)
	trackConn(vpConn)
end
local cicloConcluido = false
local processandoReset = false
local ultimoValorXP = nil
local acionarResetPosMedia

local function encontrarXPObj()
	local melhor = nil
	local melhorPontuacao = -1
	local raizes = {}
	local data = LocalPlayer:FindFirstChild("Data")
	if data then table.insert(raizes, data) end
	local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
	if leaderstats then table.insert(raizes, leaderstats) end
	for _, raiz in ipairs(raizes) do
		for _, obj in ipairs(raiz:GetDescendants()) do
			if obj:IsA("ValueBase") and type(obj.Value) == "number" then
				local nome = cleanString(obj.Name)
				local caminho = cleanString(obj:GetFullName())
				local pontuacao = -1
				if nome == "xp" or nome == "seasonxp" or nome == "experience" or nome == "experiencepoints" then
					pontuacao = 100
				elseif string.find(nome, "xp") and not string.find(nome, "level") then
					pontuacao = 80
				elseif string.find(nome, "experience") and not string.find(nome, "level") then
					pontuacao = 70
				elseif string.find(caminho, "season") and string.find(nome, "progress") then
					pontuacao = 60
				end
				if pontuacao > melhorPontuacao then
					melhor = obj
					melhorPontuacao = pontuacao
				end
			end
		end
	end
	if melhor then
		xpObj = melhor
	end
	return xpObj
end

local function atualizarMediaCiclo()
	local calcTime = activeTime
	if calcTime <= 0 then
		calcTime = 1
	end
	local xpPerHour = math.floor((xpGanho / calcTime) * 3600)
	rateLabel.Text = "≈ " .. tostring(xpPerHour) .. " XP/h"
end

local xpConn = nil
local function conectarXPObj()
	local objAnterior = xpObj
	local obj = encontrarXPObj()
	if not obj then return nil end
	if xpConn and xpConn.Connected and objAnterior == obj then return obj end
	if xpConn then pcall(function() xpConn:Disconnect() end) end
	xpConn = obj.Changed:Connect(function()
		if isAlive() then verificarXP() end
	end)
	trackConn(xpConn)
	return obj
end

function verificarXP()
	if not isAlive() then return false end
	local obj = conectarXPObj()
	if not obj then
		xpLabel.Text = "XP: procurando"
		return false
	end
	local novoValor = obj.Value
	if ultimoValorXP == nil then
		ultimoValorXP = novoValor
		xpLabel.Text = "+" .. tostring(xpGanho) .. " XP"
		atualizarMediaCiclo()
		return false
	end
	if novoValor > ultimoValorXP then
		xpGanho = xpGanho + (novoValor - ultimoValorXP)
	elseif novoValor < ultimoValorXP then
		xpGanho = xpGanho + novoValor
	else
		return false
	end
	ultimoValorXP = novoValor
	xpLabel.Text = "+" .. tostring(xpGanho) .. " XP"
	atualizarMediaCiclo()
	return true
end

verificarXP()

task.spawn(function()
	while isAlive() and task.wait(1) do
		verificarXP()
		if isFarming then
			activeTime = activeTime + 1
			local hours = math.floor(activeTime / 3600)
			local minutes = math.floor((activeTime % 3600) / 60)
			local seconds = activeTime % 60
			timerLabel.Text = string.format("%02d:%02d:%02d", hours, minutes, seconds)
		end
	end
end)

local busy = false
local function clickMarkerPosition()
	if busy or not isAlive() or not marker or not marker.Parent then return end
	busy = true

	local guiInset = GuiService:GetGuiInset()
	local pos = circle.AbsolutePosition
	local size = circle.AbsoluteSize
	local x = math.floor(pos.X + (size.X / 2) + guiInset.X)
	local y = math.floor(pos.Y + (size.Y / 2) + guiInset.Y)

	marker.Visible = false
	task.wait(0.1)
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendMouseMoveEvent(x, y, game)
			task.wait(0.08)

			for i = 1, 3 do
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
				task.wait(0.12)
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
				task.wait(0.04)
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
				if i < 3 then
					task.wait(0.12)
				end
			end
		end)
	end

	if marker and marker.Parent then
		marker.Visible = true
	end
	busy = false
end

local function resetPlayer()
	atualizarMediaCiclo()
	pcall(function()
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = 0
		end
	end)
end

local inputConn
inputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not isAlive() then
		if inputConn then pcall(function() inputConn:Disconnect() end) end
		return
	end
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.V then
		clickMarkerPosition()
	elseif input.KeyCode == Enum.KeyCode.N then
		resetPlayer()
	end
end)
trackConn(inputConn)

local detectorEnterMatchConcluido = false
local enterMatchConnection = nil

local function executarAutomacaoDeItens()
	if not isAlive() then return end
	iniciarBotTP()
	local foundItems = scanFarmItems()
	for _, data in ipairs(foundItems) do
		if not isAlive() then return end
		if data.targetPart and data.targetPart.Parent then
			teleportAndCleanClick(data.targetPart, data.name, data.itemObject)
			task.wait(0.5)
		end
	end

	local function clicarCentroTela()
		local camera = Workspace.CurrentCamera
		if not VirtualInputManager or not camera then return end
		local viewport = camera.ViewportSize
		local x = math.floor(viewport.X / 2)
		local y = math.floor(viewport.Y / 2)
		pcall(function() VirtualInputManager:SendMouseMoveEvent(x, y, game) end)
		task.wait(0.05)
		pcall(function() VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
		task.wait(0.1)
		pcall(function() VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
	end

	local whiteCoords = itemUseCoordinates["whitekey"] and itemUseCoordinates["whitekey"][1]
	if whiteCoords then
		pcall(function()
			local camera = Workspace.CurrentCamera
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if hrp and camera then
				hrp.Anchored = true
				hrp.CFrame = CFrame.new(whiteCoords.pos)
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + whiteCoords.look.Unit)
			end
		end)
	end

	for _ = 1, 3 do
		task.wait(1)
		if not isAlive() then return end
		clicarCentroTela()
	end

	pcall(function()
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			if LocalPlayer.Character then
				camera.CameraSubject = LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
			end
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
			LocalPlayer.Character.HumanoidRootPart.Anchored = false
		end
	end)

	if not isAlive() then return end
	if VirtualInputManager then
		pcall(function() VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.W, false, game) end)

		for _ = 1, 2 do
			task.wait(0.85)
			if not isAlive() then break end
			clicarCentroTela()
		end

		if isAlive() then
			task.wait(2)
		end

		pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.W, false, game) end)
	end
end

acionarResetPosMedia = function()
	if processandoReset or cicloConcluido then return end
	processandoReset = true
	resetPlayer()
	task.wait(5.1)
	if isAlive() then
		clickMarkerPosition()
	end
	cicloConcluido = true
	processandoReset = false
end

local function executarCiclo()
	iniciarBotTP()
	task.wait(1)
	if not isAlive() then return end
	enviarSkipRemote()
	enviarConfigLobby()
	task.wait(1.5)
	if not isAlive() then return end
	enviarSkipRemote()
	task.wait(5)
	if not isAlive() then return end
	enviarSkipRemote()
	task.spawn(function()
		task.wait(1)
		if isAlive() then
			enviarSkipRemote()
		end
	end)
	task.wait(27)
	if not isAlive() then return end
	executarAutomacaoDeItens()
	task.wait(5)
	verificarXP()
	if isAlive() and not cicloConcluido and not processandoReset then
		acionarResetPosMedia()
	end
end

local function iniciarLoopDaAutomacao()
	task.spawn(function()
		while isAlive() do
			cicloConcluido = false
			pcall(executarCiclo)
			repeat task.wait(0.2) until cicloConcluido or not isAlive()
			task.wait(1)
		end
	end)
end

enterMatchConnection = LogService.MessageOut:Connect(function(message)
	if not isAlive() then
		if enterMatchConnection then
			pcall(function() enterMatchConnection:Disconnect() end)
			enterMatchConnection = nil
		end
		return
	end
	if detectorEnterMatchConcluido then return end
	if type(message) == "string" and #message < 300 and string.find(message, "EnterMatch", 1, true) then
		if string.find(message, "true%s+EnterMatch.*%s22%s*$") then
			detectorEnterMatchConcluido = true
			isFarming = true
			if enterMatchConnection then
				pcall(function() enterMatchConnection:Disconnect() end)
				enterMatchConnection = nil
			end
			iniciarLoopDaAutomacao()
		end
	end
end)
trackConn(enterMatchConnection)

trackerGui.Destroying:Connect(function()
	isRunning = false
	isFarming = false
	for i = #GlobalConnections, 1, -1 do
		local conn = GlobalConnections[i]
		if conn then
			pcall(function() conn:Disconnect() end)
		end
		GlobalConnections[i] = nil
	end
	enterMatchConnection = nil
	if voteGui and voteGui.Parent then
		pcall(function() voteGui:Destroy() end)
	end
end)

task.spawn(garantirHardModeAtivo)
