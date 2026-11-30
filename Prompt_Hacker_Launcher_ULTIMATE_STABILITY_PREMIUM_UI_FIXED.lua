-- =========================================================
-- 🚀 PROMPT HACKER HUB — ULTIMATE STABILITY LAUNCHER
-- Основа интерфейса сохранена; обновлены ссылки, визуал и обработка ошибок.
-- =========================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Player = Players.LocalPlayer

local URL_PC = "https://raw.githubusercontent.com/oskarhorodian-ux/New/main/Prompt_Hacker_PC_ULTIMATE_STABILITY_SPINJITSU_WASD_3RDPERSON_ANIMATION_PACKS_FLIGHT_SWITCH_V2.txt"
local URL_MOBILE = "https://raw.githubusercontent.com/oskarhorodian-ux/New/main/Prompt_Hacker_MOBILE_ULTIMATE_STABILITY_SPINJITSU_WASD_3RDPERSON_ANIMATION_PACKS_FLIGHT_SWITCH_V2(1).txt"

local UIS = game:GetService("UserInputService")
local URL = UIS.TouchEnabled and URL_MOBILE or URL_PC

loadstring(game:HttpGet(URL))()

-- Защита от повторного открытия лаунчера
local ENV = (getgenv and getgenv()) or _G
local LAUNCHER_KEY = "__PromptHackerUltimateLauncher"
if ENV[LAUNCHER_KEY] then
    pcall(function() ENV[LAUNCHER_KEY]:Destroy() end)
end

-- Палитра
local C = {
    bg = Color3.fromRGB(7, 10, 17),
    panel = Color3.fromRGB(13, 19, 30),
    panel2 = Color3.fromRGB(19, 28, 42),
    text = Color3.fromRGB(240, 247, 255),
    muted = Color3.fromRGB(139, 154, 174),
    cyan = Color3.fromRGB(0, 232, 205),
    purple = Color3.fromRGB(166, 105, 255),
    red = Color3.fromRGB(255, 91, 112),
    green = Color3.fromRGB(90, 235, 160)
}

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    return make("UICorner", {CornerRadius = UDim.new(0, radius or 12)}, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, parent)
end

local function tween(obj, duration, props, style, direction)
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quad,
        direction or Enum.EasingDirection.Out
    )
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

-- Безопасно выбираем родителя GUI
local guiParent
pcall(function()
    if gethui then
        guiParent = gethui()
    end
end)
if not guiParent then
    pcall(function() guiParent = game:GetService("CoreGui") end)
end
if not guiParent then
    guiParent = Player:WaitForChild("PlayerGui")
end

local ScreenGui = make("ScreenGui", {
    Name = "PromptHackerUltimateLauncher",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, guiParent)
ENV[LAUNCHER_KEY] = ScreenGui

-- Закрытие лаунчера отменяет текущую загрузку и не запускает выбранный скрипт.
local launcherClosed = false
local loadGeneration = 0
local function CloseLauncher()
    if launcherClosed then return end
    launcherClosed = true
    loadGeneration += 1
    if ENV[LAUNCHER_KEY] == ScreenGui then
        ENV[LAUNCHER_KEY] = nil
    end
    pcall(function() ScreenGui:Destroy() end)
end

-- Затемнение
local DarkBg = make("Frame", {
    Name = "DarkBackground",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = C.bg,
    BackgroundTransparency = 1,
    BorderSizePixel = 0
}, ScreenGui)

-- Мягкие декоративные свечения
local GlowTop = make("Frame", {
    Size = UDim2.new(1, 0, 0, 3),
    BackgroundColor3 = C.cyan,
    BorderSizePixel = 0
}, DarkBg)
make("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.purple),
        ColorSequenceKeypoint.new(0.5, C.cyan),
        ColorSequenceKeypoint.new(1, C.purple)
    })
}, GlowTop)

local MainFrame = make("Frame", {
    Name = "MainFrame",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.new(0, 620, 0, 410),
    Position = UDim2.fromScale(0.5, 0.56),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, ScreenGui)
corner(MainFrame, 20)
local MainUIScale = make("UIScale", {Scale = 1}, MainFrame)

local MainStroke = stroke(MainFrame, C.cyan, 1.5, 0.18)
make("UIGradient", {
    Rotation = 35,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 35, 48)),
        ColorSequenceKeypoint.new(0.55, C.panel),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 19, 48))
    })
}, MainFrame)

-- Верхняя декоративная линия
local Accent = make("Frame", {
    Size = UDim2.new(1, 0, 0, 3),
    BackgroundColor3 = C.cyan,
    BorderSizePixel = 0
}, MainFrame)
make("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.purple),
        ColorSequenceKeypoint.new(0.5, C.cyan),
        ColorSequenceKeypoint.new(1, C.purple)
    })
}, Accent)

-- Заголовок и статус
local Title = make("TextLabel", {
    Size = UDim2.new(1, -30, 0, 42),
    Position = UDim2.new(0, 15, 0, 18),
    BackgroundTransparency = 1,
    Text = "PROMPT HACKER",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBlack,
    TextSize = 25,
    TextXAlignment = Enum.TextXAlignment.Center
}, MainFrame)

-- Крестик закрытия (работает и во время скачивания/подготовки).
local CloseButton = make("TextButton", {
    Name = "CloseLauncherButton",
    Size = UDim2.fromOffset(32, 32),
    Position = UDim2.new(1, -40, 0, 8),
    BackgroundColor3 = Color3.fromRGB(42, 27, 40),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "×",
    TextColor3 = C.red,
    Font = Enum.Font.GothamBold,
    TextSize = 25,
    ZIndex = 20
}, MainFrame)
corner(CloseButton, 9)
stroke(CloseButton, C.red, 1, 0.45)
CloseButton.Activated:Connect(CloseLauncher)
CloseButton.MouseEnter:Connect(function()
    if not launcherClosed then tween(CloseButton, 0.12, {BackgroundColor3 = C.red, TextColor3 = C.text}) end
end)
CloseButton.MouseLeave:Connect(function()
    if not launcherClosed then tween(CloseButton, 0.12, {BackgroundColor3 = Color3.fromRGB(42, 27, 40), TextColor3 = C.red}) end
end)

local Version = make("TextLabel", {
    Size = UDim2.new(1, -30, 0, 18),
    Position = UDim2.new(0, 15, 0, 59),
    BackgroundTransparency = 1,
    Text = "ULTIMATE STABILITY  •  HUB",
    TextColor3 = C.cyan,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Center
}, MainFrame)

local SubTitle = make("TextLabel", {
    Size = UDim2.new(1, -30, 0, 24),
    Position = UDim2.new(0, 15, 0, 91),
    BackgroundTransparency = 1,
    Text = "Выбери платформу для запуска",
    TextColor3 = C.muted,
    Font = Enum.Font.Gotham,
    TextSize = 14
}, MainFrame)

-- Карточки платформ: телефон слева и монитор справа на широком экране.
-- На узких экранах карточки аккуратно становятся одна под другой.
local function createDeviceIcon(parent, kind, accentColor)
    local holder = make("Frame", {
        Name = "DeviceIcon",
        Size = UDim2.fromOffset(kind == "PC" and 112 or 74, 94),
        Position = UDim2.new(0.5, 0, 0, 15),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1
    }, parent)

    if kind == "MOBILE" then
        local phone = make("Frame", {
            Size = UDim2.fromOffset(48, 82),
            Position = UDim2.new(0.5, 0, 0, 4),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Color3.fromRGB(8, 13, 23),
            BorderSizePixel = 0
        }, holder)
        corner(phone, 11)
        stroke(phone, accentColor, 2.5, 0.05)
        make("Frame", {
            Size = UDim2.fromOffset(17, 4),
            Position = UDim2.new(0.5, 0, 0, 6),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = accentColor,
            BorderSizePixel = 0
        }, phone)
        corner(phone:FindFirstChildOfClass("Frame"), 3)
        make("Frame", {
            Size = UDim2.fromOffset(15, 3),
            Position = UDim2.new(0.5, 0, 1, -7),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = accentColor,
            BorderSizePixel = 0
        }, phone)
        local screen = make("Frame", {
            Size = UDim2.new(1, -10, 1, -27),
            Position = UDim2.new(0, 5, 0, 17),
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0
        }, phone)
        corner(screen, 4)
    else
        local monitor = make("Frame", {
            Size = UDim2.fromOffset(108, 66),
            Position = UDim2.new(0.5, 0, 0, 4),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Color3.fromRGB(8, 13, 23),
            BorderSizePixel = 0
        }, holder)
        corner(monitor, 9)
        stroke(monitor, accentColor, 2.5, 0.05)
        local screen = make("Frame", {
            Size = UDim2.new(1, -12, 1, -12),
            Position = UDim2.fromOffset(6, 6),
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0
        }, monitor)
        corner(screen, 4)
        make("Frame", {
            Size = UDim2.fromOffset(8, 18),
            Position = UDim2.new(0.5, 0, 0, 68),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 0.12,
            BorderSizePixel = 0
        }, holder)
        local monitorStand = make("Frame", {
            Size = UDim2.fromOffset(48, 5),
            Position = UDim2.new(0.5, 0, 0, 84),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = accentColor,
            BorderSizePixel = 0
        }, holder)
        corner(monitorStand, 3)
    end
    return holder
end

local function createPlatformButton(name, position, accentColor, title, subtitle, kind)
    local button = make("TextButton", {
        Name = name,
        Size = UDim2.fromOffset(270, 205),
        Position = position,
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        ClipsDescendants = true
    }, MainFrame)
    corner(button, 18)
    local edge = stroke(button, accentColor, 1.6, 0.32)

    local topGlow = make("Frame", {
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = accentColor,
        BorderSizePixel = 0
    }, button)
    make("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, accentColor),
            ColorSequenceKeypoint.new(0.5, C.text),
            ColorSequenceKeypoint.new(1, accentColor)
        })
    }, topGlow)

    createDeviceIcon(button, kind, accentColor)

    local mainText = make("TextLabel", {
        Size = UDim2.new(1, -16, 0, 25),
        Position = UDim2.new(0, 8, 0, 116),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = C.text,
        Font = Enum.Font.GothamBlack,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Center
    }, button)

    local subText = make("TextLabel", {
        Size = UDim2.new(1, -16, 0, 18),
        Position = UDim2.new(0, 8, 0, 143),
        BackgroundTransparency = 1,
        Text = subtitle,
        TextColor3 = C.muted,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Center
    }, button)

    local selectText = make("TextLabel", {
        Size = UDim2.new(1, -24, 0, 24),
        Position = UDim2.new(0, 12, 1, -34),
        BackgroundColor3 = accentColor,
        BackgroundTransparency = 0.84,
        Text = "ВЫБРАТЬ  ›",
        TextColor3 = accentColor,
        Font = Enum.Font.GothamBold,
        TextSize = 11
    }, button)
    corner(selectText, 8)

    button.MouseEnter:Connect(function()
        tween(button, 0.18, {BackgroundColor3 = Color3.fromRGB(27, 39, 56)})
        tween(edge, 0.18, {Transparency = 0.02, Thickness = 2.2})
        tween(selectText, 0.18, {BackgroundTransparency = 0.68})
    end)
    button.MouseLeave:Connect(function()
        tween(button, 0.18, {BackgroundColor3 = C.panel2})
        tween(edge, 0.18, {Transparency = 0.32, Thickness = 1.6})
        tween(selectText, 0.18, {BackgroundTransparency = 0.84})
    end)
    button.Activated:Connect(function()
        tween(button, 0.08, {BackgroundColor3 = accentColor:Lerp(C.panel2, 0.72)})
        task.delay(0.09, function()
            if button.Parent then
                tween(button, 0.14, {BackgroundColor3 = C.panel2})
            end
        end)
    end)

    return button
end

local BtnMobile = createPlatformButton(
    "MobileButton",
    UDim2.fromOffset(25, 145),
    C.purple,
    "MOBILE",
    "Сенсорное управление",
    "MOBILE"
)

local BtnPC = createPlatformButton(
    "PCButton",
    UDim2.fromOffset(325, 145),
    C.cyan,
    "PC",
    "Клавиатура и мышь",
    "PC"
)

-- Область статуса / загрузки
local Status = make("TextLabel", {
    Size = UDim2.new(1, -36, 0, 20),
    Position = UDim2.new(0, 18, 0, 365),
    BackgroundTransparency = 1,
    Text = "● Система готова к запуску",
    TextColor3 = C.green,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Center
}, MainFrame)

local LoadBarBg = make("Frame", {
    Size = UDim2.new(0.84, 0, 0, 5),
    Position = UDim2.new(0.08, 0, 0, 389),
    BackgroundColor3 = Color3.fromRGB(35, 45, 59),
    BorderSizePixel = 0,
    Visible = false
}, MainFrame)
corner(LoadBarBg, 5)

local LoadBarFill = make("Frame", {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = C.cyan,
    BorderSizePixel = 0
}, LoadBarBg)
corner(LoadBarFill, 5)

local Footer = make("TextLabel", {
    Size = UDim2.new(1, -20, 0, 20),
    Position = UDim2.new(0, 10, 1, -25),
    BackgroundTransparency = 1,
    Text = "by DDS_MrL  &  oskarhorodian-ux",
    TextColor3 = Color3.fromRGB(91, 106, 126),
    Font = Enum.Font.Gotham,
    TextSize = 10
}, MainFrame)

-- Перетаскивание окна мышью / касанием
do
    local dragging = false
    local dragInput, dragStart, startPosition

    MainFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = MainFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            MainFrame.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

-- Адаптация размера под небольшие экраны
local function fitToScreen()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    if viewport.X < 600 then
        MainFrame.Size = UDim2.fromOffset(310, 560)
        BtnMobile.Size = UDim2.fromOffset(260, 170)
        BtnPC.Size = UDim2.fromOffset(260, 170)
        BtnMobile.Position = UDim2.fromOffset(25, 140)
        BtnPC.Position = UDim2.fromOffset(25, 325)
        for _, card in ipairs({BtnMobile, BtnPC}) do
            for _, child in ipairs(card:GetChildren()) do
                if child:IsA("TextLabel") then
                    if child.Text == "MOBILE" or child.Text == "PC" then
                        child.Position = UDim2.new(0, 8, 0, 103)
                    elseif child.Text == "Сенсорное управление" or child.Text == "Клавиатура и мышь" then
                        child.Position = UDim2.new(0, 8, 0, 127)
                    elseif child.Text == "ВЫБРАТЬ  ›" then
                        child.Position = UDim2.new(0, 12, 1, -30)
                    end
                end
            end
        end
        Status.Position = UDim2.fromOffset(18, 510)
        LoadBarBg.Position = UDim2.new(0.08, 0, 0, 535)
        Footer.Visible = false
        local scale = math.min(1, (viewport.X - 18) / 310, (viewport.Y - 24) / 560)
        MainUIScale.Scale = math.max(0.58, scale)
    else
        MainFrame.Size = UDim2.fromOffset(620, 410)
        BtnMobile.Size = UDim2.fromOffset(270, 205)
        BtnPC.Size = UDim2.fromOffset(270, 205)
        BtnMobile.Position = UDim2.fromOffset(25, 145)
        BtnPC.Position = UDim2.fromOffset(325, 145)
        Status.Position = UDim2.fromOffset(18, 365)
        LoadBarBg.Position = UDim2.new(0.08, 0, 0, 389)
        Footer.Visible = true
        MainUIScale.Scale = math.min(1, (viewport.X - 30) / 620, (viewport.Y - 30) / 410)
    end
end
fitToScreen()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
end

-- Анимация входа и фонового свечения
tween(DarkBg, 0.35, {BackgroundTransparency = 0.18})
MainFrame.Position = UDim2.new(0.5, 0, 0.58, 0)
tween(MainFrame, 0.55, {Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Back)
task.spawn(function()
    while ScreenGui.Parent do
        tween(MainStroke, 1.4, {Transparency = 0.02, Thickness = 2})
        tween(Accent, 1.4, {BackgroundTransparency = 0.08})
        task.wait(1.4)
        if not ScreenGui.Parent then break end
        tween(MainStroke, 1.4, {Transparency = 0.24, Thickness = 1.4})
        tween(Accent, 1.4, {BackgroundTransparency = 0.28})
        task.wait(1.4)
    end
end)

-- Загрузка: отдельно обрабатываем скачивание, компиляцию и запуск
local isLoading = false

local function setStatus(message, color)
    Status.Text = message
    Status.TextColor3 = color or C.muted
end

local function StartLoading(url, platformName)
    if isLoading or launcherClosed then return end
    isLoading = true
    loadGeneration += 1
    local myGeneration = loadGeneration

    BtnPC.Active = false
    BtnMobile.Active = false
    BtnPC.Visible = false
    BtnMobile.Visible = false
    SubTitle.Text = "Подготовка " .. platformName .. " версии..."
    SubTitle.Visible = true
    LoadBarBg.Visible = true
    LoadBarFill.Size = UDim2.new(0, 0, 1, 0)
    setStatus("● Подключение к GitHub...", C.cyan)

    task.spawn(function()
        local function cancelled()
            return launcherClosed or myGeneration ~= loadGeneration or not ScreenGui.Parent
        end
        local function fail(message)
            if cancelled() then return end
            warn("[Prompt Hacker Launcher] " .. tostring(message))
            setStatus("✖ Ошибка: " .. tostring(message), C.red)
            SubTitle.Text = "Не удалось запустить " .. platformName .. " версию"
            BtnPC.Visible = true
            BtnMobile.Visible = true
            BtnPC.Active = true
            BtnMobile.Active = true
            LoadBarBg.Visible = false
            isLoading = false
        end

        local fetchOK, source = pcall(function()
            return game:HttpGet(url, true)
        end)
        if cancelled() then return end
        if not fetchOK then
            fail("не удалось скачать файл — " .. tostring(source))
            return
        end
        if cancelled() then return end
        if type(source) ~= "string" or source == "" then
            fail("GitHub вернул пустой файл")
            return
        end

        setStatus("● Файл получен, проверка кода...", C.cyan)
        tween(LoadBarFill, 0.35, {Size = UDim2.new(0.48, 0, 1, 0)})

        if type(loadstring) ~= "function" then
            fail("loadstring недоступен в этом executor")
            return
        end

        local compileOK, chunk = pcall(function()
            local fn, compileError = loadstring(source)
            if not fn then
                error(compileError or "ошибка компиляции")
            end
            return fn
        end)
        if cancelled() then return end
        if not compileOK then
            fail("ошибка компиляции — " .. tostring(chunk))
            return
        end

        setStatus("● Код проверен, запуск...", C.green)
        tween(LoadBarFill, 0.25, {Size = UDim2.new(1, 0, 1, 0)})
        task.wait(0.25)
        if cancelled() then return end

        -- Убираем интерфейс только после успешной загрузки и компиляции.
        tween(MainFrame, 0.22, {BackgroundTransparency = 1})
        tween(MainStroke, 0.22, {Transparency = 1})
        tween(DarkBg, 0.22, {BackgroundTransparency = 1})
        for _, item in ipairs(MainFrame:GetDescendants()) do
            if item:IsA("TextLabel") or item:IsA("TextButton") then
                tween(item, 0.18, {TextTransparency = 1, BackgroundTransparency = 1})
            elseif item:IsA("UIStroke") then
                tween(item, 0.18, {Transparency = 1})
            end
        end
        task.wait(0.24)

        local guiToDestroy = ScreenGui
        if ENV[LAUNCHER_KEY] == guiToDestroy then
            ENV[LAUNCHER_KEY] = nil
        end
        guiToDestroy:Destroy()

        local runOK, runError = pcall(chunk)
        if not runOK then
            warn("[Prompt Hacker Launcher] Ошибка запуска " .. platformName .. ": " .. tostring(runError))
        end
    end)
end

BtnPC.Activated:Connect(function()
    StartLoading(URL_PC, "PC")
end)

BtnMobile.Activated:Connect(function()
    StartLoading(URL_MOBILE, "MOBILE")
end)

print("[Prompt Hacker Launcher] ULTIMATE STABILITY launcher loaded.")
