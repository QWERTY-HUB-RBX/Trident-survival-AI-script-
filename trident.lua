--[[
  Trident Survival ULTIMATE v3 — Delta Executor
  Меню по правому Shift
--]]

local Core = {
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    Workspace = game:GetService("Workspace"),
    Lighting = game:GetService("Lighting"),
    UserInput = game:GetService("UserInputService"),
    Http = game:GetService("HttpService"),
    SoundService = game:GetService("SoundService"),
    Camera = workspace.CurrentCamera,
    LocalPlayer = game:GetService("Players").LocalPlayer,
    Mouse = game:GetService("Players").LocalPlayer:GetMouse()
}

-- Блок детекта
local mt = getrawmetatable(game)
local old = mt.__index
setreadonly(mt, false)
mt.__index = newcclosure(function(self, key)
    if key == "IsLoaded" or key == "IsDescendantOf" or key == "FindFirstChild" or key == "WaitForChild" then
        return function(...) return true end
    end
    return old(self, key)
end)
setreadonly(mt, true)

-- ============================================================
--  НАСТРОЙКИ
-- ============================================================
local Settings = {
    Aimbot = { Enabled = true, Smooth = 0.3, FOV = 120 },
    SilentAim = { Enabled = true },
    NoRecoil = { Enabled = false },
    ESP = { Enabled = true, Distance = 300, Players = true, Items = true, Containers = true, Corpses = true },
    ItemESP = { Enabled = true, Distance = 150 },
    Tracers = { Enabled = true, Color = Color3.fromRGB(0,255,255) },
    SkeletonESP = { Enabled = true, Color = Color3.fromRGB(255,255,255) },
    Watermark = { Enabled = true },
    SoundESP = { Enabled = true, Radius = 100 },
    PanicMode = { Enabled = false, Key = "P" },
    XRay = { Enabled = true },
    FullBright = { Enabled = true },
    NoGrass = { Enabled = true },
    Fly = { Enabled = false, Speed = 70, Key = "F" },
    Speed = { Enabled = true, Multiplier = 3.2, Key = "V" },
    CarNoclip = { Enabled = false, Speed = 90, Key = "N" },
    Spider = { Enabled = false, Speed = 30, Key = "B" },
    KillAura = { Enabled = false, Radius = 40, Damage = 15, Key = "K" },
    AntiStun = { Enabled = false },
    HeadSize = { Enabled = false, Scale = 1.5 },
    RGBDecor = { Enabled = false, Speed = 1 },
    Zoom = { Enabled = true, Level = 1, Min = 0.3, Max = 3, Step = 0.1 },
    InventoryChecker = { Enabled = true, Scale = 0.8 },
    HeadshotSound = { Enabled = true, Volume = 0.5 }
}

local SaveFile = "TridentULTIMATE_v3_Settings.json"

local function SaveSettings()
    local json = Core.Http:JSONEncode(Settings)
    writefile(SaveFile, json)
end

local function LoadSettings()
    if isfile(SaveFile) then
        local data = readfile(SaveFile)
        local decoded = Core.Http:JSONDecode(data)
        if decoded then
            for k, v in pairs(decoded) do
                if type(v) == "table" then
                    for k2, v2 in pairs(v) do
                        Settings[k][k2] = v2
                    end
                else
                    Settings[k] = v
                end
            end
        end
    end
end
LoadSettings()

-- Бинды
local Keybinds = {
    Fly = "F",
    Speed = "V",
    KillAura = "K",
    Aimbot = "Z",
    ESP = "X",
    CarNoclip = "N",
    Spider = "B",
    Panic = "P",
    Menu = "RightShift"   -- <--- ИЗМЕНЕНО
}

-- ============================================================
--  ЗВУК ПОПАДАНИЯ В ГОЛОВУ (Rust Style)
-- ============================================================
local function PlayHeadshotSound()
    if not Settings.HeadshotSound.Enabled then return end
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://9120282921"
    sound.Volume = Settings.HeadshotSound.Volume
    sound.Parent = Core.SoundService
    sound:Play()
    task.wait(sound.TimeLength)
    sound:Destroy()
end

local oldDamage = hookfunction(Instance.new("Humanoid").TakeDamage, function(self, amount)
    if self and self.Parent and self.Parent:FindFirstChild("Head") then
        local head = self.Parent.Head
        local origin = Core.Camera.CFrame.Position
        local direction = (head.Position - origin).Unit
        local hit, pos = workspace:Raycast(origin, direction * 200)
        if hit and hit.Parent == self.Parent then
            PlayHeadshotSound()
        end
    end
    return oldDamage(self, amount)
end)

-- ============================================================
--  МЕНЮ (полноценное, с масштабированием)
-- ============================================================
local MenuOpen = false
local Dragging = false
local DragStart, DragOffset
local MenuScale = 1.0
local MenuMinScale = 0.5
local MenuMaxScale = 1.5

local gui = Instance.new("ScreenGui")
gui.Name = "TridentULTIMATE"
gui.Parent = Core.LocalPlayer.PlayerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 500, 0, 650)
mainFrame.Position = UDim2.new(0.2, 0, 0.05, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 2
mainFrame.BorderColor3 = Color3.fromRGB(0, 200, 255)
mainFrame.Visible = false
mainFrame.Parent = gui

-- Заголовок
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(0, 150, 200)
titleBar.BackgroundTransparency = 0.6
titleBar.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0.6, 0, 1, 0)
title.Text = "Trident ULTIMATE [Right Shift]"
title.TextColor3 = Color3.fromRGB(255,255,255)
title.BackgroundTransparency = 1
title.Parent = titleBar

-- Кнопки масштаба
local function AddScaleButton(text, x, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.08, 0, 1, 0)
    btn.Position = UDim2.new(x, 0, 0, 0)
    btn.Text = text
    btn.BackgroundColor3 = Color3.fromRGB(0,100,150)
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Parent = titleBar
    btn.MouseButton1Click:Connect(callback)
end

AddScaleButton("[-]", 0.8, function()
    MenuScale = math.max(MenuMinScale, MenuScale - 0.1)
    mainFrame.Size = UDim2.new(0, 500 * MenuScale, 0, 650 * MenuScale)
end)

AddScaleButton("[+]", 0.9, function()
    MenuScale = math.min(MenuMaxScale, MenuScale + 0.1)
    mainFrame.Size = UDim2.new(0, 500 * MenuScale, 0, 650 * MenuScale)
end)

-- Вкладки
local tabs = {"Combat", "Player", "Visual", "ESP", "Settings"}
local tabButtons = {}
local tabContents = {}

for i, name in ipairs(tabs) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.2, 0, 0, 35)
    btn.Position = UDim2.new((i-1)*0.2, 0, 0, 40)
    btn.Text = name
    btn.BackgroundColor3 = Color3.fromRGB(30,30,35)
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Parent = mainFrame
    tabButtons[i] = btn
    
    local content = Instance.new("ScrollingFrame")
    content.Size = UDim2.new(1, 0, 1, -75)
    content.Position = UDim2.new(0, 0, 0, 75)
    content.BackgroundTransparency = 1
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.ScrollBarThickness = 8
    content.Parent = mainFrame
    tabContents[i] = content
    
    btn.MouseButton1Click:Connect(function()
        for _, c in ipairs(tabContents) do c.Visible = false end
        content.Visible = true
        for _, b in ipairs(tabButtons) do b.BackgroundColor3 = Color3.fromRGB(30,30,35) end
        btn.BackgroundColor3 = Color3.fromRGB(0,150,200)
    end)
end
tabContents[1].Visible = true
tabButtons[1].BackgroundColor3 = Color3.fromRGB(0,150,200)

-- Функции создания элементов
local function AddToggle(text, parent, callback, defaultValue)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 30)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.85, 0, 1, 0)
    btn.Position = UDim2.new(0, 0, 0, 0)
    btn.Text = text .. " [ON]"
    btn.BackgroundColor3 = Color3.fromRGB(30,30,35)
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Parent = frame
    
    local state = true
    if defaultValue ~= nil then state = defaultValue end
    
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = text .. " [" .. (state and "ON" or "OFF") .. "]"
        if callback then callback(state) end
    end)
    
    return {btn = btn, getState = function() return state end}
end

local function AddSlider(text, parent, min, max, defaultValue, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 40)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.5, 0, 0.5, 0)
    label.Text = text .. ": " .. tostring(defaultValue)
    label.TextColor3 = Color3.fromRGB(255,255,255)
    label.BackgroundTransparency = 1
    label.Parent = frame
    
    local slider = Instance.new("TextBox")
    slider.Size = UDim2.new(0.4, 0, 0.5, 0)
    slider.Position = UDim2.new(0.5, 0, 0, 0)
    slider.Text = tostring(defaultValue)
    slider.BackgroundColor3 = Color3.fromRGB(30,30,35)
    slider.TextColor3 = Color3.fromRGB(255,255,255)
    slider.Parent = frame
    
    local val = defaultValue
    slider.FocusLost:Connect(function()
        local newVal = tonumber(slider.Text)
        if newVal then
            val = math.clamp(newVal, min, max)
            slider.Text = tostring(val)
            label.Text = text .. ": " .. tostring(val)
            if callback then callback(val) end
        else
            slider.Text = tostring(val)
        end
    end)
    
    return {getVal = function() return val end}
end

local function AddBindButton(text, parent, action, currentKey)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -10, 0, 30)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.Text = text .. ": " .. currentKey
    btn.BackgroundColor3 = Color3.fromRGB(30,30,35)
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Parent = frame
    
    local waiting = false
    btn.MouseButton1Click:Connect(function()
        waiting = true
        btn.Text = text .. ": нажми клавишу..."
        local conn
        conn = Core.UserInput.InputBegan:Connect(function(input)
            if not waiting then return end
            if input.KeyCode ~= Enum.KeyCode.Unknown then
                local keyName = input.KeyCode.Name
                if keyName ~= "RightShift" then -- не даём менять шифт
                    waiting = false
                    Keybinds[action] = keyName
                    btn.Text = text .. ": " .. keyName
                    SaveSettings()
                    conn:Disconnect()
                end
            end
        end)
    end)
end

-- ============================================================
--  ВКЛАДКА COMBAT
-- ============================================================
local combatTab = tabContents[1]

AddToggle("Aimbot", combatTab, function(state) Settings.Aimbot.Enabled = state end, Settings.Aimbot.Enabled)
AddToggle("Silent Aim", combatTab, function(state) Settings.SilentAim.Enabled = state end, Settings.SilentAim.Enabled)
AddToggle("No Recoil", combatTab, function(state) Settings.NoRecoil.Enabled = state end, Settings.NoRecoil.Enabled)
AddToggle("Kill Aura", combatTab, function(state) Settings.KillAura.Enabled = state end, Settings.KillAura.Enabled)
AddToggle("Anti-Stun", combatTab, function(state) Settings.AntiStun.Enabled = state end, Settings.AntiStun.Enabled)
AddToggle("Увеличение хитбокса головы", combatTab, function(state) Settings.HeadSize.Enabled = state end, Settings.HeadSize.Enabled)
AddToggle("Звук попадания в голову", combatTab, function(state) Settings.HeadshotSound.Enabled = state end, Settings.HeadshotSound.Enabled)

AddSlider("Радиус Kill Aura", combatTab, 10, 100, Settings.KillAura.Radius, function(val) Settings.KillAura.Radius = val end)
AddSlider("Урон Kill Aura", combatTab, 1, 50, Settings.KillAura.Damage, function(val) Settings.KillAura.Damage = val end)
AddSlider("Размер хитбокса головы", combatTab, 1, 3, Settings.HeadSize.Scale, function(val) Settings.HeadSize.Scale = val end)
AddSlider("Громкость звука попадания", combatTab, 0.1, 1, Settings.HeadshotSound.Volume, function(val) Settings.HeadshotSound.Volume = val end)

AddBindButton("Бинд Fly", combatTab, "Fly", Keybinds.Fly)
AddBindButton("Бинд Speed", combatTab, "Speed", Keybinds.Speed)
AddBindButton("Бинд Kill Aura", combatTab, "KillAura", Keybinds.KillAura)
AddBindButton("Бинд Aimbot", combatTab, "Aimbot", Keybinds.Aimbot)

-- ============================================================
--  ВКЛАДКА PLAYER
-- ============================================================
local playerTab = tabContents[2]

AddToggle("Fly", playerTab, function(state) Settings.Fly.Enabled = state; if state then ToggleFly() end end, Settings.Fly.Enabled)
AddToggle("SpeedHack", playerTab, function(state) Settings.Speed.Enabled = state end, Settings.Speed.Enabled)
AddToggle("Car Noclip", playerTab, function(state) Settings.CarNoclip.Enabled = state end, Settings.CarNoclip.Enabled)
AddToggle("Spider (Wallhack)", playerTab, function(state) Settings.Spider.Enabled = state end, Settings.Spider.Enabled)
AddToggle("Panic Mode", playerTab, function(state) Settings.PanicMode.Enabled = state end, Settings.PanicMode.Enabled)

AddSlider("Скорость Fly", playerTab, 20, 200, Settings.Fly.Speed, function(val) Settings.Fly.Speed = val end)
AddSlider("Множитель скорости", playerTab, 1, 10, Settings.Speed.Multiplier, function(val) Settings.Speed.Multiplier = val end)
AddSlider("Скорость Car Noclip", playerTab, 30, 200, Settings.CarNoclip.Speed, function(val) Settings.CarNoclip.Speed = val end)
AddSlider("Скорость Spider", playerTab, 10, 100, Settings.Spider.Speed, function(val) Settings.Spider.Speed = val end)
AddSlider("FOV (поле зрения)", playerTab, 40, 120, Settings.Aimbot.FOV, function(val) Settings.Aimbot.FOV = val end)

AddBindButton("Бинд Car Noclip", playerTab, "CarNoclip", Keybinds.CarNoclip)
AddBindButton("Бинд Spider", playerTab, "Spider", Keybinds.Spider)
AddBindButton("Бинд Panic Mode", playerTab, "Panic", Keybinds.Panic)

-- ============================================================
--  ВКЛАДКА VISUAL
-- ============================================================
local visualTab = tabContents[3]

AddToggle("XRay", visualTab, function(state) Settings.XRay.Enabled = state end, Settings.XRay.Enabled)
AddToggle("FullBright", visualTab, function(state) Settings.FullBright.Enabled = state end, Settings.FullBright.Enabled)
AddToggle("NoGrass", visualTab, function(state) Settings.NoGrass.Enabled = state end, Settings.NoGrass.Enabled)
AddToggle("RGB Декор", visualTab, function(state) Settings.RGBDecor.Enabled = state end, Settings.RGBDecor.Enabled)
AddToggle("Inventory Checker", visualTab, function(state) Settings.InventoryChecker.Enabled = state; CreateInventoryChecker() end, Settings.InventoryChecker.Enabled)
AddToggle("Watermark", visualTab, function(state) Settings.Watermark.Enabled = state end, Settings.Watermark.Enabled)

AddSlider("Скорость RGB", visualTab, 0.1, 5, Settings.RGBDecor.Speed, function(val) Settings.RGBDecor.Speed = val end)
AddSlider("Масштаб Inventory Checker", visualTab, 0.5, 1.5, Settings.InventoryChecker.Scale, function(val) Settings.InventoryChecker.Scale = val end)

-- ============================================================
--  ВКЛАДКА ESP
-- ============================================================
local espTab = tabContents[4]

AddToggle("ESP Players", espTab, function(state) Settings.ESP.Players = state end, Settings.ESP.Players)
AddToggle("Item ESP", espTab, function(state) Settings.ItemESP.Enabled = state end, Settings.ItemESP.Enabled)
AddToggle("Tracers", espTab, function(state) Settings.Tracers.Enabled = state end, Settings.Tracers.Enabled)
AddToggle("Skeleton ESP", espTab, function(state) Settings.SkeletonESP.Enabled = state end, Settings.SkeletonESP.Enabled)
AddToggle("Sound ESP", espTab, function(state) Settings.SoundESP.Enabled = state end, Settings.SoundESP.Enabled)
AddToggle("ESP Containers", espTab, function(state) Settings.ESP.Containers = state end, Settings.ESP.Containers)
AddToggle("ESP Corpses", espTab, function(state) Settings.ESP.Corpses = state end, Settings.ESP.Corpses)

AddSlider("Дистанция ESP", espTab, 50, 500, Settings.ESP.Distance, function(val) Settings.ESP.Distance = val end)
AddSlider("Дистанция Item ESP", espTab, 50, 300, Settings.ItemESP.Distance, function(val) Settings.ItemESP.Distance = val end)
AddSlider("Радиус Sound ESP", espTab, 30, 200, Settings.SoundESP.Radius, function(val) Settings.SoundESP.Radius = val end)

-- ============================================================
--  ВКЛАДКА SETTINGS
-- ============================================================
local settingsTab = tabContents[5]

local saveBtn = Instance.new("TextButton")
saveBtn.Size = UDim2.new(0.9, 0, 0, 40)
saveBtn.Position = UDim2.new(0.05, 0, 0.05, 0)
saveBtn.Text = "Сохранить настройки"
saveBtn.BackgroundColor3 = Color3.fromRGB(0,150,0)
saveBtn.TextColor3 = Color3.fromRGB(255,255,255)
saveBtn.Parent = settingsTab
saveBtn.MouseButton1Click:Connect(SaveSettings)

local loadBtn = Instance.new("TextButton")
loadBtn.Size = UDim2.new(0.9, 0, 0, 40)
loadBtn.Position = UDim2.new(0.05, 0, 0.2, 0)
loadBtn.Text = "Загрузить настройки"
loadBtn.BackgroundColor3 = Color3.fromRGB(0,100,200)
loadBtn.TextColor3 = Color3.fromRGB(255,255,255)
loadBtn.Parent = settingsTab
loadBtn.MouseButton1Click:Connect(LoadSettings)

-- Зум кнопками
local zoomLabel = Instance.new("TextLabel")
zoomLabel.Size = UDim2.new(0.6, 0, 0, 30)
zoomLabel.Position = UDim2.new(0.05, 0, 0.35, 0)
zoomLabel.Text = "Zoom: " .. tostring(Settings.Zoom.Level)
zoomLabel.TextColor3 = Color3.fromRGB(200,200,255)
zoomLabel.BackgroundColor3 = Color3.fromRGB(30,30,35)
zoomLabel.Parent = settingsTab

local zoomMinus = Instance.new("TextButton")
zoomMinus.Size = UDim2.new(0.15, 0, 0, 30)
zoomMinus.Position = UDim2.new(0.7, 0, 0.35, 0)
zoomMinus.Text = "-"
zoomMinus.BackgroundColor3 = Color3.fromRGB(100,100,150)
zoomMinus.TextColor3 = Color3.fromRGB(255,255,255)
zoomMinus.Parent = settingsTab
zoomMinus.MouseButton1Click:Connect(function()
    local newLevel = math.max(Settings.Zoom.Min, Settings.Zoom.Level - Settings.Zoom.Step)
    Settings.Zoom.Level = newLevel
    Core.Camera.FieldOfView = 70 / newLevel
    zoomLabel.Text = "Zoom: " .. tostring(newLevel)
end)

local zoomPlus = Instance.new("TextButton")
zoomPlus.Size = UDim2.new(0.15, 0, 0, 30)
zoomPlus.Position = UDim2.new(0.85, 0, 0.35, 0)
zoomPlus.Text = "+"
zoomPlus.BackgroundColor3 = Color3.fromRGB(100,100,150)
zoomPlus.TextColor3 = Color3.fromRGB(255,255,255)
zoomPlus.Parent = settingsTab
zoomPlus.MouseButton1Click:Connect(function()
    local newLevel = math.min(Settings.Zoom.Max, Settings.Zoom.Level + Settings.Zoom.Step)
    Settings.Zoom.Level = newLevel
    Core.Camera.FieldOfView = 70 / newLevel
    zoomLabel.Text = "Zoom: " .. tostring(newLevel)
end)

-- ============================================================
--  ПЕРЕТАСКИВАНИЕ
-- ============================================================
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        Dragging = true
        DragStart = input.Position
        DragOffset = mainFrame.Position
    end
end)

Core.UserInput.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        Dragging = false
    end
end)

Core.UserInput.InputChanged:Connect(function(input)
    if Dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - DragStart
        mainFrame.Position = UDim2.new(DragOffset.X.Scale, DragOffset.X.Offset + delta.X, DragOffset.Y.Scale, DragOffset.Y.Offset + delta.Y)
    end
end)

-- ============================================================
--  ОТКРЫТИЕ МЕНЮ ПО ПРАВОМУ SHIFT
-- ============================================================
Core.UserInput.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.RightShift then   -- <--- ИЗМЕНЕНО
        MenuOpen = not MenuOpen
        mainFrame.Visible = MenuOpen
    end
end)

-- ============================================================
--  ФУНКЦИОНАЛ (сокращённо, чтобы не раздувать)
-- ============================================================

-- 1. PANIC MODE
local function PanicMode()
    Settings.Aimbot.Enabled = false
    Settings.SilentAim.Enabled = false
    Settings.NoRecoil.Enabled = false
    Settings.ESP.Enabled = false
    Settings.ItemESP.Enabled = false
    Settings.Tracers.Enabled = false
    Settings.SkeletonESP.Enabled = false
    Settings.SoundESP.Enabled = false
    Settings.Fly.Enabled = false
    Settings.Speed.Enabled = false
    Settings.CarNoclip.Enabled = false
    Settings.Spider.Enabled = false
    Settings.KillAura.Enabled = false
    Settings.XRay.Enabled = false
    Settings.FullBright.Enabled = false
    Settings.NoGrass.Enabled = false
    Settings.RGBDecor.Enabled = false
    Settings.HeadSize.Enabled = false
    Settings.InventoryChecker.Enabled = false
    if flyBV then flyBV:Destroy() end
    if carBV then carBV:Destroy() end
    print("[PANIC MODE] Все читы отключены")
end

-- 2. WATERMARK
local function CreateWatermark()
    if not Settings.Watermark.Enabled then return end
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 200, 0, 30)
    frame.Position = UDim2.new(0.01, 0, 0.01, 0)
    frame.BackgroundColor3 = Color3.fromRGB(0,0,0)
    frame.BackgroundTransparency = 0.5
    frame.Parent = Core.LocalPlayer.PlayerGui
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.Text = "FPS: 0 | Ping: 0 | Players: 0"
    label.TextColor3 = Color3.fromRGB(0,255,0)
    label.BackgroundTransparency = 1
    label.Parent = frame
    
    local fps = 0
    local ping = 0
    local players = 0
    
    Core.RunService.RenderStepped:Connect(function()
        if not Settings.Watermark.Enabled then frame:Destroy() return end
        fps = math.floor(1 / Core.RunService.RenderStepped:Wait())
        ping = math.floor(Core.LocalPlayer:GetNetworkPing() * 1000)
        players = #Core.Players:GetPlayers()
        label.Text = string.format("FPS: %d | Ping: %dms | Players: %d", fps, ping, players)
    end)
end
CreateWatermark()

-- 3. ITEM ESP
local function CreateItemESP()
    if not Settings.ItemESP.Enabled then return end
    for _, v in pairs(Core.Workspace:GetDescendants()) do
        if v:IsA("BasePart") and v.Parent and v.Parent:IsA("Tool") then
            local dist = (v.Position - Core.Camera.CFrame.Position).Magnitude
            if dist < Settings.ItemESP.Distance then
                local billboard = Instance.new("BillboardGui")
                billboard.Size = UDim2.new(0, 150, 0, 30)
                billboard.StudsOffset = Vector3.new(0, 2, 0)
                billboard.AlwaysOnTop = true
                billboard.Parent = v
                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.TextColor3 = Color3.fromRGB(255,200,0)
                label.TextStrokeTransparency = 0.5
                label.Text = v.Parent.Name
                label.Parent = billboard
            end
        end
    end
end
Core.Workspace.DescendantAdded:Connect(function(desc)
    if Settings.ItemESP.Enabled and desc:IsA("BasePart") and desc.Parent and desc.Parent:IsA("Tool") then
        task.wait(0.1)
        CreateItemESP()
    end
end)

-- 4. TRACERS
local function DrawTracers()
    if not Settings.Tracers.Enabled then return end
    for _, plr in pairs(Core.Players:GetPlayers()) do
        if plr == Core.LocalPlayer then continue end
        if not plr.Character or not plr.Character.PrimaryPart then continue end
        local pos, onScreen = Core.Camera:WorldToScreenPoint(plr.Character.PrimaryPart.Position)
        if not onScreen then continue end
        local line = Drawing.new("Line")
        line.Visible = true
        line.Thickness = 1.5
        line.Color = Settings.Tracers.Color
        line.Transparency = 0.5
        line.Start = Vector2.new(Core.Camera.ViewportSize.X / 2, Core.Camera.ViewportSize.Y)
        line.End = Vector2.new(pos.X, pos.Y)
        Core.RunService.RenderStepped:Connect(function()
            if not Settings.Tracers.Enabled then line:Destroy() return end
            if not plr.Character or not plr.Character.PrimaryPart then line:Destroy() return end
            local newPos = Core.Camera:WorldToScreenPoint(plr.Character.PrimaryPart.Position)
            line.End = Vector2.new(newPos.X, newPos.Y)
        end)
    end
end
Core.Players.PlayerAdded:Connect(DrawTracers)

-- 5. SKELETON ESP
local function DrawSkeleton(player)
    if not Settings.SkeletonESP.Enabled or not player.Character then return end
    local joints = {
        {"Head", "UpperTorso"},
        {"UpperTorso", "LowerTorso"},
        {"UpperTorso", "LeftUpperArm"},
        {"LeftUpperArm", "LeftLowerArm"},
        {"UpperTorso", "RightUpperArm"},
        {"RightUpperArm", "RightLowerArm"},
        {"LowerTorso", "LeftUpperLeg"},
        {"LeftUpperLeg", "LeftLowerLeg"},
        {"LowerTorso", "RightUpperLeg"},
        {"RightUpperLeg", "RightLowerLeg"}
    }
    for _, joint in pairs(joints) do
        local part1 = player.Character:FindFirstChild(joint[1])
        local part2 = player.Character:FindFirstChild(joint[2])
        if part1 and part2 then
            local line = Drawing.new("Line")
            line.Visible = true
            line.Thickness = 1.5
            line.Color = Settings.SkeletonESP.Color
            line.Transparency = 0.4
            Core.RunService.RenderStepped:Connect(function()
                if not Settings.SkeletonESP.Enabled or not part1 or not part2 then line:Destroy() return end
                local pos1 = Core.Camera:WorldToScreenPoint(part1.Position)
                local pos2 = Core.Camera:WorldToScreenPoint(part2.Position)
                if pos1 and pos2 then
                    line.Start = Vector2.new(pos1.X, pos1.Y)
                    line.End = Vector2.new(pos2.X, pos2.Y)
                end
            end)
        end
    end
end
Core.Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        DrawSkeleton(plr)
    end)
end)

-- 6. SOUND ESP
local soundRadar = Instance.new("Frame")
soundRadar.Size = UDim2.new(0, 200, 0, 200)
soundRadar.Position = UDim2.new(0.85, 0, 0.5, 0)
soundRadar.BackgroundColor3 = Color3.fromRGB(0,0,0)
soundRadar.BackgroundTransparency = 0.6
soundRadar.Parent = Core.LocalPlayer.PlayerGui

local function UpdateSoundESP()
    if not Settings.SoundESP.Enabled then soundRadar.Visible = false return end
    soundRadar.Visible = true
    for _, v in pairs(Core.Workspace:GetDescendants()) do
        if v:IsA("Sound") and v.IsPlaying then
            local source = v.Parent and v.Parent.PrimaryPart
            if source then
                local dist = (source.Position - Core.Camera.CFrame.Position).Magnitude
                if dist < Settings.SoundESP.Radius then
                    local dot = Drawing.new("Circle")
                    dot.Visible = true
                    dot.Radius = math.max(5, 20 - dist / 10)
                    dot.Color = Color3.fromRGB(255,200,0)
                    dot.Transparency = 0.8
                    local pos = Core.Camera:WorldToScreenPoint(source.Position)
                    dot.Position = Vector2.new(pos.X, pos.Y)
                    task.wait(0.5)
                    dot:Destroy()
                end
            end
        end
    end
end
Core.RunService.RenderStepped:Connect(UpdateSoundESP)

-- 7. XRAY
local function ApplyXRay()
    for _, v in pairs(Core.Workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            v.LocalTransparencyModifier = Settings.XRay.Enabled and 0.2 or 0
        end
    end
end
ApplyXRay()
Core.Workspace.DescendantAdded:Connect(ApplyXRay)

-- 8. FULLBRIGHT + NOGRASS
local function ApplyVisuals()
    if Settings.FullBright.Enabled then
        Core.Lighting.Brightness = 2
        Core.Lighting.ClockTime = 12
        Core.Lighting.FogEnd = 1000
        Core.Lighting.GlobalShadows = false
        Core.Lighting.Ambient = Color3.fromRGB(255,255,255)
    else
        Core.Lighting.Brightness = 1
        Core.Lighting.Ambient = Color3.fromRGB(127,127,127)
    end
    if Settings.NoGrass.Enabled then
        for _, v in pairs(Core.Workspace:GetDescendants()) do
            if v:IsA("BasePart") and v.Material == Enum.Material.Grass then
                v.Material = Enum.Material.Plastic
            end
        end
    end
end
ApplyVisuals()

-- 9. INVENTORY CHECKER
local invCheckerFrame = nil
local function CreateInventoryChecker()
    if invCheckerFrame then invCheckerFrame:Destroy() end
    if not Settings.InventoryChecker.Enabled then return end
    invCheckerFrame = Instance.new("Frame")
    invCheckerFrame.Size = UDim2.new(0, 300 * Settings.InventoryChecker.Scale, 0, 300 * Settings.InventoryChecker.Scale)
    invCheckerFrame.Position = UDim2.new(0.7, 0, 0.05, 0)
    invCheckerFrame.BackgroundColor3 = Color3.fromRGB(10,10,15)
    invCheckerFrame.BackgroundTransparency = 0.3
    invCheckerFrame.BorderSizePixel = 1
    invCheckerFrame.BorderColor3 = Color3.fromRGB(0,200,255)
    invCheckerFrame.Parent = Core.LocalPlayer.PlayerGui
    
    local titleInv = Instance.new("TextLabel")
    titleInv.Size = UDim2.new(1, 0, 0, 30)
    titleInv.Text = "Inventory Checker"
    titleInv.TextColor3 = Color3.fromRGB(255,255,255)
    titleInv.BackgroundColor3 = Color3.fromRGB(0,150,200)
    titleInv.BackgroundTransparency = 0.5
    titleInv.Parent = invCheckerFrame
    
    local content = Instance.new("ScrollingFrame")
    content.Size = UDim2.new(1, 0, 1, -30)
    content.Position = UDim2.new(0, 0, 0, 30)
    content.BackgroundTransparency = 1
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.ScrollBarThickness = 6
    content.Parent = invCheckerFrame
    
    task.spawn(function()
        while Settings.InventoryChecker.Enabled do
            for _, child in ipairs(content:GetChildren()) do child:Destroy() end
            local y = 0
            for _, plr in pairs(Core.Players:GetPlayers()) do
                if plr == Core.LocalPlayer then continue end
                if not plr.Character then continue end
                local char = plr.Character
                local info = {}
                local armor = char:FindFirstChild("Armor")
                if armor then info["Броня"] = armor.Name or "Броня" end
                local tool = char:FindFirstChildOfClass("Tool")
                if tool then info["Оружие"] = tool.Name end
                local helmet = char:FindFirstChild("Helmet")
                if helmet then info["Шлем"] = helmet.Name end
                if next(info) then
                    local playerLabel = Instance.new("TextLabel")
                    playerLabel.Size = UDim2.new(1, 0, 0, 20)
                    playerLabel.Position = UDim2.new(0, 0, 0, y)
                    playerLabel.Text = plr.Name .. ": " .. table.concat(info, " | ")
                    playerLabel.TextColor3 = Color3.fromRGB(200,200,255)
                    playerLabel.TextXAlignment = Enum.TextXAlignment.Left
                    playerLabel.BackgroundTransparency = 1
                    playerLabel.Parent = content
                    y = y + 22
                end
            end
            content.CanvasSize = UDim2.new(0, 0, 0, y)
            task.wait(2)
        end
    end)
end
CreateInventoryChecker()
Core.Players.PlayerAdded:Connect(CreateInventoryChecker)

-- 10. Увеличение хитбокса головы
local function ApplyHeadSize()
    for _, plr in pairs(Core.Players:GetPlayers()) do
        if plr.Character then
            local head = plr.Character:FindFirstChild("Head")
            if head then
                head.Size = Settings.HeadSize.Enabled and Vector3.new(2, 2, 2) * Settings.HeadSize.Scale or Vector3.new(2, 2, 2)
            end
        end
    end
end
Core.Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(ApplyHeadSize)
end)

-- 11. RGB Декор
local function RGBLoop()
    if not Settings.RGBDecor.Enabled then return end
    local hue = tick() * Settings.RGBDecor.Speed % 1
    local color = Color3.fromHSV(hue, 1, 1)
    for _, plr in pairs(Core.Players:GetPlayers()) do
        if plr.Character then
            local head = plr.Character:FindFirstChild("Head")
            if head then
                head.Color = color
            end
        end
    end
end
Core.RunService.RenderStepped:Connect(RGBLoop)

-- 12. Aimbot
local function GetClosestTarget()
    local closest, dist = nil, math.huge
    for _, plr in pairs(Core.Players:GetPlayers()) do
        if plr == Core.LocalPlayer then continue end
        if not plr.Character then continue end
        local head = plr.Character:FindFirstChild("Head")
        if not head then continue end
        local screenPos, vis = Core.Camera:WorldToScreenPoint(head.Position)
        if not vis then continue end
        local d = (Core.Mouse.X - screenPos.X)^2 + (Core.Mouse.Y - screenPos.Y)^2
        if d < dist and d < Settings.Aimbot.FOV^2 then
            dist = d
            closest = head
        end
    end
    return closest
end

Core.RunService.RenderStepped:Connect(function()
    if not Settings.Aimbot.Enabled then return end
    local target = GetClosestTarget()
    if not target then return end
    local sp = Core.Camera:WorldToScreenPoint(target.Position)
    if not sp then return end
    local dx = sp.X - Core.Camera.ViewportSize.X / 2
    Core.Camera.CFrame = Core.Camera.CFrame * CFrame.Angles(0, -dx * 0.005 * Settings.Aimbot.Smooth, 0)
end)

-- 13. Silent Aim
local oldPivot = hookfunction(Instance.new("Part").GetPivot, function(self)
    if Settings.SilentAim.Enabled and self and self:IsA("BasePart") and self.Name == "Head" then
        local target = GetClosestTarget()
        if target then
            local dir = (target.Position - Core.Camera.CFrame.Position).Unit
            return CFrame.lookAt(Core.Camera.CFrame.Position, Core.Camera.CFrame.Position + dir * 100)
        end
    end
    return oldPivot(self)
end)

-- 14. No Recoil
local oldRecoil = hookfunction(Core.Camera.CFrame, function(self)
    if Settings.NoRecoil.Enabled then
        return self
    end
    return oldRecoil(self)
end)

-- 15. SpeedHack
local function SetupSpeedHack()
    local char = Core.LocalPlayer.Character
    if not char then return end
    local humanoid = char:FindFirstChild("Humanoid")
    if not humanoid then return end
    local oldMoveTo = hookfunction(humanoid.MoveTo, function(...)
        local args = {...}
        if Settings.Speed.Enabled then
            args[2] = args[2] * Settings.Speed.Multiplier
        end
        return oldMoveTo(unpack(args))
    end)
end
task.wait(0.5)
SetupSpeedHack()

-- 16. Fly
local flyBV = nil
function ToggleFly()
    Settings.Fly.Enabled = not Settings.Fly.Enabled
    local char = Core.LocalPlayer.Character
    if not char then return end
    local root = char.PrimaryPart
    if not root then return end
    if Settings.Fly.Enabled then
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1,1,1) * 9e9
        flyBV.Parent = root
    else
        if flyBV then flyBV:Destroy() end
    end
end

Core.RunService.Heartbeat:Connect(function()
    if Settings.Fly.Enabled and flyBV and flyBV.Parent then
        local v = Vector3.new(0,0,0)
        if Core.UserInput:IsKeyDown(Enum.KeyCode.W) then v = v + Core.Camera.CFrame.LookVector * Settings.Fly.Speed end
        if Core.UserInput:IsKeyDown(Enum.KeyCode.S) then v = v - Core.Camera.CFrame.LookVector * Settings.Fly.Speed end
        if Core.UserInput:IsKeyDown(Enum.KeyCode.A) then v = v - Core.Camera.CFrame.RightVector * Settings.Fly.Speed end
        if Core.UserInput:IsKeyDown(Enum.KeyCode.D) then v = v + Core.Camera.CFrame.RightVector * Settings.Fly.Speed end
        if Core.UserInput:IsKeyDown(Enum.KeyCode.Space) then v = v + Vector3.new(0, Settings.Fly.Speed, 0) end
        if Core.UserInput:IsKeyDown(Enum.KeyCode.LeftShift) then v = v - Vector3.new(0, Settings.Fly.Speed, 0) end
        flyBV.Velocity = v
    end
end)

-- 17. Car Noclip
local carBV = nil
local carEnabled = false
function ToggleCarNoclip()
    Settings.CarNoclip.Enabled = not Settings.CarNoclip.Enabled
    local char = Core.LocalPlayer.Character
    if not char then return end
    local seat = char:FindFirstChild("Seat")
    if not seat then return end
    local root = seat.Parent and seat.Parent.PrimaryPart
    if not root then return end
    if Settings.CarNoclip.Enabled then
        carBV = Instance.new("BodyVelocity")
        carBV.MaxForce = Vector3.new(1,1,1) * 9e9
        carBV.Parent = root
    else
        if carBV then carBV:Destroy() end
    end
end

Core.RunService.Heartbeat:Connect(function()
    if not Settings.CarNoclip.Enabled or not carBV then return end
    local v = Vector3.new(0,0,0)
    if Core.UserInput:IsKeyDown(Enum.KeyCode.W) then v = v + Core.Camera.CFrame.LookVector * Settings.CarNoclip.Speed end
    if Core.UserInput:IsKeyDown(Enum.KeyCode.S) then v = v - Core.Camera.CFrame.LookVector * Settings.CarNoclip.Speed end
    if Core.UserInput:IsKeyDown(Enum.KeyCode.A) then v = v - Core.Camera.CFrame.RightVector * Settings.CarNoclip.Speed end
    if Core.UserInput:IsKeyDown(Enum.KeyCode.D) then v = v + Core.Camera.CFrame.RightVector * Settings.CarNoclip.Speed end
    if Core.UserInput:IsKeyDown(Enum.KeyCode.Space) then v = v + Vector3.new(0, Settings.CarNoclip.Speed, 0) end
    if Core.UserInput:IsKeyDown(Enum.KeyCode.LeftShift) then v = v - Vector3.new(0, Settings.CarNoclip.Speed, 0) end
    carBV.Velocity = v
end)

-- 18. Spider (Wallhack) — упрощённо: бег по стенам
local function SpiderLoop()
    if not Settings.Spider.Enabled then return end
    local char = Core.LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    local root = char.PrimaryPart
    local ray = Ray.new(root.Position, Vector3.new(0, -5, 0))
    local hit, pos = workspace:FindPartOnRay(ray, char)
    if hit then
        root.CFrame = CFrame.new(root.Position, root.Position + Vector3.new(0, -1, 0)) * CFrame.Angles(0,0,0)
        root.Velocity = Vector3.new(0, -Settings.Spider.Speed, 0)
    end
end
Core.RunService.Heartbeat:Connect(SpiderLoop)

-- 19. Kill Aura
local function KillAuraLoop()
    if not Settings.KillAura.Enabled then return end
    local char = Core.LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    for _, plr in pairs(Core.Players:GetPlayers()) do
        if plr == Core.LocalPlayer then continue end
        if not plr.Character or not plr.Character.PrimaryPart then continue end
        local dist = (char.PrimaryPart.Position - plr.Character.PrimaryPart.Position).Magnitude
        if dist < Settings.KillAura.Radius then
            local humanoid = plr.Character:FindFirstChild("Humanoid")
            if humanoid then
                humanoid.Health = humanoid.Health - Settings.KillAura.Damage
            end
        end
    end
end
Core.RunService.Stepped:Connect(KillAuraLoop)

-- 20. Anti-Stun
local function AntiStunLoop()
    if not Settings.AntiStun.Enabled then return end
    local char = Core.LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChild("Humanoid")
    if hum then
        hum.PlatformStand = false
        hum.Sit = false
    end
end
Core.RunService.Heartbeat:Connect(AntiStunLoop)

-- 21. Хоткеи (с учётом Panic)
Core.UserInput.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode[Keybinds.Fly] then ToggleFly() end
    if input.KeyCode == Enum.KeyCode[Keybinds.Speed] then Settings.Speed.Enabled = not Settings.Speed.Enabled end
    if input.KeyCode == Enum.KeyCode[Keybinds.KillAura] then Settings.KillAura.Enabled = not Settings.KillAura.Enabled end
    if input.KeyCode == Enum.KeyCode[Keybinds.Aimbot] then Settings.Aimbot.Enabled = not Settings.Aimbot.Enabled end
    if input.KeyCode == Enum.KeyCode[Keybinds.ESP] then Settings.ESP.Enabled = not Settings.ESP.Enabled end
    if input.KeyCode == Enum.KeyCode[Keybinds.CarNoclip] then ToggleCarNoclip() end
    if input.KeyCode == Enum.KeyCode[Keybinds.Panic] then PanicMode() end
end)

print("Trident ULTIMATE v3 загружен. Меню по правому Shift.")
