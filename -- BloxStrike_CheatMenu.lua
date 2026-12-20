-- BloxStrike_CheatMenu.lua
-- Full cheat menu for BloxStrike.
-- F1 toggles menu. Menu unlocks mouse while open. RightShift one-shot unlock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- ============================================================
-- CONFIG STATE
-- ============================================================
local C = {
    silentAim = false,
    silentFov = 200,
    silentPriority = "Crosshair",

    aimbot = false,
    aimbotFov = 150,
    aimbotSmooth = 0.25,
    aimbotVisible = false,

    triggerbot = false,
    triggerbotFov = 20,
    triggerbotDelay = 0,

    ragebot = false,

    legitbot = false,
    legitbotFov = 120,
    legitbotSmooth = 0.2,

    espEnabled = true,
    espBox = true,
    espName = true,
    espHealth = true,
    espDistance = true,
    espTracer = false,
    espChams = false,
    espTeam = false,

    speed = false,
    speedMultiplier = 2,
    noclip = false,
    fly = false,
    flySpeed = 60,
    infiniteJump = false,

    autoRespawn = false,
}

local keybindMods = {}

-- ============================================================
-- HELPERS
-- ============================================================
local function getLocalHumanoid()
    local char = LP.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function isEnemy(player)
    if player == LP then return false end
    if player.Team and LP.Team and player.Team == LP.Team then return false end
    return true
end

local function getAimPart(char)
    return char:FindFirstChild("Head")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("HumanoidRootPart")
end

local function getTarget(fov, priority, visibleOnly)
    local best, bestScore = nil, math.huge
    local center = Camera.ViewportSize / 2
    local camPos = Camera.CFrame.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if not isEnemy(p) then continue end

        local char = p.Character
        if not char then continue end

        local part = getAimPart(char)
        if not part then continue end

        local pos = part.Position
        local screenPos, onScreen = Camera:WorldToViewportPoint(pos)
        if not onScreen then continue end

        local distToCenter = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
        if distToCenter > fov then continue end

        if visibleOnly then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {LP.Character or LP, Camera}
            local ray = Workspace:Raycast(camPos, pos - camPos, params)
            if ray and ray.Instance and not ray.Instance:IsDescendantOf(char) then continue end
        end

        local score
        if priority == "Distance" then
            score = (pos - camPos).Magnitude
        elseif priority == "LowestHealth" then
            local hum = char:FindFirstChildOfClass("Humanoid")
            score = hum and hum.Health or 100
        else
            score = distToCenter
        end

        if score < bestScore then
            bestScore = score
            best = part
        end
    end

    return best
end

local function fireClick()
    if mouse1click then
        pcall(mouse1click)
    elseif syn and syn.mouse1click then
        pcall(syn.mouse1click)
    end
end

-- ============================================================
-- LOADING SCREEN
-- ============================================================
local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "BS_Load"
loadingGui.ResetOnSpawn = false
loadingGui.IgnoreGuiInset = true
loadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loadingGui.DisplayOrder = 999
loadingGui.Parent = LP:WaitForChild("PlayerGui")

local lf = Instance.new("Frame")
lf.Size = UDim2.new(1, 0, 1, 0)
lf.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
lf.BorderSizePixel = 0
lf.Parent = loadingGui

local lTitle = Instance.new("TextLabel")
lTitle.AnchorPoint = Vector2.new(0.5, 0.5)
lTitle.Position = UDim2.new(0.5, 0, 0.44, 0)
lTitle.Size = UDim2.new(0, 500, 0, 50)
lTitle.BackgroundTransparency = 1
lTitle.Text = "BLOXSTRIKE"
lTitle.Font = Enum.Font.GothamBold
lTitle.TextSize = 40
lTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
lTitle.Parent = lf

local lSub = Instance.new("TextLabel")
lSub.AnchorPoint = Vector2.new(0.5, 0.5)
lSub.Position = UDim2.new(0.5, 0, 0.50, 0)
lSub.Size = UDim2.new(0, 500, 0, 20)
lSub.BackgroundTransparency = 1
lSub.Text = "loading"
lSub.Font = Enum.Font.Gotham
lSub.TextSize = 12
lSub.TextColor3 = Color3.fromRGB(128, 128, 128)
lSub.Parent = lf

local lBarBg = Instance.new("Frame")
lBarBg.AnchorPoint = Vector2.new(0.5, 0.5)
lBarBg.Position = UDim2.new(0.5, 0, 0.58, 0)
lBarBg.Size = UDim2.new(0, 360, 0, 2)
lBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
lBarBg.BorderSizePixel = 0
lBarBg.Parent = lf

local lBarFill = Instance.new("Frame")
lBarFill.Size = UDim2.new(0, 0, 1, 0)
lBarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
lBarFill.BorderSizePixel = 0
lBarFill.Parent = lBarBg

local lStatus = Instance.new("TextLabel")
lStatus.AnchorPoint = Vector2.new(0.5, 0.5)
lStatus.Position = UDim2.new(0.5, 0, 0.63, 0)
lStatus.Size = UDim2.new(0, 360, 0, 16)
lStatus.BackgroundTransparency = 1
lStatus.Text = "initializing"
lStatus.Font = Enum.Font.Gotham
lStatus.TextSize = 10
lStatus.TextColor3 = Color3.fromRGB(100, 100, 100)
lStatus.Parent = lf

task.spawn(function()
    local steps = {
        {0.15, "loading modules"},
        {0.35, "resolving controller paths"},
        {0.55, "installing hooks"},
        {0.75, "wiring keybinds"},
        {0.95, "ready"},
    }
    for _, s in ipairs(steps) do
        TweenService:Create(lBarFill, TweenInfo.new(0.3), {Size = UDim2.new(s[1], 0, 1, 0)}):Play()
        lStatus.Text = s[2]
        task.wait(0.3)
    end
    task.wait(0.3)
    local ti = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    for _, o in ipairs({lf, lTitle, lSub, lBarBg, lBarFill, lStatus}) do
        TweenService:Create(o, ti, {BackgroundTransparency = 1}):Play()
        if o:IsA("TextLabel") then
            TweenService:Create(o, ti, {TextTransparency = 1}):Play()
        end
    end
    task.wait(0.6)
    loadingGui:Destroy()
end)

-- ============================================================
-- MENU FRAMEWORK
-- ============================================================
local menuGui = Instance.new("ScreenGui")
menuGui.Name = "BS_Menu"
menuGui.ResetOnSpawn = false
menuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
menuGui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 520, 0, 400)
main.Position = UDim2.new(0.5, -260, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.Parent = menuGui

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 32)
titleBar.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
titleBar.BorderSizePixel = 0
titleBar.Parent = main

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -100, 1, 0)
titleText.Position = UDim2.new(0, 12, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "BLOXSTRIKE // MENU"
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 12
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = titleBar

local titleHint = Instance.new("TextLabel")
titleHint.Size = UDim2.new(0, 60, 1, 0)
titleHint.Position = UDim2.new(1, -92, 0, 0)
titleHint.BackgroundTransparency = 1
titleHint.Text = "F1"
titleHint.Font = Enum.Font.Gotham
titleHint.TextSize = 10
titleHint.TextColor3 = Color3.fromRGB(120, 120, 120)
titleHint.TextXAlignment = Enum.TextXAlignment.Right
titleHint.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -32, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "×"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
closeBtn.Parent = titleBar
closeBtn.MouseButton1Click:Connect(function()
    main.Visible = false
end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 150, 1, -32)
sidebar.Position = UDim2.new(0, 0, 0, 32)
sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
sidebar.BorderSizePixel = 0
sidebar.Parent = main

-- THE FIX: sidebar needs a UIListLayout or all tab buttons stack at 0,0.
local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 2)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -150, 1, -32)
content.Position = UDim2.new(0, 150, 0, 32)
content.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
content.BorderSizePixel = 0
content.ClipsDescendants = true
content.Parent = main

-- Panel drag
local menuDrag = false
local menuDragStart, menuStartPos
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        menuDrag = true
        menuDragStart = input.Position
        menuStartPos = main.Position
        local conn
        conn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                menuDrag = false
                if conn then conn:Disconnect() end
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if menuDrag and input.UserInputType == Enum.UserInputType.MouseMovement then
        local d = input.Position - menuDragStart
        main.Position = UDim2.new(menuStartPos.X.Scale, menuStartPos.X.Offset + d.X,
                                  menuStartPos.Y.Scale, menuStartPos.Y.Offset + d.Y)
    end
end)

-- Tabs
local tabs = {}

local function createTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    btn.BorderSizePixel = 0
    btn.Text = name
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.TextColor3 = Color3.fromRGB(140, 140, 140)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = sidebar
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 16)
    pad.Parent = btn

    local panel = Instance.new("ScrollingFrame")
    panel.Size = UDim2.new(1, 0, 1, 0)
    panel.BackgroundTransparency = 1
    panel.BorderSizePixel = 0
    panel.ScrollBarThickness = 2
    panel.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
    panel.CanvasSize = UDim2.new(0, 0, 0, 0)
    panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
    panel.Visible = false
    panel.Parent = content

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = panel

    local pad2 = Instance.new("UIPadding")
    pad2.PaddingTop = UDim.new(0, 8)
    pad2.PaddingBottom = UDim.new(0, 8)
    pad2.PaddingLeft = UDim.new(0, 8)
    pad2.PaddingRight = UDim.new(0, 8)
    pad2.Parent = panel

    local tab = {btn = btn, panel = panel, name = name}
    table.insert(tabs, tab)

    btn.MouseButton1Click:Connect(function()
        for _, t in ipairs(tabs) do
            t.btn.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
            t.btn.TextColor3 = Color3.fromRGB(140, 140, 140)
            t.panel.Visible = false
        end
        btn.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        panel.Visible = true
    end)

    return panel
end

-- Toggle
local function createToggle(parent, name, key)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    row.BorderSizePixel = 0
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -70, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local toggle = Instance.new("TextButton")
    toggle.Size = UDim2.new(0, 38, 0, 18)
    toggle.Position = UDim2.new(1, -50, 0.5, -9)
    toggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    toggle.BorderSizePixel = 0
    toggle.Text = ""
    toggle.AutoButtonColor = false
    toggle.Parent = row
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(1, 0)
    tc.Parent = toggle

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(160, 160, 160)
    knob.BorderSizePixel = 0
    knob.Parent = toggle
    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0)
    kc.Parent = knob

    local function refresh()
        if C[key] then
            toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            knob.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
            knob.Position = UDim2.new(0, 22, 0.5, -7)
        else
            toggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            knob.BackgroundColor3 = Color3.fromRGB(160, 160, 160)
            knob.Position = UDim2.new(0, 2, 0.5, -7)
        end
    end
    refresh()

    toggle.MouseButton1Click:Connect(function()
        C[key] = not C[key]
        refresh()
    end)

    return row
end

-- Slider
local function createSlider(parent, name, key, min, max, fmt)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    row.BorderSizePixel = 0
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -20, 0, 18)
    label.Position = UDim2.new(0, 12, 0, 4)
    label.BackgroundTransparency = 1
    label.Text = name .. ": " .. tostring(C[key])
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 4)
    bar.Position = UDim2.new(0, 12, 0, 30)
    bar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    bar.BorderSizePixel = 0
    bar.Parent = row

    local fill = Instance.new("Frame")
    local t0 = (C[key] - min) / (max - min)
    fill.Size = UDim2.new(t0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bar

    local dragging = false
    local function setFromX(x)
        local abs = bar.AbsolutePosition.X
        local w = bar.AbsoluteSize.X
        if w <= 0 then return end
        local t = math.clamp((x - abs) / w, 0, 1)
        local val = min + t * (max - min)
        val = fmt and fmt(val) or math.floor(val)
        C[key] = val
        fill.Size = UDim2.new(t, 0, 1, 0)
        label.Text = name .. ": " .. tostring(val)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    return row
end

-- Keybind picker
local function createKeybind(parent, name, key, defaultKey)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    row.BorderSizePixel = 0
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -90, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 70, 0, 20)
    btn.Position = UDim2.new(1, -82, 0.5, -10)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.BorderSizePixel = 0
    btn.Text = defaultKey
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 11
    btn.TextColor3 = Color3.fromRGB(220, 220, 220)
    btn.Parent = row

    local capturing = false

    btn.MouseButton1Click:Connect(function()
        capturing = true
        btn.Text = "..."
    end)

    UserInputService.InputBegan:Connect(function(input, gpe)
        if not capturing then return end
        if gpe then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            btn.Text = input.KeyCode.Name
            keybindMods[key] = input.KeyCode
            capturing = false
        end
    end)

    keybindMods[key] = Enum[defaultKey]

    return row
end

-- ============================================================
-- ESP VIA DRAWING
-- ============================================================
local espDrawings = {}

local function cleanupESP()
    for player, drawings in pairs(espDrawings) do
        if not player.Parent then
            for _, d in pairs(drawings) do
                pcall(function() d:Remove() end)
            end
            espDrawings[player] = nil
        end
    end
end

local function createESPFor(player)
    local d = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Text"),
        distance = Drawing.new("Text"),
        tracer = Drawing.new("Line"),
    }
    d.box.Thickness = 1
    d.box.Filled = false
    d.box.Color = Color3.fromRGB(255, 255, 255)
    d.name.Center = true
    d.name.Outline = true
    d.name.Size = 13
    d.name.Color = Color3.fromRGB(255, 255, 255)
    d.health.Center = true
    d.health.Outline = true
    d.health.Size = 11
    d.health.Color = Color3.fromRGB(200, 200, 200)
    d.distance.Center = true
    d.distance.Outline = true
    d.distance.Size = 11
    d.distance.Color = Color3.fromRGB(200, 200, 200)
    d.tracer.Thickness = 1
    d.tracer.Color = Color3.fromRGB(255, 255, 255)
    return d
end

local function updateESP()
    cleanupESP()

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LP then continue end
        if not C.espTeam and player.Team and LP.Team and player.Team == LP.Team then continue end

        local char = player.Character
        local draw = espDrawings[player]

        local head = char and char:FindFirstChild("Head")
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))

        if not head or not root then
            if draw then
                for _, d in pairs(draw) do d.Visible = false end
            end
            continue
        end

        if not draw then
            draw = createESPFor(player)
            espDrawings[player] = draw
        end

        local topPos = head.Position + Vector3.new(0, head.Size.Y * 0.5, 0)
        local botPos = root.Position - Vector3.new(0, root.Size.Y * 0.5, 0)

        local sTop, onTop = Camera:WorldToViewportPoint(topPos)
        local sBot, onBot = Camera:WorldToViewportPoint(botPos)

        if not (onTop and onBot) then
            for _, d in pairs(draw) do d.Visible = false end
            continue
        end

        local height = math.abs(sBot.Y - sTop.Y)
        local width = height * 0.45
        local x = sTop.X - width * 0.5
        local y = sTop.Y

        draw.box.Visible = C.espEnabled and C.espBox
        draw.box.Position = Vector2.new(x, y)
        draw.box.Size = Vector2.new(width, height)

        draw.name.Visible = C.espEnabled and C.espName
        draw.name.Text = player.Name
        draw.name.Position = Vector2.new(x + width * 0.5, y - 16)

        local hum = char:FindFirstChildOfClass("Humanoid")
        if C.espEnabled and C.espHealth and hum then
            draw.health.Visible = true
            draw.health.Text = string.format("%d", math.floor(hum.Health))
            draw.health.Position = Vector2.new(x + width * 0.5, y + height + 2)
        else
            draw.health.Visible = false
        end

        if C.espEnabled and C.espDistance then
            local dist = (root.Position - Camera.CFrame.Position).Magnitude
            draw.distance.Visible = true
            draw.distance.Text = string.format("%dm", math.floor(dist))
            draw.distance.Position = Vector2.new(x + width * 0.5, y + height + 16)
        else
            draw.distance.Visible = false
        end

        if C.espEnabled and C.espTracer then
            draw.tracer.Visible = true
            draw.tracer.From = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y)
            draw.tracer.To = Vector2.new(x + width * 0.5, y + height * 0.5)
        else
            draw.tracer.Visible = false
        end
    end
end

-- ============================================================
-- CHAMS VIA HIGHLIGHT
-- ============================================================
local highlights = {}

local function updateChams()
    if not C.espChams then
        for player, hl in pairs(highlights) do
            hl:Destroy()
            highlights[player] = nil
        end
        return
    end

    for player, hl in pairs(highlights) do
        if not player.Parent then
            hl:Destroy()
            highlights[player] = nil
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LP then continue end
        if not C.espTeam and player.Team and LP.Team and player.Team == LP.Team then continue end

        local char = player.Character
        if not char then continue end

        if not highlights[player] then
            local hl = Instance.new("Highlight")
            hl.FillColor = Color3.fromRGB(255, 255, 255)
            hl.OutlineColor = Color3.fromRGB(0, 0, 0)
            hl.FillTransparency = 0.5
            hl.OutlineTransparency = 0
            hl.Adornee = char
            hl.Parent = char
            highlights[player] = hl
        end
    end
end

-- ============================================================
-- SILENT AIM HOOK
-- ============================================================
local function installSilentAim()
    local ok, ic = pcall(require, ReplicatedStorage:WaitForChild("Controllers"):WaitForChild("InventoryController"))
    if not ok or not ic or not ic.ShootWeapon then return end

    local original = ic.ShootWeapon
    ic.ShootWeapon = function(self, data)
        if C.silentAim and data and data.Bullets then
            local target = getTarget(C.silentFov, C.silentPriority, false)
            if target then
                for _, bullet in ipairs(data.Bullets) do
                    pcall(function()
                        bullet.Position = target.Position
                        bullet.Instance = target
                    end)
                end
            end
        end
        return original(self, data)
    end
end

task.spawn(installSilentAim)

-- ============================================================
-- FRAME LOOP
-- ============================================================
local lastTriggerFire = 0

RunService.RenderStepped:Connect(function()
    if C.aimbot then
        local kb = keybindMods.aimbot
        if not kb or UserInputService:IsKeyDown(kb) then
            local target = getTarget(C.aimbotFov, "Crosshair", C.aimbotVisible)
            if target then
                local cf = CFrame.new(Camera.CFrame.Position, target.Position)
                Camera.CFrame = Camera.CFrame:Lerp(cf, C.aimbotSmooth)
            end
        end
    end

    if C.legitbot then
        local target = getTarget(C.legitbotFov, "Crosshair", true)
        if target then
            local cf = CFrame.new(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(cf, C.legitbotSmooth)
        end
    end

    if C.ragebot then
        local target = getTarget(math.huge, "Crosshair", false)
        if target then
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
            if tick() - lastTriggerFire > 0.08 then
                lastTriggerFire = tick()
                fireClick()
            end
        end
    end

    if C.triggerbot then
        if tick() - lastTriggerFire >= C.triggerbotDelay / 1000 then
            local target = getTarget(C.triggerbotFov, "Crosshair", false)
            if target then
                lastTriggerFire = tick()
                fireClick()
            end
        end
    end

    updateESP()
    updateChams()
end)

-- ============================================================
-- MOVEMENT LOOP
-- ============================================================
local flyVelocity, flyGyro

local function startFly()
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    flyVelocity = Instance.new("BodyVelocity")
    flyVelocity.Parent = hrp
    flyVelocity.Velocity = Vector3.zero
    flyVelocity.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    flyVelocity.P = 10000

    flyGyro = Instance.new("BodyGyro")
    flyGyro.Parent = hrp
    flyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    flyGyro.P = 10000
    flyGyro.CFrame = hrp.CFrame
end

local function stopFly()
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
    if flyGyro then flyGyro:Destroy(); flyGyro = nil end
end

RunService.Heartbeat:Connect(function()
    local hum = getLocalHumanoid()
    if hum then
        hum.WalkSpeed = C.speed and (16 * C.speedMultiplier) or 16
    end

    local char = LP.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = not C.noclip
            end
        end
    end

    if C.fly then
        if not flyVelocity then startFly() end
        if flyVelocity and char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then stopFly(); return end

            local camCF = Camera.CFrame
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += camCF.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= camCF.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= camCF.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += camCF.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end

            flyVelocity.Velocity = dir * C.flySpeed
            flyGyro.CFrame = camCF
        end
    else
        if flyVelocity then stopFly() end
    end

    if C.autoRespawn and LP.Character then
        local h = LP.Character:FindFirstChildOfClass("Humanoid")
        if h and h.Health <= 0 then
            local remotes = ReplicatedStorage:FindFirstChild("NetworkRemotes")
            if remotes then
                local reset = remotes:FindFirstChild("ResetCharacter")
                if reset and reset:IsA("RemoteEvent") then
                    reset:FireServer()
                end
            end
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if C.infiniteJump then
        local hum = getLocalHumanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- ============================================================
-- BUILD TABS
-- ============================================================
local aimTab = createTab("Aiming")
createToggle(aimTab, "Silent Aim", "silentAim")
createSlider(aimTab, "Silent FOV", "silentFov", 10, 800, function(v) return math.floor(v) end)
createToggle(aimTab, "Aimbot", "aimbot")
createSlider(aimTab, "Aimbot FOV", "aimbotFov", 10, 800, function(v) return math.floor(v) end)
createSlider(aimTab, "Aimbot Smooth", "aimbotSmooth", 0.05, 1, function(v) return math.floor(v * 100) / 100 end)
createToggle(aimTab, "Aimbot Visible Only", "aimbotVisible")
createKeybind(aimTab, "Aimbot Hold Key", "aimbot", "E")
createToggle(aimTab, "Triggerbot", "triggerbot")
createSlider(aimTab, "Triggerbot FOV", "triggerbotFov", 1, 200, function(v) return math.floor(v) end)
createSlider(aimTab, "Triggerbot Delay (ms)", "triggerbotDelay", 0, 500, function(v) return math.floor(v) end)
createToggle(aimTab, "Ragebot", "ragebot")
createToggle(aimTab, "Legitbot", "legitbot")
createSlider(aimTab, "Legitbot FOV", "legitbotFov", 10, 500, function(v) return math.floor(v) end)
createSlider(aimTab, "Legitbot Smooth", "legitbotSmooth", 0.05, 1, function(v) return math.floor(v * 100) / 100 end)

local visTab = createTab("Visuals")
createToggle(visTab, "ESP Enabled", "espEnabled")
createToggle(visTab, "ESP Box", "espBox")
createToggle(visTab, "ESP Name", "espName")
createToggle(visTab, "ESP Health", "espHealth")
createToggle(visTab, "ESP Distance", "espDistance")
createToggle(visTab, "ESP Tracer", "espTracer")
createToggle(visTab, "ESP Chams", "espChams")
createToggle(visTab, "ESP Teammates", "espTeam")

local mvTab = createTab("Movement")
createToggle(mvTab, "Speed Hack", "speed")
createSlider(mvTab, "Speed Multiplier", "speedMultiplier", 1, 10, function(v) return math.floor(v * 10) / 10 end)
createToggle(mvTab, "Noclip", "noclip")
createToggle(mvTab, "Fly", "fly")
createSlider(mvTab, "Fly Speed", "flySpeed", 10, 300, function(v) return math.floor(v) end)
createToggle(mvTab, "Infinite Jump", "infiniteJump")

local miscTab = createTab("Misc")
createToggle(miscTab, "Auto Respawn", "autoRespawn")
local unlockRow = Instance.new("Frame")
unlockRow.Size = UDim2.new(1, 0, 0, 30)
unlockRow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
unlockRow.BorderSizePixel = 0
unlockRow.Parent = miscTab
local unlockLabel = Instance.new("TextLabel")
unlockLabel.Size = UDim2.new(1, -20, 1, 0)
unlockLabel.Position = UDim2.new(0, 12, 0, 0)
unlockLabel.BackgroundTransparency = 1
unlockLabel.Text = "Mouse Unlock: RightShift (or F1 menu open)"
unlockLabel.Font = Enum.Font.Gotham
unlockLabel.TextSize = 12
unlockLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
unlockLabel.TextXAlignment = Enum.TextXAlignment.Left
unlockLabel.Parent = unlockRow

-- Show first tab
tabs[1].btn.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
tabs[1].btn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabs[1].panel.Visible = true

-- ============================================================
-- MOUSE UNLOCK WATCHDOG
-- ============================================================
-- BloxStrike runs its own loop that re-sets MouseBehavior to LockCenter
-- every frame. A one-shot unlock gets overwritten immediately. While the
-- menu is visible we force Default every frame; the moment the menu
-- closes, we stop fighting and the game takes the mouse back for gameplay.
RunService.RenderStepped:Connect(function()
    if main.Visible then
        if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
            pcall(function()
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end)
        end
        if not UserInputService.MouseIconEnabled then
            pcall(function()
                UserInputService.MouseIconEnabled = true
            end)
        end
    end
end)

-- ============================================================
-- MENU TOGGLE + RIGHT-SHIFT UNLOCK
-- ============================================================
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.F1 then
        main.Visible = not main.Visible
    elseif input.KeyCode == Enum.KeyCode.RightShift then
        pcall(function()
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        end)
    end
end)
