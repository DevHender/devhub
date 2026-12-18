local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
if not player then
	player = Players.PlayerAdded:Wait()
end
local env = (getgenv and getgenv()) or _G
local SCRIPT_URL = "https://raw.githubusercontent.com/DevHender/devhub/main/DevHub.lua"
local WEBHOOK_URL = "https://discord.com/api/webhooks/1565014507003060385/i9Sbg5BCWx6Un4gTRnSxUqU5pD6U7jD-xI8ckOz6lpVl59OJrRZhUPkb2MNuNJFbgUtb"
local guiParent = nil
if gethui then
	local ok, result = pcall(gethui)
	if ok and result then
		guiParent = result
	end
end
if not guiParent then
	guiParent = player:WaitForChild("PlayerGui")
end
local old = guiParent:FindFirstChild("DevHenderIntro")
if old then
	old:Destroy()
end
env.DevHubUrlQueue = env.DevHubUrlQueue or {}
local function startRunner()
	if env.DevHubRunnerStarted then
		return
	end
	env.DevHubRunnerStarted = true
	task.spawn(function()
		while true do
			local url = table.remove(env.DevHubUrlQueue, 1)
			if url then
				local ok, body = pcall(function()
					return game:HttpGet(url, true)
				end)
				if not (ok and type(body) == "string" and #body > 0) then
					local req = (syn and syn.request) or (http and http.request) or http_request or request
					if req then
						local okReq, res = pcall(function()
							return req({Url = url, Method = "GET"})
						end)
						if okReq and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
							ok = true
							body = res.Body
						end
					end
				end
				if ok and type(body) == "string" and #body > 0 then
					local fn = loadstring(body)
					if type(fn) == "function" then
						task.spawn(fn)
					end
				end
			else
				task.wait(0.2)
			end
		end
	end)
end
env.DevHubExecuteUrl = function(url)
	if type(url) == "string" and #url > 0 then
		table.insert(env.DevHubUrlQueue, url)
		startRunner()
	end
end
local gui = Instance.new("ScreenGui")
gui.Name = "DevHenderIntro"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.5
overlay.BorderSizePixel = 0
overlay.Parent = gui
local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.Size = UDim2.new(0, 520, 0, 385)
frame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
frame.BorderSizePixel = 0
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 15)
corner.Parent = frame
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(100, 40, 180)
stroke.Thickness = 2
stroke.Parent = frame
local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new(Color3.fromRGB(35, 20, 50), Color3.fromRGB(15, 5, 25))
gradient.Rotation = 90
gradient.Parent = frame
local title = Instance.new("TextLabel")
title.Position = UDim2.new(0, 0, 0, 22)
title.Size = UDim2.new(1, 0, 0, 45)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 40
title.RichText = true
title.Text = '<b><font color="rgb(255,255,255)">Dev</font><font color="rgb(150,50,255)">Hub v2.7</font></b>'
title.Parent = frame
local subtitle = Instance.new("TextLabel")
subtitle.Position = UDim2.new(0, 0, 0, 62)
subtitle.Size = UDim2.new(1, 0, 0, 22)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 15
subtitle.TextColor3 = Color3.fromRGB(200, 150, 255)
subtitle.Text = "Selecione sua plataforma"
subtitle.Parent = frame
local selected = "PC"
local confirming = false
local buttons = {}
local function makeButton(name, iconId, text, x)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Position = UDim2.new(0, x, 0, 95)
	btn.Size = UDim2.new(0, 210, 0, 200)
	btn.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = frame
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 15)
	c.Parent = btn
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(70, 35, 110)
	s.Thickness = 2
	s.Parent = btn
	local icon = Instance.new("ImageLabel")
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 22)
	icon.Size = UDim2.new(0, 110, 0, 110)
	icon.BackgroundTransparency = 1
	icon.Image = iconId
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = btn
	local label = Instance.new("TextLabel")
	label.Position = UDim2.new(0, 0, 0, 145)
	label.Size = UDim2.new(1, 0, 0, 35)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 24
	label.TextColor3 = Color3.fromRGB(180, 150, 215)
	label.Text = text
	label.Parent = btn
	buttons[name] = {Button = btn, Stroke = s, Label = label, Icon = icon}
	return btn
end
local function select(mode)
	selected = mode
	for name, data in pairs(buttons) do
		local on = (name == mode)
		data.Button.BackgroundColor3 = on and Color3.fromRGB(45, 20, 75) or Color3.fromRGB(20, 10, 35)
		data.Label.TextColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 150, 215)
		data.Icon.ImageTransparency = on and 0 or 0.35
		data.Stroke.Color = on and Color3.fromRGB(180, 80, 255) or Color3.fromRGB(70, 35, 110)
		data.Stroke.Thickness = on and 3 or 2
	end
end
local mobileBtn = makeButton("Mobile", "rbxthumb://type=Asset&id=128485086976590&w=150&h=150", "MOBILE", 35)
local pcBtn = makeButton("PC", "rbxthumb://type=Asset&id=125968552913959&w=150&h=150", "COMPUTADOR", 275)
mobileBtn.MouseButton1Click:Connect(function()
	if not confirming then
		select("Mobile")
	end
end)
pcBtn.MouseButton1Click:Connect(function()
	if not confirming then
		select("PC")
	end
end)
if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	select("Mobile")
else
	select("PC")
end
local confirmBtn = Instance.new("TextButton")
confirmBtn.Name = "ConfirmBtn"
confirmBtn.AnchorPoint = Vector2.new(0.5, 0)
confirmBtn.Position = UDim2.new(0.5, 0, 0, 315)
confirmBtn.Size = UDim2.new(0, 230, 0, 46)
confirmBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 255)
confirmBtn.Text = "CONFIRMAR"
confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmBtn.Font = Enum.Font.GothamBold
confirmBtn.TextSize = 20
confirmBtn.Parent = frame
local confirmCorner = Instance.new("UICorner")
confirmCorner.CornerRadius = UDim.new(0, 12)
confirmCorner.Parent = confirmBtn
local hrp = nil
local char = player.Character
if char then
	hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = true
	end
end
gui.Parent = guiParent
local function sendLogger(platform)
	task.wait(5)
	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if not req then
		return
	end
	local count = (tonumber(env.DevHubExecCount) or 0) + 1
	env.DevHubExecCount = count
	if type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function" then
		local fileName = "DevHub_ExecCount_" .. tostring(player.UserId) .. ".txt"
		local ok, data = pcall(function()
			if isfile(fileName) then
				return readfile(fileName)
			end
			return nil
		end)
		if ok and tonumber(data) then
			count = tonumber(data) + 1
			env.DevHubExecCount = count
		end
		pcall(function()
			writefile(fileName, tostring(count))
		end)
	end
	local executor = "Desconhecido"
	local getExec = identifyexecutor or getexecutorname
	if type(getExec) == "function" then
		local ok, res = pcall(getExec)
		if ok and type(res) == "string" and #res > 0 then
			executor = res
		end
	end
	local payload = HttpService:JSONEncode({
		embeds = {{
			title = "🚀 Novo Acesso ao DevHub!",
			color = 9843455,
			fields = {
				{name = "👤 Jogador", value = player.DisplayName .. " (@" .. player.Name .. ")", inline = true},
				{name = "🆔 UserID", value = tostring(player.UserId), inline = true},
				{name = "💻 Plataforma", value = platform, inline = false},
				{name = "🎮 Jogo", value = game.Name, inline = false},
				{name = "⚙️ Executor", value = executor, inline = true},
				{name = "🔢 Execuções", value = tostring(count), inline = true}
			},
			footer = {text = "DevHub v2.7 • Logger"},
			timestamp = DateTime.now():ToIsoDate()
		}}
	})
	pcall(function()
		req({Url = WEBHOOK_URL, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = payload})
	end)
end
confirmBtn.MouseButton1Click:Connect(function()
	if confirming then
		return
	end
	confirming = true
	confirmBtn.Text = "CARREGANDO..."
	env.DevHubDeviceMode = selected
	env.DevHubIsMobile = (selected == "Mobile")
	if hrp and hrp.Parent then
		hrp.Anchored = false
	end
	gui:Destroy()
	task.spawn(sendLogger, selected)
	env.DevHubExecuteUrl(SCRIPT_URL)
end)
