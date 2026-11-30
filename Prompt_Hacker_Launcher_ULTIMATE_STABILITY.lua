-- =========================================================
-- 🚀 PROMPT HACKER HUB — ULTIMATE STABILITY LAUNCHER
-- Основа интерфейса сохранена; обновлены ссылки, визуал и обработка ошибок.
-- =========================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Player = Players.LocalPlayer

 -- Актуальные версии ULTIMATE STABILITY + ANIMATION PACKS
local URL_MOBILE = "https://raw.githubusercontent.com/oskarhorodian-ux/New/main/Prompt_Hacker_MOBILE_ULTIMATE_STABILITY_SPINJITSU_WASD_3RDPERSON_ANIMATION_PACKS.txt"
local URL_PC = "https://raw.githubusercontent.com/oskarhorodian-ux/New/main/Prompt_Hacker_PC_ULTIMATE_STABILITY_SPINJITSU_WASD_3RDPERSON_ANIMATION_PACKS.txt"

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
    Size = UDim2.new(0, 390, 0, 354),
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

-- Карточки выбора платформы
local function createPlatformButton(name, position, accentColor, title, subtitle, icon)
    local button = make("TextButton", {
        Name = name,
        Size = UDim2.new(0.84, 0, 0, 62),
        Position = position,
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = ""
    }, MainFrame)
    corner(button, 13)
    local edge = stroke(button, accentColor, 1.3, 0.48)

    local iconLabel = make("TextLabel", {
        Size = UDim2.new(0, 48, 1, 0),
        Position = UDim2.new(0, 8, 0, 0),
        BackgroundTransparency = 1,
        Text = icon,
        TextColor3 = accentColor,
        Font = Enum.Font.GothamBold,
        TextSize = 25
    }, button)

    local mainText = make("TextLabel", {
        Size = UDim2.new(1, -72, 0, 25),
        Position = UDim2.new(0, 59, 0, 8),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left
    }, button)

    local subText = make("TextLabel", {
        Size = UDim2.new(1, -72, 0, 18),
        Position = UDim2.new(0, 59, 0, 33),
        BackgroundTransparency = 1,
        Text = subtitle,
        TextColor3 = C.muted,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left
    }, button)

    button.MouseEnter:Connect(function()
        tween(button, 0.16, {BackgroundColor3 = Color3.fromRGB(27, 39, 56)})
        tween(edge, 0.16, {Transparency = 0.03, Thickness = 1.8})
        tween(iconLabel, 0.16, {TextSize = 28})
    end)
    button.MouseLeave:Connect(function()
        tween(button, 0.16, {BackgroundColor3 = C.panel2})
        tween(edge, 0.16, {Transparency = 0.48, Thickness = 1.3})
        tween(iconLabel, 0.16, {TextSize = 25})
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

local BtnPC = createPlatformButton(
    "PCButton",
    UDim2.new(0.08, 0, 0, 132),
    C.cyan,
    "ЗАПУСТИТЬ ДЛЯ ПК",
    "Клавиатура и мышь",
    "▣"
)

local BtnMobile = createPlatformButton(
    "MobileButton",
    UDim2.new(0.08, 0, 0, 207),
    C.purple,
    "ЗАПУСТИТЬ ДЛЯ ТЕЛЕФОНА",
    "Сенсорное управление",
    "▯"
)

-- Область статуса / загрузки
local Status = make("TextLabel", {
    Size = UDim2.new(1, -36, 0, 20),
    Position = UDim2.new(0, 18, 0, 282),
    BackgroundTransparency = 1,
    Text = "● Система готова к запуску",
    TextColor3 = C.green,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Center
}, MainFrame)

local LoadBarBg = make("Frame", {
    Size = UDim2.new(0.84, 0, 0, 5),
    Position = UDim2.new(0.08, 0, 0, 307),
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
    local scale = math.min(1, (viewport.X - 24) / 390, (viewport.Y - 30) / 354)
    scale = math.max(0.72, scale)
    MainUIScale.Scale = scale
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
    if isLoading then return end
    isLoading = true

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
        local function fail(message)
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
        if not fetchOK then
            fail("не удалось скачать файл — " .. tostring(source))
            return
        end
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
        if not compileOK then
            fail("ошибка компиляции — " .. tostring(chunk))
            return
        end

        setStatus("● Код проверен, запуск...", C.green)
        tween(LoadBarFill, 0.25, {Size = UDim2.new(1, 0, 1, 0)})
        task.wait(0.25)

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
