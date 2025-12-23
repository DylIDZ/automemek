-- The Forge Auto Script (Refactored)
-- Services
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Configuration
local DISCORD_LINK = "discord.gg/X4H7phPu8P"
local NOTIFICATION_WIDTH = 300
local NOTIFICATION_HEIGHT = 300
local NOTIFICATION_TOP_POSITION = -100
local NOTIFICATION_DISPLAY_TIME = 4
local NOTIFICATION_MIN_INTERVAL = 300
local NOTIFICATION_MAX_INTERVAL = 600

-- Blacklisted UI names (anti-cheat detection)
local BLACKLISTED_NAMES = {
    "dex", "explorer", "remotespy", "simple spy", "simpleSpy",
    "rspy", "spy", "remote spy", "http spy", "logger"
}

-- ==========================================
-- ANTI-DETECTION FUNCTIONS
-- ==========================================

local function destroyBlacklistedGuis()
    for _, descendant in ipairs(CoreGui:GetDescendants()) do
        if descendant:IsA("ScreenGui") then
            local lowerName = descendant.Name:lower()
            for _, blacklisted in ipairs(BLACKLISTED_NAMES) do
                if lowerName:find(blacklisted) then
                    pcall(function()
                        descendant:Destroy()
                    end)
                    warn("Destroyed blacklisted GUI:", descendant.Name)
                end
            end
        end
    end
end

local function scanGarbageCollector()
    for _, item in ipairs(getgc(true)) do
        if typeof(item) == "function" then
            local info = debug.getinfo(item)
            if info and info.name then
                local lowerName = info.name:lower()
                if lowerName:find("spy") or lowerName:find("log") then
                    warn("Detected suspicious function:", info.name)
                end
            end
        end
    end
end

-- Start anti-detection loops
task.spawn(function()
    while task.wait(0.5) do
        pcall(destroyBlacklistedGuis)
    end
end)

task.spawn(function()
    while task.wait(2) do
        pcall(scanGarbageCollector)
    end
end)

-- ==========================================
-- NOTIFICATION SYSTEM
-- ==========================================

local NotificationGui = Instance.new("ScreenGui")
NotificationGui.Name = "SmoothNotificationGui"
NotificationGui.IgnoreGuiInset = true
NotificationGui.ResetOnSpawn = false
NotificationGui.Parent = PlayerGui

local NotificationButton = Instance.new("ImageButton")
NotificationButton.Size = UDim2.fromOffset(NOTIFICATION_WIDTH, NOTIFICATION_HEIGHT)
NotificationButton.Position = UDim2.new(0.5, -NOTIFICATION_WIDTH / 2, 0, -NOTIFICATION_HEIGHT)
NotificationButton.BackgroundTransparency = 1
NotificationButton.Image = "rbxassetid://75043830649907"
NotificationButton.AutoButtonColor = false
NotificationButton.Visible = false
NotificationButton.ZIndex = 100
NotificationButton.Parent = NotificationGui

local NotificationText = Instance.new("TextLabel")
NotificationText.AnchorPoint = Vector2.new(0.5, 0.5)
NotificationText.Position = UDim2.new(0.5, 0, 0.47, 0)
NotificationText.Size = UDim2.new(1, -60, 1, -80)
NotificationText.BackgroundTransparency = 1
NotificationText.TextWrapped = true
NotificationText.TextSize = 20
NotificationText.Font = Enum.Font.GothamBold
NotificationText.TextColor3 = Color3.new(1, 1, 1)
NotificationText.TextStrokeTransparency = 0.6
NotificationText.ZIndex = 101
NotificationText.Parent = NotificationButton

local NotificationSound = Instance.new("Sound")
NotificationSound.SoundId = "rbxassetid://9118823101"
NotificationSound.Volume = 0.7
NotificationSound.Parent = NotificationButton

local slideInTween = TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local slideOutTween = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
local isNotificationActive = false
local clickConnection = nil

local function showNotification(text, clickable)
    if isNotificationActive then return end
    
    isNotificationActive = true
    NotificationText.Text = text
    NotificationButton.Visible = true
    
    local targetPosition = UDim2.new(0.5, -NOTIFICATION_WIDTH / 2, 0, NOTIFICATION_TOP_POSITION)
    local hiddenPosition = UDim2.new(0.5, -NOTIFICATION_WIDTH / 2, 0, -NOTIFICATION_HEIGHT)
    
    NotificationSound:Play()
    TweenService:Create(NotificationButton, slideInTween, {Position = targetPosition}):Play()
    
    if clickConnection then
        clickConnection:Disconnect()
    end
    
    if clickable then
        clickConnection = NotificationButton.MouseButton1Click:Connect(function()
            setclipboard(DISCORD_LINK)
            NotificationText.Text = "✅ Discord link copied!"
        end)
    end
    
    task.delay(NOTIFICATION_DISPLAY_TIME, function()
        NotificationSound:Play()
        TweenService:Create(NotificationButton, slideOutTween, {Position = hiddenPosition}):Play()
        task.wait(0.5)
        NotificationButton.Visible = false
        isNotificationActive = false
    end)
end

-- Periodic Discord notification
task.spawn(function()
    while true do
        task.wait(math.random(NOTIFICATION_MIN_INTERVAL, NOTIFICATION_MAX_INTERVAL))
        showNotification("🎮 Join our Discord!\nClick this notification", true)
    end
end)

-- Global function for script loaded notification
function _G.ShowLoadedNotification()
    showNotification("Auto Forge Loaded Successfully!", false)
end

if _G.ShowLoadedNotification then
    task.delay(3, _G.ShowLoadedNotification)
end

task.wait(4)

-- ==========================================
-- FORGE HELPER FUNCTIONS
-- ==========================================

local function getKnitController()
    local success, knit = pcall(function()
        return require(ReplicatedStorage.Shared.Packages.Knit)
    end)
    if not success then return nil end
    
    local controllerSuccess, controller = pcall(function()
        return knit.GetController("UIController")
    end)
    
    return controllerSuccess and controller or nil
end

local function getForgeGui()
    local controller = getKnitController()
    if not controller then
        return PlayerGui:FindFirstChild("Forge")
    end
    return controller.PlayerGui and controller.PlayerGui:FindFirstChild("Forge")
end

local function getForgeController()
    local controllers = ReplicatedStorage:FindFirstChild("Controllers")
    if not controllers then return nil end
    return controllers:FindFirstChild("ForgeController")
end

local function hideMinigame(minigameName)
    local forgeGui = getForgeGui()
    if not forgeGui then return end
    
    local minigame = forgeGui:FindFirstChild(minigameName)
    if minigame then
        pcall(function()
            minigame.Visible = false
        end)
    end
end

-- ==========================================
-- MINIGAME SKIP HOOKS
-- ==========================================

local function hookMinigameStart()
    local forgeController = getForgeController()
    if not forgeController then return end
    
    for _, module in ipairs(forgeController:GetChildren()) do
        if module:IsA("ModuleScript") and not module:GetAttribute("WrappedByClientHelper") then
            local success, moduleTable = pcall(require, module)
            
            if success and type(moduleTable) == "table" and type(moduleTable.Start) == "function" then
                local originalStart = moduleTable.Start
                
                function moduleTable.Start(self, ...)
                    local helperGui = PlayerGui:FindFirstChild("ForgeClientHelperGUI")
                    
                    if helperGui and helperGui:GetAttribute("AutoForge") then
                        if module.Name == "MeltMinigame" or module.Name == "PourMinigame" then
                            hideMinigame(module.Name)
                            return 0
                        end
                    end
                    
                    return originalStart(self, ...)
                end
                
                module:SetAttribute("WrappedByClientHelper", true)
            end
        end
    end
end

local function hookHammerMinigame()
    local forgeController = getForgeController()
    if not forgeController then return end
    
    local hammerModule = forgeController:FindFirstChild("HammerMinigame")
    if not hammerModule or hammerModule:GetAttribute("LifetimeHooked") then return end
    
    local success, moduleTable = pcall(require, hammerModule)
    if not success or type(moduleTable) ~= "table" or type(moduleTable.CreateNote) ~= "function" then
        return
    end
    
    local originalCreateNote = moduleTable.CreateNote
    
    function moduleTable.CreateNote(...)
        local args = {...}
        local helperGui = PlayerGui:FindFirstChild("ForgeClientHelperGUI")
        
        if helperGui and helperGui:GetAttribute("AutoForge") then
            if args[2] and type(args[2]) == "table" and args[2].Lifetime then
                args[2].Lifetime = 0  -- Instant hit
            end
        end
        
        return originalCreateNote(table.unpack(args))
    end
    
    hammerModule:SetAttribute("LifetimeHooked", true)
end

-- ==========================================
-- AUTO FORGE AUTOMATION
-- ==========================================

local function autoForgeLoop()
    task.spawn(function()
        while true do
            local helperGui = PlayerGui:FindFirstChild("ForgeClientHelperGUI")
            
            if not (helperGui and helperGui:GetAttribute("AutoForge")) then
                task.wait(0.5)
            else
                local forgeGui = PlayerGui:FindFirstChild("Forge")
                local hammerMinigame = forgeGui and forgeGui:FindFirstChild("HammerMinigame")
                
                if hammerMinigame and hammerMinigame.Visible then
                    -- Click the mold
                    local mold = workspace:FindFirstChild("Debris") and workspace.Debris:FindFirstChild("Mold")
                    local clickDetector = mold and mold:FindFirstChildOfClass("ClickDetector")
                    
                    if clickDetector and typeof(fireclickdetector) == "function" then
                        for i = 1, 3 do
                            pcall(function()
                                fireclickdetector(clickDetector)
                            end)
                            task.wait(0.08)
                        end
                    end
                    
                    -- Invoke forge sequences
                    local forgeService = ReplicatedStorage.Shared.Packages.Knit.Services.ForgeService.RF.ChangeSequence
                    local serverTime = workspace:GetServerTimeNow()
                    
                    pcall(function()
                        forgeService:InvokeServer("Pour", {
                            ClientTime = serverTime,
                            InContact = true,
                        })
                    end)
                    
                    task.wait(0.15)
                    
                    pcall(function()
                        forgeService:InvokeServer("Hammer", {
                            ClientTime = serverTime + 4.02,
                        })
                    end)
                end
                
                task.wait(0.35)
            end
        end
    end)
end

-- ==========================================
-- GUI CREATION
-- ==========================================

local function createHelperGui()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "ForgeClientHelperGUI"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.DisplayOrder = 999
    ScreenGui.Parent = PlayerGui
    ScreenGui:SetAttribute("AutoForge", false)
    
    -- Background panel
    local Background = Instance.new("ImageLabel")
    Background.Name = "Bg"
    Background.Size = UDim2.fromOffset(300, 300)
    Background.Position = UDim2.new(0, 20, 0, 80)
    Background.Image = "rbxassetid://98327376677531"
    Background.ScaleType = Enum.ScaleType.Stretch
    Background.BackgroundTransparency = 1
    Background.ZIndex = 10
    Background.ClipsDescendants = true
    Background.Parent = ScreenGui
    
    local BackgroundCorner = Instance.new("UICorner")
    BackgroundCorner.CornerRadius = UDim.new(0, 12)
    BackgroundCorner.Parent = Background
    
    -- Minimize button
    local MinimizeButton = Instance.new("TextButton")
    MinimizeButton.Size = UDim2.fromOffset(50, 50)
    MinimizeButton.Position = UDim2.new(1, -181, 0, 83)
    MinimizeButton.Text = ""
    MinimizeButton.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    MinimizeButton.BackgroundTransparency = 1
    MinimizeButton.TextColor3 = Color3.new(1, 1, 1)
    MinimizeButton.ZIndex = Background.ZIndex + 5
    MinimizeButton.Parent = Background
    
    local MinimizeCorner = Instance.new("UICorner")
    MinimizeCorner.CornerRadius = UDim.new(1, 0)
    MinimizeCorner.Parent = MinimizeButton
    
    -- Minimized slider
    local MinimizedSlider = Instance.new("Frame")
    MinimizedSlider.Size = UDim2.fromOffset(6, 90)
    MinimizedSlider.Position = UDim2.new(0, 0, 0.5, -45)
    MinimizedSlider.BackgroundColor3 = Color3.fromRGB(140, 100, 255)
    MinimizedSlider.Visible = false
    MinimizedSlider.ZIndex = 999
    MinimizedSlider.Parent = ScreenGui
    
    local SliderCorner = Instance.new("UICorner")
    SliderCorner.CornerRadius = UDim.new(1, 0)
    SliderCorner.Parent = MinimizedSlider
    
    local isExpanded = true
    local SLIDE_DISTANCE = 80
    
    local function expand()
        isExpanded = true
        Background.Visible = true
        MinimizedSlider.Visible = false
    end
    
    local function minimize()
        isExpanded = false
        Background.Visible = false
        MinimizedSlider.Visible = true
        TweenService:Create(MinimizedSlider, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, 0, 0.5, -45)
        }):Play()
    end
    
    MinimizeButton.MouseButton1Click:Connect(minimize)
    
    -- Slider drag to expand
    local isDraggingSlider = false
    local sliderStartX = 0
    local sliderInputObject = nil
    
    MinimizedSlider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDraggingSlider = true
            sliderInputObject = input
            sliderStartX = input.Position.X
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if isDraggingSlider and input == sliderInputObject then
            local deltaX = input.Position.X - sliderStartX
            if deltaX > 0 then
                MinimizedSlider.Position = UDim2.new(0, math.clamp(deltaX, 0, SLIDE_DISTANCE), 0.5, -45)
                if deltaX >= SLIDE_DISTANCE then
                    isDraggingSlider = false
                    expand()
                end
            end
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if isDraggingSlider and input == sliderInputObject then
            isDraggingSlider = false
            MinimizedSlider.Position = UDim2.new(0, 0, 0.5, -45)
        end
    end)
    
    -- Drag bar
    local DragBar = Instance.new("Frame")
    DragBar.Name = "DragBar"
    DragBar.Size = UDim2.new(0.5, 0, 0, 13)
    DragBar.Position = UDim2.new(0, 70, 0, 240)
    DragBar.BackgroundColor3 = Color3.fromRGB(150, 100, 250)
    DragBar.BorderSizePixel = 0
    DragBar.ZIndex = 11
    DragBar.Active = true
    DragBar.BackgroundTransparency = 0.5
    DragBar.Parent = Background
    
    local DragBarCorner = Instance.new("UICorner")
    DragBarCorner.CornerRadius = UDim.new(0, 6)
    DragBarCorner.Parent = DragBar
    
    local DragLabel = Instance.new("TextLabel")
    DragLabel.Size = UDim2.new(1, 0, 1, 0)
    DragLabel.BackgroundTransparency = 1
    DragLabel.Text = "DRAG"
    DragLabel.TextColor3 = Color3.new(1, 1, 1)
    DragLabel.TextScaled = true
    DragLabel.Font = Enum.Font.GothamBold
    DragLabel.ZIndex = 12
    DragLabel.Parent = DragBar
    
    -- Toggle button
    local ToggleButton = Instance.new("ImageButton")
    ToggleButton.Size = UDim2.fromOffset(110, 110)
    ToggleButton.Position = UDim2.new(0.5, -55, 0.5, -20)
    ToggleButton.BackgroundTransparency = 1
    ToggleButton.Image = "rbxassetid://139242915173906"
    ToggleButton.ZIndex = 10
    ToggleButton.Parent = Background
    
    local isAutoForgeEnabled = false
    
    local function updateToggleButton()
        ToggleButton.Image = isAutoForgeEnabled and "rbxassetid://135510968849769" or "rbxassetid://139242915173906"
        ScreenGui:SetAttribute("AutoForge", isAutoForgeEnabled)
    end
    
    ToggleButton.MouseButton1Click:Connect(function()
        isAutoForgeEnabled = not isAutoForgeEnabled
        updateToggleButton()
    end)
    
    updateToggleButton()
    
    -- Dragging functionality
    local isDragging = false
    local dragStart = nil
    local startPos = nil
    
    local function clampPosition(position)
        local bgSize = Background.AbsoluteSize
        local viewportSize = workspace.CurrentCamera.ViewportSize
        return Vector2.new(
            math.clamp(position.X, 0, viewportSize.X - bgSize.X),
            math.clamp(position.Y, 0, viewportSize.Y - bgSize.Y)
        )
    end
    
    DragBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            dragStart = input.Position
            startPos = Background.Position
            
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    isDragging = false
                    local clampedPos = clampPosition(Vector2.new(Background.Position.X.Offset, Background.Position.Y.Offset))
                    TweenService:Create(Background, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
                        Position = UDim2.new(0, clampedPos.X, 0, clampedPos.Y)
                    }):Play()
                end
            end)
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            Background.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

createHelperGui()

-- ==========================================
-- MAIN EXECUTION
-- ==========================================

task.spawn(function()
    while true do
        hookMinigameStart()
        hookHammerMinigame()
        task.wait(1.5)
    end
end)

autoForgeLoop()

print("Auto Skip Melt & Pour & Craft Quality 100%")
