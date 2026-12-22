-- REXY RTX STYLE SHADER
-- Client-side visual preset for Roblox. Best used as a LocalScript.
-- This is an RTX-style lighting/weather effect, not hardware ray tracing.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end

local playerGui = player:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("REXY_RTX_GUI")
if oldGui then oldGui:Destroy() end

local oldWeather = Workspace:FindFirstChild("REXY_RTX_Weather")
if oldWeather then oldWeather:Destroy() end
local oldPuddles = Workspace:FindFirstChild("REXY_RTX_Puddles")
if oldPuddles then oldPuddles:Destroy() end

local function safeSet(object, property, value)
    pcall(function() object[property] = value end)
end

local original = {}
for _, property in ipairs({
    "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "FogStart", "FogEnd",
    "GlobalShadows", "ShadowSoftness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale"
}) do
    pcall(function() original[property] = Lighting[property] end)
end
pcall(function() original.Technology = Lighting.Technology end)

local terrain = Workspace:FindFirstChildOfClass("Terrain")
local originalWater = {}
if terrain then
    pcall(function() originalWater.WaterReflectance = terrain.WaterReflectance end)
    pcall(function() originalWater.WaterWaveSize = terrain.WaterWaveSize end)
    pcall(function() originalWater.WaterWaveSpeed = terrain.WaterWaveSpeed end)
end

local state = {
    open = false,
    rtx = true,
    shadows = true,
    bloom = true,
    sunrays = true,
    puddles = true,
    weather = "Clear",
    quality = "Ultra",
    stormToken = 0,
}

-- Lighting effects created by this script only.
local bloom = Instance.new("BloomEffect")
bloom.Name = "REXY_RTX_Bloom"
bloom.Intensity = 0.32
bloom.Size = 34
bloom.Threshold = 1.15
bloom.Parent = Lighting

local color = Instance.new("ColorCorrectionEffect")
color.Name = "REXY_RTX_Color"
color.Brightness = 0.025
color.Contrast = 0.12
color.Saturation = 0.16
color.TintColor = Color3.fromRGB(218, 235, 255)
color.Parent = Lighting

local sunrays = Instance.new("SunRaysEffect")
sunrays.Name = "REXY_RTX_SunRays"
sunrays.Intensity = 0.12
sunrays.Spread = 0.78
sunrays.Parent = Lighting

local atmosphere = Instance.new("Atmosphere")
atmosphere.Name = "REXY_RTX_Atmosphere"
atmosphere.Density = 0.19
atmosphere.Offset = 0.08
atmosphere.Color = Color3.fromRGB(199, 222, 255)
atmosphere.Decay = Color3.fromRGB(95, 111, 137)
atmosphere.Glare = 0.15
atmosphere.Haze = 1.1
atmosphere.Parent = Lighting

local weatherFolder = Instance.new("Folder")
weatherFolder.Name = "REXY_RTX_Weather"
weatherFolder.Parent = Workspace

local puddleFolder = Instance.new("Folder")
puddleFolder.Name = "REXY_RTX_Puddles"
puddleFolder.Parent = Workspace

local weatherParts = {}
local rng = Random.new()
for i = 1, 42 do
    local drop = Instance.new("Part")
    drop.Name = "WeatherParticle"
    drop.Anchored = true
    drop.CanCollide = false
    drop.CanTouch = false
    drop.CanQuery = false
    drop.CastShadow = false
    drop.Material = Enum.Material.Neon
    drop.Color = Color3.fromRGB(190, 220, 255)
    drop.Transparency = 1
    drop.Size = Vector3.new(0.045, 1.35, 0.045)
    drop.Parent = weatherFolder
    weatherParts[i] = {
        part = drop,
        offset = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(-10, 22), rng:NextNumber(-18, 18)),
    }
end

local function clearPuddles()
    for _, child in ipairs(puddleFolder:GetChildren()) do
        child:Destroy()
    end
end

local function makePuddles()
    clearPuddles()
    if not state.puddles then return end
    if state.weather ~= "Rain" and state.weather ~= "Storm" then return end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, puddleFolder, weatherFolder}

    for i = 1, 18 do
        local angle = (math.pi * 2) * (i / 18) + rng:NextNumber(-0.25, 0.25)
        local distance = rng:NextNumber(5, 28)
        local origin = root.Position + Vector3.new(math.cos(angle) * distance, 12, math.sin(angle) * distance)
        local result = Workspace:Raycast(origin, Vector3.new(0, -38, 0), params)
        if result and result.Normal.Y > 0.65 then
            local diameter = rng:NextNumber(2.2, 5.2)
            local puddle = Instance.new("Part")
            puddle.Name = "LocalPuddle"
            puddle.Shape = Enum.PartType.Cylinder
            puddle.Size = Vector3.new(0.055, diameter, diameter)
            puddle.CFrame = CFrame.new(result.Position + Vector3.new(0, 0.045, 0)) * CFrame.Angles(0, 0, math.rad(90))
            puddle.Anchored = true
            puddle.CanCollide = false
            puddle.CanTouch = false
            puddle.CanQuery = false
            puddle.CastShadow = false
            puddle.Material = Enum.Material.Glass
            puddle.Color = Color3.fromRGB(105, 135, 157)
            puddle.Transparency = 0.34
            puddle.Parent = puddleFolder
        end
    end
end

local function applyGraphics()
    if state.rtx then
        safeSet(Lighting, "Technology", Enum.Technology.Future)
        safeSet(Lighting, "Brightness", 2.1)
        safeSet(Lighting, "Ambient", Color3.fromRGB(78, 88, 108))
        safeSet(Lighting, "OutdoorAmbient", Color3.fromRGB(130, 145, 170))
        safeSet(Lighting, "EnvironmentDiffuseScale", 0.75)
        safeSet(Lighting, "EnvironmentSpecularScale", 1)
        safeSet(Lighting, "ShadowSoftness", 0.18)
        safeSet(terrain, "WaterReflectance", 0.85)
        safeSet(terrain, "WaterWaveSize", 0.18)
        safeSet(terrain, "WaterWaveSpeed", 12)
    else
        for property, value in pairs(original) do
            if property ~= "GlobalShadows" and property ~= "ShadowSoftness" and property ~= "ClockTime" and property ~= "FogStart" and property ~= "FogEnd" then
                safeSet(Lighting, property, value)
            end
        end
        for property, value in pairs(originalWater) do safeSet(terrain, property, value) end
    end

    safeSet(Lighting, "GlobalShadows", state.shadows)
    bloom.Enabled = state.rtx and state.bloom
    color.Enabled = state.rtx
    sunrays.Enabled = state.rtx and state.sunrays
    atmosphere.Enabled = state.rtx or state.weather == "Fog"
end

local function applyWeather()
    state.stormToken += 1
    local token = state.stormToken
    clearPuddles()

    if state.weather == "Clear" then
        safeSet(Lighting, "FogStart", original.FogStart or 0)
        safeSet(Lighting, "FogEnd", original.FogEnd or 100000)
        atmosphere.Density = state.rtx and 0.19 or 0
        atmosphere.Haze = 1.1
    elseif state.weather == "Rain" then
        safeSet(Lighting, "FogStart", 0)
        safeSet(Lighting, "FogEnd", 650)
        atmosphere.Density = 0.27
        atmosphere.Haze = 2.2
        atmosphere.Color = Color3.fromRGB(162, 185, 211)
        atmosphere.Decay = Color3.fromRGB(76, 91, 112)
        for _, item in ipairs(weatherParts) do
            item.part.Transparency = 0.22
            item.part.Size = Vector3.new(0.045, 1.55, 0.045)
        end
    elseif state.weather == "Storm" then
        safeSet(Lighting, "FogStart", 0)
        safeSet(Lighting, "FogEnd", 430)
        safeSet(Lighting, "Brightness", 1.35)
        atmosphere.Density = 0.34
        atmosphere.Haze = 3.4
        atmosphere.Color = Color3.fromRGB(135, 153, 180)
        atmosphere.Decay = Color3.fromRGB(62, 72, 93)
        for _, item in ipairs(weatherParts) do
            item.part.Transparency = 0.15
            item.part.Size = Vector3.new(0.055, 1.9, 0.055)
        end
        task.spawn(function()
            while state.weather == "Storm" and state.stormToken == token do
                task.wait(rng:NextNumber(4, 8))
                if state.weather ~= "Storm" or state.stormToken ~= token then break end
                local base = state.rtx and 1.35 or (original.Brightness or 2)
                local flashUp = TweenService:Create(Lighting, TweenInfo.new(0.08), {Brightness = base + 1.8})
                local flashDown = TweenService:Create(Lighting, TweenInfo.new(0.35), {Brightness = base})
                flashUp:Play()
                flashUp.Completed:Wait()
                if state.weather == "Storm" and state.stormToken == token then flashDown:Play() end
            end
        end)
    elseif state.weather == "Fog" then
        safeSet(Lighting, "FogStart", 0)
        safeSet(Lighting, "FogEnd", 190)
        atmosphere.Enabled = true
        atmosphere.Density = 0.48
        atmosphere.Haze = 4.5
        atmosphere.Color = Color3.fromRGB(205, 211, 220)
        atmosphere.Decay = Color3.fromRGB(125, 132, 145)
        for _, item in ipairs(weatherParts) do item.part.Transparency = 1 end
    elseif state.weather == "Snow" then
        safeSet(Lighting, "FogStart", 0)
        safeSet(Lighting, "FogEnd", 900)
        atmosphere.Density = 0.23
        atmosphere.Haze = 1.8
        atmosphere.Color = Color3.fromRGB(220, 232, 255)
        for _, item in ipairs(weatherParts) do
            item.part.Transparency = 0.12
            item.part.Size = Vector3.new(0.16, 0.16, 0.16)
            item.part.Material = Enum.Material.SmoothPlastic
            item.part.Color = Color3.fromRGB(245, 249, 255)
        end
    end

    if state.weather ~= "Rain" and state.weather ~= "Storm" and state.weather ~= "Snow" then
        for _, item in ipairs(weatherParts) do item.part.Transparency = 1 end
    else
        for _, item in ipairs(weatherParts) do
            if state.weather ~= "Snow" then
                item.part.Material = Enum.Material.Neon
                item.part.Color = Color3.fromRGB(190, 220, 255)
            end
        end
    end

    atmosphere.Enabled = state.rtx or state.weather == "Fog" or state.weather == "Rain" or state.weather == "Storm" or state.weather == "Snow"
    if state.puddles and (state.weather == "Rain" or state.weather == "Storm") then
        task.delay(0.25, makePuddles)
    end
end

local function resetVisuals()
    state.rtx = false
    state.shadows = original.GlobalShadows ~= false
    state.bloom = false
    state.sunrays = false
    state.puddles = false
    state.weather = "Clear"
    state.quality = "Eco"
    state.stormToken += 1
    for property, value in pairs(original) do safeSet(Lighting, property, value) end
    for property, value in pairs(originalWater) do safeSet(terrain, property, value) end
    bloom.Enabled = false
    color.Enabled = false
    sunrays.Enabled = false
    atmosphere.Enabled = false
    for _, item in ipairs(weatherParts) do item.part.Transparency = 1 end
    clearPuddles()
end

-- UI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "REXY_RTX_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function addCorner(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
    return corner
end

local function addStroke(object, colorValue, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = colorValue
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0
    stroke.Parent = object
    return stroke
end

local bubble = Instance.new("TextButton")
bubble.Name = "OpenButton"
bubble.Size = UDim2.fromOffset(58, 58)
bubble.Position = UDim2.new(1, -22, 1, -105)
bubble.AnchorPoint = Vector2.new(1, 1)
bubble.BackgroundColor3 = Color3.fromRGB(17, 21, 31)
bubble.Text = "R"
bubble.TextColor3 = Color3.fromRGB(220, 239, 255)
bubble.TextSize = 24
bubble.Font = Enum.Font.GothamBold
bubble.AutoButtonColor = true
bubble.Parent = gui
addCorner(bubble, 100)
addStroke(bubble, Color3.fromRGB(104, 190, 255), 2, 0.08)

local bubbleGradient = Instance.new("UIGradient")
bubbleGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 58, 82)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 15, 24)),
})
bubbleGradient.Rotation = 45
bubbleGradient.Parent = bubble

local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.AnchorPoint = Vector2.new(1, 1)
panel.Position = UDim2.new(1, -14, 1, -84)
panel.Size = UDim2.fromOffset(316, 390)
panel.BackgroundColor3 = Color3.fromRGB(13, 17, 26)
panel.Visible = false
panel.ClipsDescendants = true
panel.Parent = gui
addCorner(panel, 18)
addStroke(panel, Color3.fromRGB(85, 151, 205), 1.25, 0.18)

local panelGradient = Instance.new("UIGradient")
panelGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 34, 49)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 21)),
})
panelGradient.Rotation = 90
panelGradient.Parent = panel

local top = Instance.new("Frame")
top.Name = "Header"
top.Size = UDim2.new(1, 0, 0, 58)
top.BackgroundTransparency = 1
top.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 8)
title.Size = UDim2.new(1, -72, 0, 25)
title.Font = Enum.Font.GothamBold
title.Text = "REXY RTX"
title.TextColor3 = Color3.fromRGB(235, 244, 255)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.fromOffset(17, 32)
subtitle.Size = UDim2.new(1, -74, 0, 15)
subtitle.Font = Enum.Font.Gotham
subtitle.Text = "VISUAL ENVIRONMENT CONTROL"
subtitle.TextColor3 = Color3.fromRGB(130, 164, 195)
subtitle.TextSize = 9
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(34, 34)
close.Position = UDim2.new(1, -12, 0, 11)
close.AnchorPoint = Vector2.new(1, 0)
close.BackgroundColor3 = Color3.fromRGB(37, 47, 63)
close.Text = "–"
close.TextColor3 = Color3.fromRGB(230, 241, 255)
close.TextSize = 23
close.Font = Enum.Font.GothamBold
close.Parent = top
addCorner(close, 12)

local line = Instance.new("Frame")
line.Position = UDim2.new(0, 14, 0, 57)
line.Size = UDim2.new(1, -28, 0, 1)
line.BackgroundColor3 = Color3.fromRGB(70, 94, 119)
line.BackgroundTransparency = 0.45
line.BorderSizePixel = 0
line.Parent = panel

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "SettingsScroll"
scroll.Position = UDim2.fromOffset(10, 66)
scroll.Size = UDim2.new(1, -20, 1, -76)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3
scroll.ScrollBarImageColor3 = Color3.fromRGB(93, 163, 218)
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = panel

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = scroll

local function section(textValue)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -4, 0, 20)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = string.upper(textValue)
    label.TextColor3 = Color3.fromRGB(139, 186, 224)
    label.TextSize = 10
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = scroll
    return label
end

local function makeActionButton(textValue, parent, width)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(width or 1, width and 0 or -4, 0, 34)
    button.BackgroundColor3 = Color3.fromRGB(30, 40, 56)
    button.Text = textValue
    button.TextColor3 = Color3.fromRGB(225, 237, 250)
    button.TextSize = 11
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = true
    button.Parent = parent or scroll
    addCorner(button, 10)
    return button
end

local function toggleRow(labelText, initial, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 40)
    row.BackgroundColor3 = Color3.fromRGB(24, 31, 44)
    row.Parent = scroll
    addCorner(row, 10)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12, 0)
    label.Size = UDim2.new(1, -78, 1, 0)
    label.Font = Enum.Font.GothamMedium
    label.Text = labelText
    label.TextColor3 = Color3.fromRGB(220, 231, 244)
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local switch = Instance.new("TextButton")
    switch.Size = UDim2.fromOffset(48, 24)
    switch.Position = UDim2.new(1, -9, 0.5, 0)
    switch.AnchorPoint = Vector2.new(1, 0.5)
    switch.Font = Enum.Font.GothamBold
    switch.TextSize = 10
    switch.TextColor3 = Color3.fromRGB(245, 249, 255)
    switch.Parent = row
    addCorner(switch, 20)

    local enabled = initial
    local function paint()
        switch.Text = enabled and "ON" or "OFF"
        switch.BackgroundColor3 = enabled and Color3.fromRGB(44, 126, 184) or Color3.fromRGB(61, 68, 80)
    end
    paint()
    switch.MouseButton1Click:Connect(function()
        enabled = not enabled
        paint()
        callback(enabled)
    end)
    return function(value)
        enabled = value
        paint()
    end
end

section("Graphics preset")
local presetHolder = Instance.new("Frame")
presetHolder.Size = UDim2.new(1, -4, 0, 36)
presetHolder.BackgroundTransparency = 1
presetHolder.Parent = scroll
local presetLayout = Instance.new("UIGridLayout")
presetLayout.CellPadding = UDim2.fromOffset(6, 0)
presetLayout.CellSize = UDim2.new(1/3, -4, 1, 0)
presetLayout.Parent = presetHolder

local presetButtons = {}
local function setPresetVisual()
    for name, button in pairs(presetButtons) do
        button.BackgroundColor3 = (state.quality == name) and Color3.fromRGB(46, 126, 183) or Color3.fromRGB(30, 40, 56)
    end
end

local refreshToggles = nil

local function choosePreset(name)
    state.quality = name
    if name == "Eco" then
        state.rtx, state.shadows, state.bloom, state.sunrays = false, false, false, false
    elseif name == "Balanced" then
        state.rtx, state.shadows, state.bloom, state.sunrays = true, true, false, false
    else
        state.rtx, state.shadows, state.bloom, state.sunrays = true, true, true, true
    end
    applyGraphics()
    applyWeather()
    setPresetVisual()
    if refreshToggles then refreshToggles() end
end

for _, name in ipairs({"Eco", "Balanced", "Ultra"}) do
    local button = makeActionButton(name, presetHolder, 1/3)
    button.Size = UDim2.new(1, 0, 1, 0)
    presetButtons[name] = button
    button.MouseButton1Click:Connect(function() choosePreset(name) end)
end
setPresetVisual()

section("Weather")
local weatherHolder = Instance.new("Frame")
weatherHolder.Size = UDim2.new(1, -4, 0, 76)
weatherHolder.BackgroundTransparency = 1
weatherHolder.Parent = scroll
local weatherGrid = Instance.new("UIGridLayout")
weatherGrid.CellPadding = UDim2.fromOffset(6, 6)
weatherGrid.CellSize = UDim2.new(1/3, -4, 0, 34)
weatherGrid.Parent = weatherHolder

local weatherButtons = {}
local function paintWeather()
    for name, button in pairs(weatherButtons) do
        button.BackgroundColor3 = state.weather == name and Color3.fromRGB(46, 126, 183) or Color3.fromRGB(30, 40, 56)
    end
end

for _, name in ipairs({"Clear", "Rain", "Storm", "Fog", "Snow"}) do
    local button = makeActionButton(name, weatherHolder, 1/3)
    button.Size = UDim2.new(1, 0, 0, 34)
    weatherButtons[name] = button
    button.MouseButton1Click:Connect(function()
        state.weather = name
        applyWeather()
        applyGraphics()
        paintWeather()
    end)
end
paintWeather()

section("Visual effects")
local setRtxToggle = toggleRow("RTX-style lighting", state.rtx, function(value)
    state.rtx = value
    state.quality = "Custom"
    applyGraphics()
    setPresetVisual()
end)
local setShadowToggle = toggleRow("Dynamic shadows", state.shadows, function(value)
    state.shadows = value
    state.quality = "Custom"
    applyGraphics()
    setPresetVisual()
end)
local setBloomToggle = toggleRow("Bloom / glow", state.bloom, function(value)
    state.bloom = value
    state.quality = "Custom"
    applyGraphics()
    setPresetVisual()
end)
local setSunToggle = toggleRow("Sun rays", state.sunrays, function(value)
    state.sunrays = value
    state.quality = "Custom"
    applyGraphics()
    setPresetVisual()
end)
local setPuddleToggle = toggleRow("Rain puddles", state.puddles, function(value)
    state.puddles = value
    makePuddles()
end)
refreshToggles = function()
    setRtxToggle(state.rtx)
    setShadowToggle(state.shadows)
    setBloomToggle(state.bloom)
    setSunToggle(state.sunrays)
    setPuddleToggle(state.puddles)
end

section("Time of day")
local timeHolder = Instance.new("Frame")
timeHolder.Size = UDim2.new(1, -4, 0, 34)
timeHolder.BackgroundTransparency = 1
timeHolder.Parent = scroll
local timeLayout = Instance.new("UIGridLayout")
timeLayout.CellPadding = UDim2.fromOffset(6, 0)
timeLayout.CellSize = UDim2.new(0.5, -3, 1, 0)
timeLayout.Parent = timeHolder
local dayButton = makeActionButton("☀  Day", timeHolder, 0.5)
local nightButton = makeActionButton("☾  Night", timeHolder, 0.5)
dayButton.MouseButton1Click:Connect(function() safeSet(Lighting, "ClockTime", 14) end)
nightButton.MouseButton1Click:Connect(function() safeSet(Lighting, "ClockTime", 0) end)

local resetButton = makeActionButton("RESET VISUALS", scroll, 1)
resetButton.BackgroundColor3 = Color3.fromRGB(75, 47, 55)
resetButton.MouseButton1Click:Connect(function()
    resetVisuals()
    refreshToggles()
    paintWeather()
    state.quality = "Eco"
    setPresetVisual()
end)

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -4, 0, 22)
footer.BackgroundTransparency = 1
footer.Font = Enum.Font.Gotham
footer.Text = "LOCAL CLIENT EFFECTS  •  PERFORMANCE MAY VARY"
footer.TextColor3 = Color3.fromRGB(112, 133, 155)
footer.TextSize = 8
footer.Parent = scroll

local function resizePanel()
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(390, 780)
    local width = math.max(270, math.min(330, viewport.X - 26))
    local height = math.max(300, math.min(430, viewport.Y - 100))
    panel.Size = UDim2.fromOffset(width, height)
    panel.Position = UDim2.new(1, -14, 1, -84)
end
resizePanel()

local function openPanel()
    state.open = true
    bubble.Visible = false
    panel.Visible = true
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(390, 780)
    local width = math.max(270, math.min(330, viewport.X - 26))
    local height = math.max(300, math.min(430, viewport.Y - 100))
    panel.Size = UDim2.fromOffset(20, 20)
    TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(width, height)
    }):Play()
end

local function closePanel()
    state.open = false
    local tween = TweenService:Create(panel, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(20, 20)
    })
    tween:Play()
    tween.Completed:Connect(function()
        if not state.open then
            panel.Visible = false
            bubble.Visible = true
        end
    end)
end

bubble.MouseButton1Click:Connect(openPanel)
close.MouseButton1Click:Connect(closePanel)

-- Make the small floating orb draggable on touch or mouse.
local dragging = false
local dragInput, dragStart, startPosition
bubble.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = bubble.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
bubble.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - dragStart
        bubble.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)

-- Follow the camera with lightweight local weather particles.
local weatherConnection
weatherConnection = RunService.RenderStepped:Connect(function(deltaTime)
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local active = state.weather == "Rain" or state.weather == "Storm" or state.weather == "Snow"
    if not active then return end

    local speed = state.weather == "Snow" and 5 or (state.weather == "Storm" and 48 or 34)
    for _, item in ipairs(weatherParts) do
        item.offset = item.offset + Vector3.new(0, -speed * deltaTime, 0)
        if item.offset.Y < -14 then
            item.offset = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(13, 25), rng:NextNumber(-18, 18))
        end
        local worldPosition = camera.CFrame:PointToWorldSpace(item.offset)
        item.part.CFrame = CFrame.new(worldPosition) * CFrame.Angles(math.rad(12), 0, math.rad(12))
    end
end)

-- Refresh puddles occasionally while rain is active.
task.spawn(function()
    while gui.Parent do
        task.wait(8)
        if state.puddles and (state.weather == "Rain" or state.weather == "Storm") then
            makePuddles()
        end
    end
end)

-- Keep the menu inside the screen after rotation / viewport changes.
if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resizePanel)
end

applyGraphics()
applyWeather()

-- Restore client lighting and remove generated objects when the UI is destroyed.
gui.Destroying:Connect(function()
    if weatherConnection then weatherConnection:Disconnect() end
    resetVisuals()
    bloom:Destroy()
    color:Destroy()
    sunrays:Destroy()
    atmosphere:Destroy()
    weatherFolder:Destroy()
    puddleFolder:Destroy()
end)
