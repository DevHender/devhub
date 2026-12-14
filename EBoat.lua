local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local LocalPlayer = player
local guiName = "EsteiraFarmExecutorGUI"

local Config = {
    HouseESP = false,
    TouchDelay = 0.18,
    DoorCooldown = 12,
    SafeSkyHeight = 250
}

local ESPCriados = {}
local PortasVisitadas = {}

local function GetRootPart()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

player.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.zero)
end)

pcall(function() CoreGui[guiName]:Destroy() end)
pcall(function() player:WaitForChild("PlayerGui")[guiName]:Destroy() end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = guiName
if not pcall(function() screenGui.Parent = CoreGui end) then
    screenGui.Parent = player:WaitForChild("PlayerGui")
end

local function LimparESPCasas()
    for _, inst in ipairs(ESPCriados) do
        if inst and inst.Parent then
            inst:Destroy()
        end
    end
    table.clear(ESPCriados)
end

local function CriarESP(alvo, texto)
    if not Config.HouseESP or not alvo then return end
    if alvo:FindFirstChild("HouseESP_Highlight") then return end

    local highlight = Instance.new("Highlight")
    table.insert(ESPCriados, highlight)
    highlight.Name = "HouseESP_Highlight"
    highlight.FillColor = Color3.fromRGB(255, 140, 20)
    highlight.OutlineColor = Color3.fromRGB(255, 215, 0)
    highlight.FillTransparency = 0.45
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = alvo
    highlight.Parent = alvo

    local basePart = alvo:IsA("BasePart") and alvo or alvo:FindFirstChildWhichIsA("BasePart", true)
    if basePart then
        local billboard = Instance.new("BillboardGui")
        table.insert(ESPCriados, billboard)
        billboard.Name = "HouseESP_Label"
        billboard.Adornee = basePart
        billboard.Size = UDim2.new(0, 160, 0, 40)
        billboard.StudsOffset = Vector3.new(0, 6, 0)
        billboard.AlwaysOnTop = true

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = texto
        label.TextColor3 = Color3.fromRGB(255, 170, 0)
        label.TextStrokeTransparency = 0.1
        label.TextScaled = true
        label.Font = Enum.Font.GothamBold
        label.Parent = billboard

        billboard.Parent = alvo
    end
end

local function EhPortaDeCasa(part)
    if not part:IsA("BasePart") then return false end
    if not part:FindFirstChildOfClass("TouchTransmitter") then return false end

    local nomePart = string.lower(part.Name)
    local modeloPai = part:FindFirstAncestorOfClass("Model")
    local nomePai = modeloPai and string.lower(modeloPai.Name) or ""
    local pastaHouses = Workspace:FindFirstChild("Houses") or Workspace:FindFirstChild("HalloweenHouses")

    if pastaHouses and part:IsDescendantOf(pastaHouses) then
        return true
    end

    if (string.find(nomePart, "door") or string.find(nomePart, "touch") or string.find(nomePart, "pad")) and
       (string.find(nomePai, "house") or string.find(nomePai, "halloween") or string.find(nomePai, "door")) then
        return true
    end

    return false
end

local function BuscarPortasDisponiveis()
    local portas = {}
    local agora = os.clock()

    for porta, tempo in pairs(PortasVisitadas) do
        if not porta.Parent or (agora - tempo) > Config.DoorCooldown then
            PortasVisitadas[porta] = nil
        end
    end

    local container = Workspace:FindFirstChild("Houses") or Workspace
    for _, desc in ipairs(container:GetDescendants()) do
        if EhPortaDeCasa(desc) then
            local modeloCasa = desc:FindFirstAncestorOfClass("Model") or desc
            CriarESP(modeloCasa, "CASA DE DOCE [PORTA]")

            if not PortasVisitadas[desc] then
                table.insert(portas, desc)
            end
        end
    end

    return portas
end

local CorGoldAndBlock = Color3.fromRGB(75, 225, 255)
local CorYellowCandy  = Color3.fromRGB(255, 225, 50)
local CorPurpleCandy  = Color3.fromRGB(230, 105, 255)
local CorTimer        = Color3.fromRGB(190, 160, 230)

local frame = Instance.new("Frame", screenGui)
frame.Size = UDim2.new(0, 260, 0, 275)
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
local goldBlockAtivo, modoGoldAtivo, candyModeAtivo = true, false, false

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

local switchContainerCandy = Instance.new("Frame", frame)
switchContainerCandy.Size, switchContainerCandy.Position, switchContainerCandy.BackgroundTransparency = UDim2.new(1, -30, 0, 32), UDim2.new(0, 15, 0, 100), 1

local switchLabelCandy = Instance.new("TextLabel", switchContainerCandy)
switchLabelCandy.Size, switchLabelCandy.BackgroundTransparency, switchLabelCandy.Text = UDim2.new(0.65, 0, 1, 0), 1, "Candy Farm (Halloween)"
switchLabelCandy.TextColor3, switchLabelCandy.Font, switchLabelCandy.TextSize, switchLabelCandy.TextXAlignment = Color3.fromRGB(255, 175, 80), Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left

local switchBtnCandy = Instance.new("TextButton", switchContainerCandy)
switchBtnCandy.Size, switchBtnCandy.Position, switchBtnCandy.BackgroundColor3, switchBtnCandy.Text = UDim2.new(0, 50, 0, 24), UDim2.new(1, -50, 0.5, -12), Color3.fromRGB(35, 20, 50), ""
Instance.new("UICorner", switchBtnCandy).CornerRadius = UDim.new(1, 0)

local switchKnobCandy = Instance.new("Frame", switchBtnCandy)
switchKnobCandy.Size, switchKnobCandy.Position, switchKnobCandy.AnchorPoint, switchKnobCandy.BackgroundColor3 = UDim2.new(0, 20, 0, 20), UDim2.new(0, 2, 0.5, 0), Vector2.new(0, 0.5), Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", switchKnobCandy).CornerRadius = UDim.new(1, 0)

local startBtn = Instance.new("TextButton", frame)
startBtn.Size, startBtn.Position, startBtn.BackgroundColor3, startBtn.TextColor3, startBtn.Text, startBtn.Font, startBtn.TextSize = UDim2.new(0, 230, 0, 35), UDim2.new(0.5, -115, 0, 140), Color3.fromRGB(35, 20, 50), Color3.fromRGB(255, 255, 255), "AUTO FARM: OFF", Enum.Font.GothamBold, 14
Instance.new("UICorner", startBtn).CornerRadius = UDim.new(0, 8)

local btnStroke = Instance.new("UIStroke", startBtn)
btnStroke.Color, btnStroke.Thickness, btnStroke.ApplyStrokeMode = Color3.fromRGB(100, 40, 180), 1, Enum.ApplyStrokeMode.Border

local statsFrame = Instance.new("Frame", frame)
statsFrame.Size, statsFrame.Position, statsFrame.BackgroundColor3, statsFrame.BackgroundTransparency = UDim2.new(1, -20, 0, 75), UDim2.new(0, 10, 0, 185), Color3.fromRGB(35, 20, 50), 0.5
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
local ycLabel     = createLabel(statsFrame, "+0 Yellow Candy (0/h)", CorYellowCandy, UDim2.new(0, 5, 0, 44), 13, Enum.Font.GothamBold)
local pcLabel     = createLabel(statsFrame, "+0 Purple Candy (0/h)", CorPurpleCandy, UDim2.new(0, 5, 0, 64), 13, Enum.Font.GothamBold)
local timeLabel   = createLabel(statsFrame, "00:00:00", CorTimer, UDim2.new(0, 5, 0, 48), 12, Enum.Font.Gotham)

ycLabel.Visible = false
pcLabel.Visible = false

local function updateStatsLayout()
    if candyModeAtivo then
        ycLabel.Visible = true
        pcLabel.Visible = true
        timeLabel.Position = UDim2.new(0, 5, 0, 88)
        TweenService:Create(statsFrame, TweenInfo.new(0.2), {Size = UDim2.new(1, -20, 0, 112)}):Play()
        TweenService:Create(frame, TweenInfo.new(0.2), {Size = UDim2.new(0, 260, 0, 310)}):Play()
    else
        ycLabel.Visible = false
        pcLabel.Visible = false
        timeLabel.Position = UDim2.new(0, 5, 0, 48)
        TweenService:Create(statsFrame, TweenInfo.new(0.2), {Size = UDim2.new(1, -20, 0, 72)}):Play()
        TweenService:Create(frame, TweenInfo.new(0.2), {Size = UDim2.new(0, 260, 0, 270)}):Play()
    end
end

local function updateGoldSwitchVisuals()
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
updateStatsLayout()

switchBtn.MouseButton1Click:Connect(function()
    goldBlockAtivo = not goldBlockAtivo
    TweenService:Create(switchBtn, TweenInfo.new(0.2), {BackgroundColor3 = goldBlockAtivo and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(35, 20, 50)}):Play()
    TweenService:Create(switchKnob, TweenInfo.new(0.2), {Position = goldBlockAtivo and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)}):Play()
    if not goldBlockAtivo then modoGoldAtivo = false end
    updateGoldSwitchVisuals()
end)

switchBtnGold.MouseButton1Click:Connect(function()
    if not goldBlockAtivo then return end
    modoGoldAtivo = not modoGoldAtivo
    updateGoldSwitchVisuals()
end)

switchBtnCandy.MouseButton1Click:Connect(function()
    candyModeAtivo = not candyModeAtivo
    Config.HouseESP = candyModeAtivo
    if not candyModeAtivo then
        LimparESPCasas()
    end
    TweenService:Create(switchBtnCandy, TweenInfo.new(0.2), {BackgroundColor3 = candyModeAtivo and Color3.fromRGB(230, 105, 20) or Color3.fromRGB(35, 20, 50)}):Play()
    TweenService:Create(switchKnobCandy, TweenInfo.new(0.2), {Position = candyModeAtivo and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)}):Play()
    updateStatsLayout()
end)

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

local function getCandiesSeguro()
    local roxa, amarela = 0, 0
    local dataFolder = player:FindFirstChild("Data")
    if dataFolder then
        for _, item in ipairs(dataFolder:GetChildren()) do
            local nome = string.lower(item.Name)
            local val = tonumber(item.Value) or 0
            if string.find(nome, "candy") then
                if string.find(nome, "purple") or string.find(nome, "pink") or string.find(nome, "roxa") or string.find(nome, "rosa") then
                    roxa = roxa + val
                elseif string.find(nome, "yellow") or string.find(nome, "orange") or string.find(nome, "amarela") or string.find(nome, "gold") then
                    amarela = amarela + val
                end
            end
        end
    end

    local function checarContainer(container)
        if not container then return end
        for _, tool in ipairs(container:GetChildren()) do
            local nome = string.lower(tool.Name)
            if string.find(nome, "candy") or string.find(nome, "doce") or string.find(nome, "bala") then
                local qtd = (tool:FindFirstChild("Amount") and tonumber(tool.Amount.Value)) or 1
                if string.find(nome, "purple") or string.find(nome, "pink") or string.find(nome, "roxa") or string.find(nome, "rosa") then
                    roxa = roxa + qtd
                elseif string.find(nome, "yellow") or string.find(nome, "orange") or string.find(nome, "amarela") then
                    amarela = amarela + qtd
                end
            end
        end
    end

    if roxa == 0 and amarela == 0 then
        checarContainer(player:FindFirstChild("Backpack"))
        checarContainer(player.Character)
    end

    return roxa, amarela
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
local goldEarned, blocksEarned, ycEarned, pcEarned = 0, 0, 0, 0
local gPerHour, gbPerHour, ycPerHour, pcPerHour = 0, 0, 0, 0

local function atualizarTextosStats()
    earnedLabel.Text = "+" .. formatNum(goldEarned) .. " Gold (" .. formatNum(gPerHour) .. "/h)"
    blocksLabel.Text = "+" .. formatNum(blocksEarned) .. " Gold Block (" .. formatNum(gbPerHour) .. "/h)"
    ycLabel.Text     = "+" .. formatNum(ycEarned) .. " Yellow Candy (" .. formatNum(ycPerHour) .. "/h)"
    pcLabel.Text     = "+" .. formatNum(pcEarned) .. " Purple Candy (" .. formatNum(pcPerHour) .. "/h)"
end

local function VisitarCasasDisponiveis(portas)
    for _, porta in ipairs(portas) do
        if not autoFarmAtivo or not candyModeAtivo then break end
        local root = GetRootPart()
        if not root or not porta.Parent then break end

        PortasVisitadas[porta] = os.clock()
        startBtn.Text = "PEGANDO DOCES..."

        root.Anchored = false
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = porta.CFrame * CFrame.new(0, 1.5, 0)

        if typeof(firetouchinterest) == "function" then
            pcall(function()
                firetouchinterest(root, porta, 0)
                firetouchinterest(root, porta, 1)
            end)
        end

        task.wait(Config.TouchDelay)
    end
end

local function desligarAutoFarm()
    autoFarmAtivo, isTraveling = false, false
    goldEarned, blocksEarned, ycEarned, pcEarned = 0, 0, 0, 0
    gPerHour, gbPerHour, ycPerHour, pcPerHour = 0, 0, 0, 0

    if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
    startBtn.Text, startBtn.BackgroundColor3 = "AUTO FARM: OFF", Color3.fromRGB(35, 20, 50)
    atualizarTextosStats()
    timeLabel.Text = "00:00:00"
    LimparESPCasas()

    local character = player.Character
    if character and character:FindFirstChild("HumanoidRootPart") then
        character.HumanoidRootPart.Anchored = false
        character.HumanoidRootPart.AssemblyLinearVelocity, character.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end
end

startBtn.MouseButton1Click:Connect(function()
    autoFarmAtivo = not autoFarmAtivo
    if not autoFarmAtivo then return desligarAutoFarm() end

    startBtn.Text, startBtn.BackgroundColor3 = "AUTO FARM: ON", Color3.fromRGB(150, 50, 255)
    goldEarned, blocksEarned, ycEarned, pcEarned = 0, 0, 0, 0
    gPerHour, gbPerHour, ycPerHour, pcPerHour = 0, 0, 0, 0
    atualizarTextosStats()

    task.spawn(function()
        local tempoInicial = os.time()
        local lastGold = getGoldSeguro()
        local lastRoxa, lastAmarela = getCandiesSeguro()

        while autoFarmAtivo do
            local tempoDecorrido = os.time() - tempoInicial
            local currentGold = getGoldSeguro()
            local curRoxa, curAmarela = getCandiesSeguro()

            if currentGold > lastGold then
                goldEarned = goldEarned + (currentGold - lastGold)
            end
            lastGold = currentGold

            if curAmarela > lastAmarela then
                ycEarned = ycEarned + (curAmarela - lastAmarela)
            end
            if curRoxa > lastRoxa then
                pcEarned = pcEarned + (curRoxa - lastRoxa)
            end
            lastRoxa, lastAmarela = curRoxa, curAmarela

            if tempoDecorrido > 0 and (tempoDecorrido % 120 == 0) then
                gPerHour  = math.floor((goldEarned / tempoDecorrido) * 3600)
                gbPerHour = math.floor((blocksEarned / tempoDecorrido) * 3600)
                ycPerHour = math.floor((ycEarned / tempoDecorrido) * 3600)
                pcPerHour = math.floor((pcEarned / tempoDecorrido) * 3600)
            end

            atualizarTextosStats()
            timeLabel.Text = string.format("%02d:%02d:%02d", math.floor(tempoDecorrido / 3600), math.floor((tempoDecorrido % 3600) / 60), tempoDecorrido % 60)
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

            local visitouCasasNesteCiclo = false

            if candyModeAtivo then
                local portasIniciais = BuscarPortasDisponiveis()
                if #portasIniciais > 0 then
                    VisitarCasasDisponiveis(portasIniciais)
                    visitouCasasNesteCiclo = true
                end
            end

            local tempoExcedido = false

            if not visitouCasasNesteCiclo and autoFarmAtivo then
                isTraveling = true
                if currentCorredor then currentCorredor:Destroy() end

                local alvoDaEsteira = (goldBlockAtivo and (modoGoldAtivo and posFinalTotal or posFinalCurta)) or posFinalTotal
                currentCorredor = criarCorredorEsteira(posInicial, alvoDaEsteira)
                hrp.Anchored, hrp.CFrame, startBtn.Text = false, CFrame.new(posInicial + Vector3.new(0, 3, 0)), "NA ESTEIRA..."

                local tempoInicioEsteira = os.clock()
                local ultimoCheckCasas = 0

                while isTraveling and autoFarmAtivo and character and hrp.Parent and humanoid.Health > 0 do
                    if candyModeAtivo and (os.clock() - ultimoCheckCasas >= 0.4) then
                        ultimoCheckCasas = os.clock()
                        local portasMeio = BuscarPortasDisponiveis()
                        if #portasMeio > 0 then
                            if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
                            VisitarCasasDisponiveis(portasMeio)
                            visitouCasasNesteCiclo = true
                            break
                        end
                    end

                    if hrp.Position.Z >= (alvoDaEsteira.Z - 30) then break end
                    if goldBlockAtivo and (os.clock() - tempoInicioEsteira) >= 24 then tempoExcedido = true; break end
                    task.wait(0.1)
                end

                isTraveling = false
                if currentCorredor then currentCorredor:Destroy(); currentCorredor = nil end
            end

            if not autoFarmAtivo then break end

            if candyModeAtivo then
                local portasFinais = BuscarPortasDisponiveis()
                if #portasFinais > 0 then
                    VisitarCasasDisponiveis(portasFinais)
                end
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
            startBtn.Text = "REINICIANDO..."
        end
        desligarAutoFarm()
    end)
end)

local function tornarArrastavel(janela)
    local dragging, dragInput, dragStart, startPos
    janela.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, dragStart, startPos = true, input.Position, janela.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)

    janela.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            janela.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

tornarArrastavel(frame)
