local plr = game.Players.LocalPlayer

local sg = Instance.new("ScreenGui")
sg.Parent = plr.PlayerGui
sg.Name = "MyCustomGUI"
sg.Enabled = true

local buttonWidth = 200
local buttonHeight = 40
local buttonPadding = 10
local buttonSpacing = 5

local numButtons = 4
local frameWidth = buttonWidth + buttonPadding * 2
local frameHeight = (buttonHeight * numButtons) + (buttonSpacing * (numButtons - 1)) + buttonPadding * 2

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, frameWidth, 0, frameHeight)
frame.Position = UDim2.new(0.5, -frameWidth / 2, 0.5, -frameHeight / 2)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.BorderSizePixel = 0
frame.Parent = sg

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 15)
frameCorner.Parent = frame

frame.Active = true
frame.Draggable = true

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, buttonPadding)
padding.PaddingBottom = UDim.new(0, buttonPadding)
padding.PaddingLeft = UDim.new(0, buttonPadding)
padding.PaddingRight = UDim.new(0, buttonPadding)
padding.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Parent = frame
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, buttonSpacing)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Top


local function createButton(name, callback, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, buttonWidth, 0, buttonHeight)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextScaled = true
    btn.Font = Enum.Font.GothamBold
    btn.Text = name
    btn.LayoutOrder = order
    btn.Parent = frame

    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, 10)
    buttonCorner.Parent = btn

    local enabled = false
    btn.MouseButton1Click:Connect(function()
        enabled = not enabled
        btn.BackgroundColor3 = enabled and Color3.fromRGB(70, 70, 70) or Color3.fromRGB(50, 50, 50)
        callback(enabled)
    end)
end

-- === Fly Button ===
local rs = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local chr = plr.Character or plr.CharacterAdded:Wait()
local hrp = chr:WaitForChild("HumanoidRootPart")
local hum = chr:WaitForChild("Humanoid")
local cam = workspace.CurrentCamera
local speed = 100
local flying = false

local function toggleFly()
    flying = not flying
    if flying then
        hum.PlatformStand = true
        hrp.CanCollide = false
        hrp.Anchored = true
    else
        hum.PlatformStand = false
        hrp.CanCollide = true
        hrp.Anchored = false
        hrp.AssemblyLinearVelocity = Vector3.new(0, 20, 0)
    end
end

uis.InputBegan:Connect(function(inp, gpe)
    if not gpe and inp.KeyCode == Enum.KeyCode.F then
        toggleFly()
    end
end)

-- Heartbeat engine
rs.Heartbeat:Connect(function(deltaTime)
    if not flying then return end
    local moveVector = Vector3.new(0,0,0)
    local pressed = false

    if uis:IsKeyDown(Enum.KeyCode.W) then moveVector = moveVector + cam.CFrame.LookVector pressed = true end
    if uis:IsKeyDown(Enum.KeyCode.S) then moveVector = moveVector - cam.CFrame.LookVector pressed = true end
    if uis:IsKeyDown(Enum.KeyCode.D) then moveVector = moveVector + cam.CFrame.RightVector pressed = true end
    if uis:IsKeyDown(Enum.KeyCode.A) then moveVector = moveVector - cam.CFrame.RightVector pressed = true end
    if uis:IsKeyDown(Enum.KeyCode.E) then moveVector = moveVector + cam.CFrame.UpVector pressed = true end
    if uis:IsKeyDown(Enum.KeyCode.Q) then moveVector = moveVector - cam.CFrame.UpVector pressed = true end

    if moveVector.Magnitude > 0 then
        hrp.CFrame = hrp.CFrame + moveVector.Unit * speed * deltaTime
    else
        hrp.AssemblyLinearVelocity = Vector3.new(0,0,0)
    end

    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + cam.CFrame.LookVector)
end)

createButton("Fly", function(_) toggleFly() end, 1)

-- === Anti-Fall Button ===
local antiFallEnabled = false
local oldPos = hrp.CFrame
local antiFallThread

createButton("Anti-Fall", function(enabled)
    antiFallEnabled = enabled
    if enabled then
        antiFallThread = coroutine.create(function()
            while antiFallEnabled do
                local currentChars = {}
                for _, v in pairs(game.Players:GetPlayers()) do
                    if v.Character then table.insert(currentChars, v.Character) end
                end

                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = currentChars

                local ray = workspace:Raycast(hrp.Position, Vector3.new(0,-50,0), params)
                if ray then
                    oldPos = CFrame.new(ray.Position + Vector3.new(0,3,0))
                else
                    if hrp.Position.Y < -20 then
                        hrp.AssemblyLinearVelocity = Vector3.new(0,0,0)
                        hrp.CFrame = oldPos
                    end
                end
                wait(0.1)
            end
        end)
        coroutine.resume(antiFallThread)
    end
end, 2)

-- === Announce Joins Button ===
local announceEnabled = false
local joinConn
local leaveConn

createButton("Announce Joins", function(enabled)
    announceEnabled = enabled
    local tcs = game:GetService("TextChatService")

    if enabled then
        joinConn = game.Players.PlayerAdded:Connect(function(p)
            tcs.TextChannels.RBXGeneral:SendAsync(p.Name .. " has joined the game.")
        end)
        leaveConn = game.Players.PlayerRemoving:Connect(function(p)
            tcs.TextChannels.RBXGeneral:SendAsync(p.Name .. " has left the game.")
        end)
    else
        if joinConn then joinConn:Disconnect() end
        if leaveConn then leaveConn:Disconnect() end
    end
end, 3)

-- === Mirror Chat Button ===
local mirrorEnabled = false
local mirrorConnections = {}

createButton("Mirror Chat", function(enabled)
    mirrorEnabled = enabled
    local tcs = game:GetService("TextChatService")
    local plrs = game.Players

    local function addPlayerConnection(p)
        if mirrorConnections[p] then return end
        mirrorConnections[p] = p.Chatted:Connect(function(msg)
            if p ~= plr then
                tcs.TextChannels.RBXGeneral:SendAsync(p.Name .. " said: " .. msg)
            end
        end)
    end

    if enabled then
        for _, p in pairs(plrs:GetPlayers()) do addPlayerConnection(p) end
        plrs.PlayerAdded:Connect(addPlayerConnection)
        plrs.PlayerRemoving:Connect(function(p)
            if mirrorConnections[p] then
                mirrorConnections[p]:Disconnect()
                mirrorConnections[p] = nil
            end
        end)
    else
        for _, conn in pairs(mirrorConnections) do
            conn:Disconnect()
        end
        mirrorConnections = {}
    end
end, 4)
