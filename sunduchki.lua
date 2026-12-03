-- Сундучки: игрок против бота (36 карт). Всё работает только на твоём экране.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")

local old = parent:FindFirstChild("Sunduchki")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "Sunduchki"
gui.ResetOnSpawn = false
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.fromScale(0.8, 0.85)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.BackgroundColor3 = Color3.fromRGB(25, 95, 60)
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local function make(class, text, x, y, w, h, root)
	local o = Instance.new(class)
	o.Position = UDim2.fromScale(x, y)
	o.Size = UDim2.fromScale(w, h)
	o.Text = text
	o.TextScaled = true
	o.TextWrapped = true
	o.Font = Enum.Font.GothamBold
	o.TextColor3 = Color3.new(1, 1, 1)
	o.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
	o.Parent = root or frame
	Instance.new("UICorner", o)
	return o
end

make("TextLabel", "СУНДУЧКИ", 0.02, 0.02, 0.7, 0.09)
local close = make("TextButton", "X", 0.89, 0.02, 0.09, 0.09)
local restart = make("TextButton", "↻", 0.77, 0.02, 0.09, 0.09)
local info = make("TextLabel", "", 0.02, 0.13, 0.96, 0.12)
local msg = make("TextLabel", "", 0.02, 0.27, 0.96, 0.26)
make("TextLabel", "Твои карты (нажми, чтобы спросить):", 0.02, 0.55, 0.96, 0.07)

local handFrame = Instance.new("Frame")
handFrame.Position = UDim2.fromScale(0.02, 0.64)
handFrame.Size = UDim2.fromScale(0.96, 0.34)
handFrame.BackgroundTransparency = 1
handFrame.Parent = frame
local grid = Instance.new("UIGridLayout", handFrame)
grid.CellSize = UDim2.fromScale(0.18, 0.46)
grid.CellPadding = UDim2.fromScale(0.02, 0.06)
grid.SortOrder = Enum.SortOrder.LayoutOrder

local ranks = {"6", "7", "8", "9", "10", "В", "Д", "К", "Т"}
local deck, me, bot, memory, myScore, botScore, busy, over
local game_id = 0
local render, botTurn

local function say(text)
	msg.Text = text
end

local function checkChests(hand, isMe)
	for _, r in ipairs(ranks) do
		if hand[r] == 4 then
			hand[r] = nil
			memory[r] = nil
			if isMe then myScore += 1 else botScore += 1 end
		end
	end
end

local function draw(hand, isMe)
	local card = table.remove(deck)
	if card then
		hand[card] = (hand[card] or 0) + 1
		checkChests(hand, isMe)
	end
	return card
end

local function total(hand)
	local n = 0
	for _, c in pairs(hand) do n += c end
	return n
end

local function checkEnd()
	if myScore + botScore < #ranks then return false end
	over = true
	local result = myScore > botScore and "Ты победил!" or "Победил бот!"
	say("Игра окончена. " .. result .. " Счёт " .. myScore .. ":" .. botScore)
	return true
end

-- пустая рука: берём 1 карту из колоды
local function refill(hand, isMe)
	while total(hand) == 0 and #deck > 0 do
		draw(hand, isMe)
	end
end

local function ask(asker, other, rank, isMe)
	if other[rank] then
		local n = other[rank]
		other[rank] = nil
		asker[rank] = (asker[rank] or 0) + n
		checkChests(asker, isMe)
		return true, n
	end
	local card = draw(asker, isMe)
	return card == rank, 0, card
end

local function myAsk(rank)
	if busy or over then return end
	busy = true
	memory[rank] = true
	local again, n, card = ask(me, bot, rank, true)
	local text
	if n > 0 then
		text = "Есть! Забираешь " .. rank .. ": " .. n .. " шт. Ходи ещё."
	elseif again then
		text = "У бота нет, но ты вытянул " .. rank .. "! Ходи ещё."
	elseif card then
		text = "Бери карту! Ты вытянул: " .. card
	else
		text = "У бота нет таких. Колода пустая."
	end
	say(text)
	refill(me, true)
	refill(bot, false)
	render()
	if checkEnd() then return end
	if again and total(me) > 0 then
		busy = false
		render()
	else
		botTurn()
	end
end

botTurn = function()
	local id = game_id
	busy = true
	task.spawn(function()
		while not over do
			task.wait(2)
			if id ~= game_id then return end
			refill(bot, false)
			if total(bot) == 0 then break end
			local options, known = {}, {}
			for _, r in ipairs(ranks) do
				if bot[r] then
					table.insert(options, r)
					if memory[r] then table.insert(known, r) end
				end
			end
			local list = #known > 0 and known or options
			local rank = list[math.random(#list)]
			say("Бот: у тебя есть " .. rank .. "?")
			task.wait(1.8)
			if id ~= game_id then return end
			memory[rank] = nil
			local again, n = ask(bot, me, rank, false)
			if n > 0 then
				say("Бот забрал у тебя " .. rank .. ": " .. n .. " шт.")
			elseif again then
				say("Бот вытянул нужную карту и ходит ещё.")
			else
				say("У тебя нет " .. rank .. ". Твой ход!")
			end
			refill(me, true)
			refill(bot, false)
			render()
			if checkEnd() then return end
			if not again then break end
		end
		if over then return end
		refill(me, true)
		if total(me) == 0 then
			botTurn()
		else
			busy = false
			render()
		end
	end)
end

render = function()
	info.Text = "Ты: " .. myScore .. "  |  Бот: " .. botScore ..
		"\nКарт у бота: " .. total(bot) .. "  |  В колоде: " .. #deck
	for _, child in ipairs(handFrame:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for i, r in ipairs(ranks) do
		if me[r] then
			local b = make("TextButton", r .. " ×" .. me[r], 0, 0, 0, 0, handFrame)
			b.LayoutOrder = i
			b.BackgroundColor3 = Color3.fromRGB(245, 240, 225)
			b.TextColor3 = Color3.fromRGB(30, 30, 30)
			b.BackgroundTransparency = busy and 0.5 or 0
			b.Activated:Connect(function() myAsk(r) end)
		end
	end
end

local function newGame()
	game_id += 1
	deck, me, bot, memory = {}, {}, {}, {}
	myScore, botScore, busy, over = 0, 0, false, false
	for _, r in ipairs(ranks) do
		for _ = 1, 4 do table.insert(deck, r) end
	end
	for i = #deck, 2, -1 do
		local j = math.random(i)
		deck[i], deck[j] = deck[j], deck[i]
	end
	for _ = 1, 4 do
		draw(me, true)
		draw(bot, false)
	end
	refill(me, true)
	refill(bot, false)
	say("Твой ход! Выбери карту.")
	render()
end

restart.Activated:Connect(newGame)
close.Activated:Connect(function()
	game_id += 1
	over = true
	gui:Destroy()
end)

newGame()
