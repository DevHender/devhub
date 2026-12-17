local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local guiName = "EsteiraFarmExecutorGUI"

if getgenv and type(getgenv().EBoatCleanup) == "function" then
    pcall(getgenv().EBoatCleanup)
elseif type(_G.EBoatCleanup) == "function" then
    pcall(_G.EBoatCleanup)
end

local GlobalConnections = {}
local sessaoAtiva = true
local carregando = true

local function trackConn(conn)
    if conn then
        table.insert(GlobalConnections, conn)
    end
    return conn
end

local function GetRootPart()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

trackConn(player.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.zero)
end))

pcall(function() CoreGui[guiName]:Destroy() end)
pcall(function() player:WaitForChild("PlayerGui")[guiName]:Destroy() end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = guiName
if not pcall(function() screenGui.Parent = CoreGui end) then
    screenGui.Parent = player:WaitForChild("PlayerGui")
end

local CorGoldAndBlock = Color3.fromRGB(75, 225, 255)
local CorTimer        = Color3.fromRGB(190, 160, 230)

local frame = Instance.new("Frame", screenGui)
frame.Size = UDim2.new(0, 260, 0, 235)
frame.Position = UDim2.new(0.5, -130, 0.2, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 5, 25)
frame.BackgroundTransparency = 0.2
frame.BorderSizePixel = 0
frame.Active = true

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local strokeMain = Instance.new("UIStroke", frame)
strokeMain.Color = Color3.fromRGB(100, 40, 180)
strokeMain.Thickness = 1
strokeMain.Transparency = 0.3

local title = Instance.new("TextLabel", frame)
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Auto Farm - Build a Boat"
title.TextColor3 = Color3.fromRGB(200, 150, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14

local posInicial = Vector3.new(-51, 73, 1000)
local posFinalTotal = Vector3.new(-51, 73, 8710)
local posFinalCurta = Vector3.new(-51, 73, 3000)
local posPausa = Vector3.new(-55, 0, 9497)

local currentSpeed, transpFixa, currentCorredor = 370, 0.8, nil
local goldBlockAtivo, modoGoldAtivo = true, false

local switchContainer = Instance.new("Frame", frame)
switchContainer.Size, switchContainer.Position, switchContainer.BackgroundTransparency = UDim2.new(1, -30, 0, 32), UDim2.new(0, 15, 0, 32), 1

local switchLabel = Instance.new("TextLabel", switchContainer)
switchLabel.Size, switchLabel.BackgroundTransparency, switchLabel.Text = UDim2.new(0.65, 0, 1, 0), 1, "Modo Gold Block"
switchLabel.TextColor3, switchLabel.Font, switchLabel.TextSize, switchLabel.TextXAlignment = Color3.fromRGB(220, 180, 255), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left

local switchBtn = Instance.new("TextButton", switchContainer)
switchBtn.Size, switchBtn.Position, switchBtn.BackgroundColor3, switchBtn.Text = UDim2.new(0, 50, 0, 24), UDim2.new(1, -50, 0.5, -12), Color3.fromRGB(150, 50, 255), ""
Instance.new("UICorner", switchBtn).CornerRadius = UDim.new(1, 0)

local switchKnob = Instance.new("Frame", switchBtn)
switchKnob.Size, switchKnob.Position, switchKnob.AnchorPoint, switchKnob.BackgroundColor3 = UDim2.new(0, 20, 0, 20), UDim2.new(1, -22, 0.5, 0), Vector2.new(0, 0.5), Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", switchKnob).CornerRadius = UDim.new(1, 0)

local switchContainerGold = Instance.new("Frame", frame)
switchContainerGold.Size, switchContainerGold.Position, switchContainerGold.BackgroundTransparency = UDim2.new(1, -30, 0, 32), UDim2.new(0, 15, 0, 66), 1

local switchLabelGold = Instance.new("TextLabel", switchContainerGold)
switchLabelGold.Size, switchLabelGold.BackgroundTransparency, switchLabelGold.Text = UDim2.new(0.65, 0, 1, 0), 1, "Modo Gold"
switchLabelGold.TextColor3, switchLabelGold.Font, switchLabelGold.TextSize, switchLabelGold.TextXAlignment = Color3.fromRGB(220, 180, 255), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left

local switchBtnGold = Instance.new("TextButton", switchContainerGold)
switchBtnGold.Size, switchBtnGold.Position, switchBtnGold.BackgroundColor3, switchBtnGold.Text = UDim2.new(0, 50, 0, 24), UDim2.new(1, -50, 0.5, -12), Color3.fromRGB(35, 20, 50), ""
Instance.new("UICorner", switchBtnGold).CornerRadius = UDim.new(1, 0)

local switchKnobGold = Instance.new("Frame", switchBtnGold)
switchKnobGold.Size, switchKnobGold.Position, switchKnobGold.AnchorPoint, switchKnobGold.BackgroundColor3 = UDim2.new(0, 20, 0, 20), UDim2.new(0, 2, 0.5, 0), Vector2.new(0, 0.5), Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", switchKnobGold).CornerRadius = UDim.new(1, 0)

local startBtn = Instance.new("TextButton", frame)
startBtn.Size, startBtn.Position, startBtn.BackgroundColor3, startBtn.TextColor3, startBtn.Text, startBtn.Font, startBtn.TextSize = UDim2.new(0, 230, 0, 35), UDim2.new(0.5, -115, 0, 100), Color3.fromRGB(35, 20, 50), Color3.fromRGB(255, 255, 255), "AUTO FARM: OFF", Enum.Font.GothamBold, 14
Instance.new("UICorner", startBtn).CornerRadius = UDim.new(0, 8)

local btnStroke = Instance.new("UIStroke", startBtn)
btnStroke.Color, btnStroke.Thickness, btnStroke.ApplyStrokeMode = Color3.fromRGB(100, 40, 180), 1, Enum.ApplyStrokeMode.Border

local statsFrame = Instance.new("Frame", frame)
statsFrame.Size, statsFrame.Position, statsFrame.BackgroundColor3, statsFrame.BackgroundTransparency = UDim2.new(1, -20, 0, 72), UDim2.new(0, 10, 0, 145), Color3.fromRGB(35, 20, 50), 0.5
Instance.new("UICorner", statsFrame).CornerRadius = UDim.new(0, 8)

local statsStroke = Instance.new("UIStroke", statsFrame)
statsStroke.Color, statsStroke.Thickness, statsStroke.Transparency = Color3.fromRGB(100, 40, 180), 1, 0.5

local function formatNum(n)
    local formated, k = tostring(math.floor(n)), nil
    while true do
        formated, k = string.gsub(formated, "^(-?%d+)(%d%d%d)", '%1.%2')
        if k == 0 then break end
    end
    return formated
end

local function createLabel(parentFrame, text, color, pos, size, font)
    local lbl = Instance.new("TextLabel", parentFrame)
    lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment = UDim2.new(1, -10, 0, 20), pos, 1, text, color, font, size, Enum.TextXAlignment.Center
    return lbl
end

local earnedLabel = createLabel(statsFrame, "+0 Gold (0/h)", CorGoldAndBlock, UDim2.new(0, 5, 0, 4), 13, Enum.Font.GothamBold)
local blocksLabel = createLabel(statsFrame, "+0 Gold Block (0/h)", CorGoldAndBlock, UDim2.new(0, 5, 0, 24), 13, Enum.Font.GothamBold)
local timeLabel   = createLabel(statsFrame, "00:00:00", CorTimer, UDim2.new(0, 5, 0, 48), 12, Enum.Font.Gotham)

local function atualizarStatsVisibilidade()
    blocksLabel.Visible = goldBlockAtivo
    timeLabel.Position = UDim2.new(0, 5, 0, goldBlockAtivo and 48 or 28)
end

local function updateGoldSwitchVisuals()
    if carregando then return end
    if not goldBlockAtivo then
        TweenService:Create(switchBtnGold, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(25, 15, 35)}):Play()
        TweenService:Create(switchKnobGold, TweenInfo.new(0.2), {Position = UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = Color3.fromRGB(100, 100, 100)}):Play()
        switchLabelGold.TextColor3 = Color3.fromRGB(100, 100, 100)
    else
        switchLabelGold.TextColor3 = Color3.fromRGB(220, 180, 255)
        TweenService:Create(switchBtnGold, TweenInfo.new(0.2), {BackgroundColor3 = modoGoldAtivo and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(35, 20, 50)}):Play()
        TweenService:Create(switchKnobGold, TweenInfo.new(0.2), {Position = modoGoldAtivo and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = Color3.fromRGB(255, 255, 255)}):Play()
    end
end

updateGoldSwitchVisuals()
atualizarStatsVisibilidade()
switchBtn.Active, switchBtnGold.Active, startBtn.Active = false, false, false
switchBtn.BackgroundColor3 = Color3.fromRGB(65, 60, 75)
switchKnob.BackgroundColor3 = Color3.fromRGB(155, 150, 165)
switchLabel.TextColor3 = Color3.fromRGB(100, 95, 110)
switchBtnGold.BackgroundColor3 = Color3.fromRGB(65, 60, 75)
switchKnobGold.BackgroundColor3 = Color3.fromRGB(155, 150, 165)
switchLabelGold.TextColor3 = Color3.fromRGB(100, 95, 110)
startBtn.BackgroundColor3 = Color3.fromRGB(25, 22, 30)
startBtn.TextColor3 = Color3.fromRGB(100, 95, 110)
startBtn.Text = "CARREGANDO..."

trackConn(switchBtn.MouseButton1Click:Connect(function()
    if carregando then return end
    goldBlockAtivo = not goldBlockAtivo
    TweenService:Create(switchBtn, TweenInfo.new(0.2), {BackgroundColor3 = goldBlockAtivo and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(35, 20, 50)}):Play()
    TweenService:Create(switchKnob, TweenInfo.new(0.2), {Position = goldBlockAtivo and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)}):Play()
    if not goldBlockAtivo then modoGoldAtivo = false end
    updateGoldSwitchVisuals()
    atualizarStatsVisibilidade()
end))

trackConn(switchBtnGold.MouseButton1Click:Connect(function()
    if carregando or not goldBlockAtivo then return end
    modoGoldAtivo = not modoGoldAtivo
    updateGoldSwitchVisuals()
end))

local function getGoldSeguro()
    local dataFolder = player:FindFirstChild("Data")
    if dataFolder and dataFolder:FindFirstChild("Gold") then return tonumber(dataFolder.Gold.Value) or 0 end
    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        for _, stat in ipairs(leaderstats:GetChildren()) do
            if string.find(string.lower(stat.Name), "gold") then return tonumber(stat.Value) or 0 end
        end
    end
    return 0
end

local function criarCorredorEsteira(p1, p2)
    local modelo = Instance.new("Model", workspace)
    modelo.Name = "CorredorAutoFarm"

    local distancia, direcao = (p2 - p1).Magnitude, (p2 - p1).Unit
    local maxPartSize = 2000
    local numChunks = math.ceil(distancia / maxPartSize)

    local function criarParede(cf, tam, posOffset, isChao)
        local p = Instance.new("Part", modelo)
        p.Size, p.CFrame, p.Anchored, p.CanCollide, p.Transparency, p.Material = tam, cf * CFrame.new(posOffset), true, true, transpFixa, Enum.Material.SmoothPlastic
        if isChao then
            p.Name, p.BrickColor, p.AssemblyLinearVelocity = "Esteira", BrickColor.new("Royal purple"), direcao * currentSpeed
        else
            p.BrickColor = BrickColor.new("Magenta")
        end
    end

    for i = 1, numChunks do
        local chunkSize = (i == numChunks) and (distancia - (maxPartSize * (numChunks - 1))) or maxPartSize
        local cfChunk = CFrame.lookAt(p1 + (direcao * (((i - 1) * maxPartSize) + (chunkSize / 2))), p1 + (direcao * (((i - 1) * maxPartSize) + (chunkSize / 2))) + direcao)
        criarParede(cfChunk, Vector3.new(15, 2, chunkSize), Vector3.new(0, -7.5, 0), true)
        criarParede(cfChunk, Vector3.new(15, 2, chunkSize), Vector3.new(0, 7.5, 0), false)
        criarParede(cfChunk, Vector3.new(2, 15, chunkSize), Vector3.new(-7.5, 0, 0), false)
        criarParede(cfChunk, Vector3.new(2, 15, chunkSize), Vector3.new(7.5, 0, 0), false)
    end

    local cfTotal = CFrame.lookAt(p1:Lerp(p2, 0.5), p2)
    criarParede(cfTotal, Vector3.new(15, 15, 2), Vector3.new(0, 0, distancia/2 + 2), false)
    criarParede(cfTotal, Vector3.new(15, 15, 2), Vector3.new(0, 0, -distancia/2 - 2), false)

    return modelo
end

local autoFarmAtivo, isTraveling = false, false
local goldEarned, blocksEarned = 0, 0
local gPerHour, gbPerHour = 0, 0
local ciclosCompletos, farmInicio, proximoRelatorio = 0, nil, nil
local RELATORIO_WEBHOOK_URL = "https://discord.com/api/webhooks/1582873249740496997/ft4Sq45daeyRT410RIUWM7_TP_1IG-_Hbamknr6c_aVlH3NmL24wON2hYYEQd64ONkdT"

local function atualizarTextosStats()
    local textoGold = "+" .. formatNum(goldEarned) .. " Gold (" .. formatNum(gPerHour) .. "/h)"
    if earnedLabel.Text ~= textoGold then earnedLabel.Text = textoGold end
    local textoBlocos = "+" .. formatNum(blocksEarned) .. " Gold Block (" .. formatNum(gbPerHour) .. "/h)"
    if blocksLabel.Text ~= textoBlocos then blocksLabel.Text = textoBlocos end
end

local function enviarRelatorioEBoat()
    if not sessaoAtiva then return end
    if RELATORIO_WEBHOOK_URL == "" then return end
    local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
    if not httpRequest then return end
    local tempoDecorrido = farmInicio and math.max(os.time() - farmInicio, 0) or 0
    local goldPorHora = tempoDecorrido > 0 and math.floor((goldEarned / tempoDecorrido) * 3600) or 0
    local blocosPorHora = tempoDecorrido > 0 and math.floor((blocksEarned / tempoDecorrido) * 3600) or 0
    local modoTexto = "Gold"
    if goldBlockAtivo and modoGoldAtivo then
        modoTexto = "Gold Block + Gold"
    elseif goldBlockAtivo then
        modoTexto = "Gold Block"
    end
    local descricao = "**Nick:** " .. player.DisplayName .. " (@" .. player.Name .. ")"
        .. "\n**Modo:** " .. modoTexto
        .. "\n**Tempo:** " .. string.format("%02d:%02d:%02d", math.floor(tempoDecorrido / 3600), math.floor((tempoDecorrido % 3600) / 60), tempoDecorrido % 60)
    if not goldBlockAtivo then
        descricao = descricao .. "\n**Ciclos:** " .. formatNum(ciclosCompletos)
    end
    descricao = descricao .. "\n**Gold/h:** " .. formatNum(goldPorHora)
    if goldBlockAtivo then
        descricao = descricao
            .. "\n**GoldBlock/h:** " .. formatNum(blocosPorHora)
            .. "\n**Blocos de ouro:** " .. formatNum(blocksEarned)
    end
    local payload = HttpService:JSONEncode({
        ["embeds"] = {{
            ["title"] = "⛵ EBoat • Relatório de Farm",
            ["description"] = descricao,
            ["color"] = 6563252,
            ["footer"] = {
                ["text"] = "DevHub v2.7 • EBoat • " .. DateTime.now():FormatLocalTime("HH:mm DD/MM/YYYY", "pt-br")
            },
            ["timestamp"] = DateTime.now():ToIsoDate()
        }}
    })
    pcall(function()
        httpRequest({
            Url = RELATORIO_WEBHOOK_URL,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = payload
        })
    end)
end

local function verificarRelatorioEBoat()
    if not autoFarmAtivo or ciclosCompletos < 5 then return end
    if proximoRelatorio and os.time() < proximoRelatorio then return end
    proximoRelatorio = os.time() + 1800
    task.spawn(enviarRelatorioEBoat)
end

local function desligarAutoFarm()
    autoFarmAtivo, isTraveling = false, false
    goldEarned, blocksEarned = 0, 0
    gPerHour, gbPerHour = 0, 0
    ciclosCompletos, farmInicio, proximoRelatorio = 0, nil, nil

    if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
    startBtn.Text, startBtn.BackgroundColor3 = "AUTO FARM: OFF", Color3.fromRGB(35, 20, 50)
    atualizarTextosStats()
    if timeLabel.Text ~= "00:00:00" then timeLabel.Text = "00:00:00" end

    local character = player.Character
    if character and character:FindFirstChild("HumanoidRootPart") then
        character.HumanoidRootPart.Anchored = false
        character.HumanoidRootPart.AssemblyLinearVelocity, character.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end
end

trackConn(startBtn.MouseButton1Click:Connect(function()
    if carregando then return end
    autoFarmAtivo = not autoFarmAtivo
    if not autoFarmAtivo then return desligarAutoFarm() end

    startBtn.Text, startBtn.BackgroundColor3 = "AUTO FARM: ON", Color3.fromRGB(150, 50, 255)
    goldEarned, blocksEarned = 0, 0
    gPerHour, gbPerHour = 0, 0
    ciclosCompletos, farmInicio, proximoRelatorio = 0, os.time(), nil
    atualizarTextosStats()

    task.spawn(function()
        local tempoInicial = farmInicio
        local lastGold = getGoldSeguro()

        while autoFarmAtivo do
            local tempoDecorrido = os.time() - tempoInicial
            local currentGold = getGoldSeguro()

            if currentGold > lastGold then
                goldEarned = goldEarned + (currentGold - lastGold)
            end
            lastGold = currentGold

            if tempoDecorrido > 0 and (tempoDecorrido % 120 == 0) then
                gPerHour  = math.floor((goldEarned / tempoDecorrido) * 3600)
                gbPerHour = math.floor((blocksEarned / tempoDecorrido) * 3600)
            end

            atualizarTextosStats()
            local textoTempo = string.format("%02d:%02d:%02d", math.floor(tempoDecorrido / 3600), math.floor((tempoDecorrido % 3600) / 60), tempoDecorrido % 60)
            if timeLabel.Text ~= textoTempo then timeLabel.Text = textoTempo end
            verificarRelatorioEBoat()
            task.wait(1)
        end
    end)

    task.spawn(function()
        while autoFarmAtivo do
            local character = player.Character
            if not character or not character:FindFirstChild("HumanoidRootPart") or not character:FindFirstChild("Humanoid") then
                task.wait(1)
                continue
            end

            local hrp, humanoid = character.HumanoidRootPart, character.Humanoid
            if humanoid.Health <= 0 then
                task.wait(1)
                continue
            end

            local tempoExcedido = false

            if autoFarmAtivo then
                isTraveling = true
                if currentCorredor then currentCorredor:Destroy() end

                local alvoDaEsteira = (goldBlockAtivo and (modoGoldAtivo and posFinalTotal or posFinalCurta)) or posFinalTotal
                currentCorredor = criarCorredorEsteira(posInicial, alvoDaEsteira)
                hrp.Anchored, hrp.CFrame, startBtn.Text = false, CFrame.new(posInicial + Vector3.new(0, 3, 0)), "NA ESTEIRA..."

                local tempoInicioEsteira = os.clock()

                while isTraveling and autoFarmAtivo and character and hrp.Parent and humanoid.Health > 0 do
                    if hrp.Position.Z >= (alvoDaEsteira.Z - 30) then break end
                    if goldBlockAtivo and (os.clock() - tempoInicioEsteira) >= 24 then tempoExcedido = true; break end
                    task.wait(0.1)
                end

                isTraveling = false
                if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
            end

            if not autoFarmAtivo then break end
            hrp = GetRootPart()
            if not hrp then continue end

            hrp.AssemblyLinearVelocity, hrp.AssemblyAngularVelocity = Vector3.zero, Vector3.zero

            if goldBlockAtivo and not tempoExcedido then
                startBtn.Text, hrp.CFrame, hrp.Anchored = "NO BAÚ (ANCORADO)...", CFrame.new(posPausa), true
                task.wait(1)

                if not autoFarmAtivo then break end
                hrp.AssemblyLinearVelocity, hrp.AssemblyAngularVelocity, hrp.Anchored = Vector3.zero, Vector3.zero, false

                for i = 17, 1, -1 do
                    if not autoFarmAtivo then break end
                    startBtn.Text = "ESPERANDO: " .. i .. "s"
                    task.wait(1)
                end

                if autoFarmAtivo then
                    blocksEarned = blocksEarned + 1
                    atualizarTextosStats()
                end
            else
                startBtn.Text, hrp.CFrame, humanoid.Health = "MORRENDO...", CFrame.new(posFinalTotal.X, -5000, posFinalTotal.Z), 0
                for i = 5, 1, -1 do
                    if not autoFarmAtivo then break end
                    startBtn.Text = "RECOMEÇANDO: " .. i .. "s"
                    task.wait(1)
                end
            end

            if not autoFarmAtivo then break end
            ciclosCompletos = ciclosCompletos + 1
            verificarRelatorioEBoat()
            startBtn.Text = "REINICIANDO..."
        end
        if sessaoAtiva then desligarAutoFarm() end
    end)
end))

local function tornarArrastavel(janela)
    local dragging, dragInput, dragStart, startPos
    trackConn(janela.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, dragStart, startPos = true, input.Position, janela.Position
            local connFimDrag
            connFimDrag = trackConn(input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if connFimDrag then connFimDrag:Disconnect() end
                end
            end))
        end
    end))

    trackConn(janela.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
    end))

    trackConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            janela.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end


local function cleanupAll()
    sessaoAtiva = false
    autoFarmAtivo, isTraveling = false, false
    if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
    local character = player.Character
    if character and character:FindFirstChild("HumanoidRootPart") then
        character.HumanoidRootPart.Anchored = false
        character.HumanoidRootPart.AssemblyLinearVelocity, character.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end
    for i = #GlobalConnections, 1, -1 do
        local conn = GlobalConnections[i]
        if conn then
            pcall(function() conn:Disconnect() end)
        end
        GlobalConnections[i] = nil
    end
    pcall(function() screenGui:Destroy() end)
end

if getgenv then
    getgenv().EBoatCleanup = cleanupAll
end
_G.EBoatCleanup = cleanupAll

local function liberarBotoes()
    carregando = false
    switchBtn.Active, switchBtnGold.Active, startBtn.Active = true, true, true
    switchBtn.BackgroundColor3 = goldBlockAtivo and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(35, 20, 50)
    switchKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    switchLabel.TextColor3 = Color3.fromRGB(220, 180, 255)
    pcall(updateGoldSwitchVisuals)
    if not autoFarmAtivo then
        startBtn.Text = "AUTO FARM: OFF"
        startBtn.BackgroundColor3 = Color3.fromRGB(35, 20, 50)
        startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
end

task.spawn(function()
    local etapas = {
        function()
            tornarArrastavel(frame)
        end,
        function()
            atualizarStatsVisibilidade()
            atualizarTextosStats()
        end,
        function()
            getGoldSeguro()
        end
    }
    for _, etapa in ipairs(etapas) do
        if not sessaoAtiva then return end
        pcall(etapa)
        task.wait(0.04)
    end
    if sessaoAtiva then
        liberarBotoes()
    end
end)
