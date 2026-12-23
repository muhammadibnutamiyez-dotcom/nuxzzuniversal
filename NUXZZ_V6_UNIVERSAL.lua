--[[
    NUXZZ V6 UNIVERSAL
    Copyright (c) Nuxzz
    YouTube : https://youtube.com/@nuxzzzz
    Discord : https://lnk.bio/nuxzz
]]

---------------------------------------------------------------- CONFIG
local CONFIG = {
    NAME      = "NUXZZ V6 UNIVERSAL",
    KEY       = "nuxzzuniversalv1",
    YOUTUBE   = "https://youtube.com/@nuxzzzz",
    DISCORD   = "https://lnk.bio/nuxzz",
    -- Tempel direct/raw link media di antara tanda kutip.
    -- Boleh dikosongkan: script akan cari file di folder workspace executor
    -- (background.webm / background.mp4 dan logo.png / logo.jpg / logo.jpeg)
    VIDEO_URL = "https://github.com/muhammadibnutamiyez-dotcom/nuxzzuniversal/blob/main/background.webm",
    LOGO_URL  = "https://github.com/muhammadibnutamiyez-dotcom/nuxzzuniversal/blob/main/logo.png",
}

---------------------------------------------------------------- SERVICES
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Tween      = game:GetService("TweenService")
local Lighting   = game:GetService("Lighting")
local Workspace  = game:GetService("Workspace")

if not game:IsLoaded() then game.Loaded:Wait() end
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.NuxzzV6Cleanup then pcall(env.NuxzzV6Cleanup) end

local alive = true
local globalConns = {}
local function track(c) table.insert(globalConns, c) return c end

---------------------------------------------------------------- OVERRIDE (simpan & kembalikan nilai asli)
local store = setmetatable({}, { __mode = "k" })

local function override(owner, inst, prop, value)
    pcall(function()
        local props = store[inst]
        if not props then props = {} store[inst] = props end
        local e = props[prop]
        if not e then
            e = { orig = inst[prop], owners = {} }
            props[prop] = e
        end
        e.owners[owner] = value
        if inst[prop] ~= value then inst[prop] = value end
    end)
end

local function release(owner)
    for inst, props in pairs(store) do
        for prop, e in pairs(props) do
            if e.owners[owner] ~= nil then
                e.owners[owner] = nil
                local _, other = next(e.owners)
                pcall(function()
                    if other ~= nil then inst[prop] = other else inst[prop] = e.orig end
                end)
                if other == nil then props[prop] = nil end
            end
        end
    end
end

---------------------------------------------------------------- FEATURE STATE
local State, Conns, Token = {}, {}, {}

local function conn(name, c)
    Conns[name] = Conns[name] or {}
    table.insert(Conns[name], c)
end

local function disconnect(name)
    for _, c in ipairs(Conns[name] or {}) do c:Disconnect() end
    Conns[name] = {}
end

local function loop(name, interval, fn)
    local my = Token[name]
    task.spawn(function()
        while alive and State[name] and Token[name] == my do
            local ok, err = pcall(fn)
            if not ok then warn("[NUXZZ V6] " .. name .. ": " .. tostring(err)) end
            task.wait(interval)
        end
    end)
end

local function scan(name, root, fn)
    local my = Token[name]
    task.spawn(function()
        for i, v in ipairs(root:GetDescendants()) do
            if not State[name] or Token[name] ~= my then return end
            pcall(fn, v)
            if i % 1500 == 0 then task.wait() end
        end
    end)
end

local function getChar()
    local c = LP.Character
    if not c then return nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function inCharacter(obj)
    local m = obj:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return true end
        m = m:FindFirstAncestorOfClass("Model")
    end
    return false
end

local Features = {}
local Settings = { flySpeed = 60, viewDist = 300 }
local notify

---------------------------------------------------------------- 1. ANTI LAG
local lagParts = {}

local function isInteractive(p)
    return p:FindFirstChildOfClass("TouchTransmitter")
        or p:FindFirstChildOfClass("ProximityPrompt")
        or p:FindFirstChildOfClass("ClickDetector")
end

local function antiLagObject(v)
    if v:IsA("BasePart") and not v:IsA("Terrain") then
        if inCharacter(v) then return end
        override("antilag", v, "CastShadow", false)
        local decor = not v.CanCollide and v.Size.Magnitude < 4 and not isInteractive(v)
        table.insert(lagParts, { part = v, decor = decor })
    elseif v:IsA("Decal") or v:IsA("Texture") then
        if not inCharacter(v) then override("antilag", v, "Transparency", 1) end
    end
end

Features.antilag = {
    on = function()
        lagParts = {}
        override("antilag", Lighting, "GlobalShadows", false)
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") then
                override("antilag", v, "Density", 0)
            end
        end
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            override("antilag", terrain, "WaterWaveSize", 0)
            override("antilag", terrain, "WaterWaveSpeed", 0)
            override("antilag", terrain, "WaterReflectance", 0)
        end
        scan("antilag", Workspace, antiLagObject)
        conn("antilag", Workspace.DescendantAdded:Connect(function(v)
            task.defer(function()
                if State.antilag then pcall(antiLagObject, v) end
            end)
        end))
        -- batasi jarak pandang: kabut + sembunyikan objek yang jauh
        loop("antilag", 1, function()
            override("antilag", Lighting, "FogStart", Settings.viewDist * 0.6)
            override("antilag", Lighting, "FogEnd", Settings.viewDist)
            local cam = Workspace.CurrentCamera
            if not cam then return end
            local pos = cam.CFrame.Position
            for i = #lagParts, 1, -1 do
                local d = lagParts[i]
                local p = d.part
                if not p.Parent then
                    table.remove(lagParts, i)
                else
                    local reach = Settings.viewDist + p.Size.Magnitude / 2
                    local hide = d.decor or (p.Position - pos).Magnitude > reach
                    p.LocalTransparencyModifier = hide and 1 or 0
                end
                if i % 3000 == 0 then task.wait() end
                if not State.antilag then return end
            end
        end)
    end,
    off = function()
        for _, d in ipairs(lagParts) do
            pcall(function() d.part.LocalTransparencyModifier = 0 end)
        end
        lagParts = {}
        release("antilag")
    end,
}

---------------------------------------------------------------- 2. HIDE PLAYER
local function hideObject(v)
    if v:IsA("BasePart") then
        override("hideplayer", v, "LocalTransparencyModifier", 1)
    elseif v:IsA("Decal") or v:IsA("Texture") then
        override("hideplayer", v, "Transparency", 1)
    elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam")
        or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles")
        or v:IsA("BillboardGui") or v:IsA("Highlight") or v:IsA("Light") then
        override("hideplayer", v, "Enabled", false)
    elseif v:IsA("Humanoid") then
        override("hideplayer", v, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
    end
end

Features.hideplayer = {
    on = function()
        -- diulang terus, jadi player respawn / baru join tetap tersembunyi
        loop("hideplayer", 0.25, function()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    for _, v in ipairs(plr.Character:GetDescendants()) do
                        hideObject(v)
                    end
                end
            end
        end)
    end,
    off = function() release("hideplayer") end,
}

---------------------------------------------------------------- 3. HIDE EFFECT
local function effectObject(v)
    if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam")
        or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles")
        or v:IsA("PostEffect") or v:IsA("Highlight") or v:IsA("Light") then
        override("hideeffect", v, "Enabled", false)
    elseif v:IsA("Explosion") or v:IsA("ForceField") then
        override("hideeffect", v, "Visible", false)
    end
end

Features.hideeffect = {
    on = function()
        local roots = { Workspace, Lighting }
        for _, root in ipairs(roots) do
            scan("hideeffect", root, effectObject)
            conn("hideeffect", root.DescendantAdded:Connect(function(v)
                pcall(effectObject, v)
            end))
        end
        -- beberapa game menyalakan effect lagi, jadi dipaksa mati berkala
        loop("hideeffect", 1, function()
            for inst, props in pairs(store) do
                for prop, e in pairs(props) do
                    local value = e.owners.hideeffect
                    if value ~= nil then pcall(function() inst[prop] = value end) end
                end
            end
        end)
    end,
    off = function() release("hideeffect") end,
}

---------------------------------------------------------------- 4. BOOST FPS
local oldQuality

local function boostObject(v)
    if v:IsA("BasePart") and not v:IsA("Terrain") and not inCharacter(v) then
        override("boost", v, "Material", Enum.Material.SmoothPlastic)
        override("boost", v, "Reflectance", 0)
        override("boost", v, "CastShadow", false)
    end
end

Features.boost = {
    on = function()
        if setfpscap then
            pcall(setfpscap, 999)
        else
            notify("Executor ini tidak punya setfpscap, hanya grafik yang diringankan")
        end
        pcall(function()
            oldQuality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        override("boost", Lighting, "GlobalShadows", false)
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") then override("boost", v, "Enabled", false) end
        end
        scan("boost", Workspace, boostObject)
        conn("boost", Workspace.DescendantAdded:Connect(function(v)
            task.defer(function()
                if State.boost then pcall(boostObject, v) end
            end)
        end))
    end,
    off = function()
        if setfpscap then pcall(setfpscap, 60) end
        pcall(function()
            if oldQuality then settings().Rendering.QualityLevel = oldQuality end
        end)
        release("boost")
    end,
}

---------------------------------------------------------------- 5. FLY
local flyBV, flyBG, flyPad
local flyUp, flyDown = false, false

local function clearFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local _, hum = getChar()
    if hum then hum.PlatformStand = false end
end

local function moveVector(hum)
    local ok, mv = pcall(function()
        local pm = require(LP.PlayerScripts:WaitForChild("PlayerModule", 1))
        return pm:GetControls():GetMoveVector()
    end)
    local cam = Workspace.CurrentCamera
    if ok and mv then
        return cam.CFrame.RightVector * mv.X - cam.CFrame.LookVector * mv.Z
    end
    return hum.MoveDirection
end

Features.fly = {
    on = function()
        if flyPad then flyPad.Visible = true end
        conn("fly", RunService.Heartbeat:Connect(function()
            local _, hum, hrp = getChar()
            local cam = Workspace.CurrentCamera
            if not (hum and hrp and cam) then return end
            if not flyBV or flyBV.Parent ~= hrp then
                clearFly()
                flyBV = Instance.new("BodyVelocity")
                flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                flyBV.Parent = hrp
                flyBG = Instance.new("BodyGyro")
                flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
                flyBG.P = 9e4
                flyBG.Parent = hrp
            end
            hum.PlatformStand = true
            local dir = moveVector(hum)
            local typing = UIS:GetFocusedTextBox() ~= nil
            if flyUp or (not typing and UIS:IsKeyDown(Enum.KeyCode.Space)) then
                dir = dir + Vector3.new(0, 1, 0)
            end
            if flyDown or (not typing and UIS:IsKeyDown(Enum.KeyCode.LeftControl)) then
                dir = dir - Vector3.new(0, 1, 0)
            end
            flyBV.Velocity = dir * Settings.flySpeed
            flyBG.CFrame = cam.CFrame
        end))
    end,
    off = function()
        if flyPad then flyPad.Visible = false end
        flyUp, flyDown = false, false
        clearFly()
    end,
}

---------------------------------------------------------------- 6. GOD MODE
local safeCF

Features.god = {
    on = function()
        safeCF = nil
        local lastSave = 0
        conn("god", RunService.Heartbeat:Connect(function()
            local char, hum, hrp = getChar()
            if not (char and hum and hrp) then return end
            pcall(function()
                hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                hum.BreakJointsOnDeath = false
                if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
            end)
            -- anti kill brick / damage sentuh
            for _, v in ipairs(char:GetDescendants()) do
                if v:IsA("BasePart") then override("god", v, "CanTouch", false) end
            end
            -- anti void
            local limit = Workspace.FallenPartsDestroyHeight
            if limit ~= limit then limit = -500 end
            if hum.FloorMaterial ~= Enum.Material.Air and os.clock() - lastSave > 0.5 then
                safeCF, lastSave = hrp.CFrame, os.clock()
            end
            if hrp.Position.Y < limit + 80 then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                hrp.CFrame = (safeCF or CFrame.new(0, 100, 0)) + Vector3.new(0, 5, 0)
            end
        end))
    end,
    off = function()
        local _, hum = getChar()
        if hum then
            pcall(function()
                hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                hum.BreakJointsOnDeath = true
            end)
        end
        release("god")
    end,
}

---------------------------------------------------------------- 7. INVISIBLE (metode seat)
local invisSeat

local function clearInvisible()
    if invisSeat then invisSeat:Destroy() invisSeat = nil end
    release("invis")
end

local function applyInvisible()
    clearInvisible()
    local char, hum, hrp = getChar()
    if not (char and hum and hrp) then return end
    local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    if not torso then
        notify("Invisible tidak didukung oleh karakter di game ini")
        return
    end
    local my = Token.invis
    local back = hrp.CFrame
    local hidden = CFrame.new(-25.95, 400, 3537.55)
    char:PivotTo(hidden)
    task.wait(0.2)
    if not State.invis or Token.invis ~= my or LP.Character ~= char then
        if char.Parent then char:PivotTo(back) end
        return
    end
    local seat = Instance.new("Seat")
    seat.Name = "NuxzzInvisSeat"
    seat.Transparency = 1
    seat.CanCollide = false
    seat.CanTouch = false
    seat.Disabled = true
    seat.CFrame = hidden
    seat.Parent = Workspace
    local weld = Instance.new("Weld")
    weld.Part0 = seat
    weld.Part1 = torso
    weld.Parent = seat
    task.wait()
    seat.CFrame = back
    invisSeat = seat
    -- karakter sendiri dibuat semi transparan sebagai penanda aktif
    for _, v in ipairs(char:GetDescendants()) do
        if (v:IsA("BasePart") and v.Name ~= "HumanoidRootPart") or v:IsA("Decal") then
            override("invis", v, "Transparency", 0.6)
        end
    end
end

Features.invis = {
    on = function()
        task.spawn(applyInvisible)
        conn("invis", LP.CharacterAdded:Connect(function(c)
            c:WaitForChild("HumanoidRootPart", 10)
            task.wait(1)
            if State.invis then applyInvisible() end
        end))
    end,
    off = function()
        local _, _, hrp = getChar()
        local cf = hrp and hrp.CFrame
        clearInvisible()
        if hrp and cf then hrp.CFrame = cf end
    end,
}

local function setFeature(name, value)
    if (State[name] or false) == value then return end
    State[name] = value
    Token[name] = (Token[name] or 0) + 1
    disconnect(name)
    local ok, err = pcall(value and Features[name].on or Features[name].off)
    if not ok then warn("[NUXZZ V6] " .. name .. ": " .. tostring(err)) end
end

---------------------------------------------------------------- UI HELPERS
local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function corner(o, r) make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end

local rgbGradients = {}
local function rgbStroke(o, thick)
    local s = make("UIStroke", {
        Thickness = thick or 2,
        Color = Color3.new(1, 1, 1),
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
    table.insert(rgbGradients, make("UIGradient", {}, s))
    return s
end

local function rgbText(o)
    o.TextColor3 = Color3.new(1, 1, 1)
    table.insert(rgbGradients, make("UIGradient", {}, o))
end

local function label(parent, text, size, pos, textSize, font)
    return make("TextLabel", {
        BackgroundTransparency = 1, Text = text, Size = size, Position = pos,
        TextColor3 = Color3.new(1, 1, 1), TextSize = textSize or 14,
        Font = font or Enum.Font.GothamMedium, TextWrapped = true,
    }, parent)
end

local function button(parent, text, size, pos)
    local b = make("TextButton", {
        Text = text, Size = size, Position = pos, BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(70, 70, 76), BackgroundTransparency = 0.15,
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14,
    }, parent)
    corner(b, 8)
    return b
end

local gui = make("ScreenGui", {
    Name = "NuxzzV6", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
}, nil)

local parented = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local function destroyAll()
    if not alive then return end
    for name in pairs(Features) do setFeature(name, false) end
    alive = false
    for _, c in ipairs(globalConns) do c:Disconnect() end
    gui:Destroy()
    env.NuxzzV6Cleanup = nil
end
env.NuxzzV6Cleanup = destroyAll

local hue = 0
track(RunService.RenderStepped:Connect(function(dt)
    hue = (hue + dt * 0.25) % 1
    local seq = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHSV(hue, 1, 1)),
        ColorSequenceKeypoint.new(0.5, Color3.fromHSV((hue + 0.33) % 1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV((hue + 0.66) % 1, 1, 1)),
    })
    for i = #rgbGradients, 1, -1 do
        local g = rgbGradients[i]
        if g.Parent then
            g.Color = seq
            g.Rotation = (hue * 360 * 2) % 360
        else
            table.remove(rgbGradients, i)
        end
    end
end))

local toast = label(gui, "", UDim2.fromOffset(300, 40), UDim2.new(0.5, -150, 0, 40), 13)
toast.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
toast.Visible = false
toast.ZIndex = 50
corner(toast)
rgbStroke(toast, 1.5)
local toastId = 0
notify = function(text)
    toastId = toastId + 1
    local my = toastId
    toast.Text = text
    toast.Visible = true
    task.delay(3, function()
        if my == toastId and alive then toast.Visible = false end
    end)
end

local function draggable(handle, target, onTap)
    local dragging, moved, startPos, startInput = false, false, nil, nil
    track(handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, startInput, startPos = true, false, i.Position, target.Position
            local endConn
            endConn = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    endConn:Disconnect()
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            if d.Magnitude > 6 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
end

---------------------------------------------------------------- MEDIA (video & logo)
local function loadMedia(url, files)
    local toAsset = getcustomasset or getsynasset
    if not toAsset then return nil end
    if url ~= "" and writefile then
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if ok and data and #data > 0 then
            local ext = string.match(string.lower(url), "%.(%w+)$")
                or string.match(string.lower(url), "%.(%w+)%?")
            local name = files[1]
            for _, f in ipairs(files) do
                if ext and string.match(f, "%." .. ext .. "$") then name = f end
            end
            name = "nuxzzv6_" .. name
            local saved, asset = pcall(function()
                writefile(name, data)
                return toAsset(name)
            end)
            if saved then return asset end
        end
    end
    if isfile then
        for _, f in ipairs(files) do
            local ok, asset = pcall(function()
                if isfile(f) then return toAsset(f) end
            end)
            if ok and asset then return asset end
        end
    end
    return nil
end

---------------------------------------------------------------- MAIN WINDOW
local W, H = 360, 300
local main = make("Frame", {
    Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
    BackgroundColor3 = Color3.fromRGB(95, 95, 102), BackgroundTransparency = 0.25,
    BorderSizePixel = 0, Visible = false,
}, gui)
corner(main, 14)
rgbStroke(main, 3)

local scale = make("UIScale", {}, main)
local cam = Workspace.CurrentCamera
if cam and cam.ViewportSize.Y < 420 then
    scale.Scale = math.max(0.65, cam.ViewportSize.Y / 420)
end

local video = make("VideoFrame", {
    Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3),
    BackgroundTransparency = 1, BorderSizePixel = 0, Looped = true, Volume = 0, ZIndex = 0,
}, main)
corner(video, 12)
local shade = make("Frame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(80, 80, 86),
    BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1,
}, main)
corner(shade, 14)

local content = make("Frame", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2,
}, main)

local top = make("Frame", {
    Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true,
}, content)
local title = label(top, CONFIG.NAME, UDim2.new(1, -90, 1, 0), UDim2.fromOffset(12, 0), 16, Enum.Font.GothamBlack)
title.TextXAlignment = Enum.TextXAlignment.Left
rgbText(title)
local minBtn = button(top, "-", UDim2.fromOffset(30, 28), UDim2.new(1, -74, 0, 6))
local closeBtn = button(top, "X", UDim2.fromOffset(30, 28), UDim2.new(1, -38, 0, 6))
closeBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 60)
draggable(top, main)

local tab1 = button(content, "FITUR", UDim2.new(0.5, -15, 0, 28), UDim2.fromOffset(10, 44))
local tab2 = button(content, "INFO", UDim2.new(0.5, -15, 0, 28), UDim2.new(0.5, 5, 0, 44))

local function page()
    local p = make("ScrollingFrame", {
        Size = UDim2.new(1, -20, 1, -86), Position = UDim2.fromOffset(10, 78),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, content)
    make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, p)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6),
    }, p)
    return p
end

local page1, page2 = page(), page()

local function showPage(n)
    page1.Visible, page2.Visible = n == 1, n == 2
    tab1.BackgroundTransparency = n == 1 and 0 or 0.55
    tab2.BackgroundTransparency = n == 2 and 0 or 0.55
end
track(tab1.MouseButton1Click:Connect(function() showPage(1) end))
track(tab2.MouseButton1Click:Connect(function() showPage(2) end))
showPage(1)

local order = 0
local function row(parent, height)
    order = order + 1
    local f = make("Frame", {
        Size = UDim2.new(1, 0, 0, height or 36), LayoutOrder = order, BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(40, 40, 46), BackgroundTransparency = 0.3,
    }, parent)
    corner(f, 8)
    return f
end

local function toggle(text, name)
    local f = row(page1)
    local l = label(f, text, UDim2.new(1, -90, 1, 0), UDim2.fromOffset(10, 0), 14)
    l.TextXAlignment = Enum.TextXAlignment.Left
    local b = button(f, "OFF", UDim2.fromOffset(64, 26), UDim2.new(1, -72, 0.5, -13))
    track(b.MouseButton1Click:Connect(function()
        local v = not State[name]
        setFeature(name, v)
        b.Text = v and "ON" or "OFF"
        b.BackgroundColor3 = v and Color3.fromRGB(35, 170, 90) or Color3.fromRGB(70, 70, 76)
    end))
end

local function stepper(text, key, step, min, max)
    local f = row(page1, 30)
    local l = label(f, "", UDim2.new(1, -90, 1, 0), UDim2.fromOffset(20, 0), 12)
    l.TextXAlignment = Enum.TextXAlignment.Left
    local function refresh() l.Text = text .. ": " .. Settings[key] end
    local down = button(f, "-", UDim2.fromOffset(30, 22), UDim2.new(1, -72, 0.5, -11))
    local up = button(f, "+", UDim2.fromOffset(30, 22), UDim2.new(1, -38, 0.5, -11))
    track(down.MouseButton1Click:Connect(function()
        Settings[key] = math.max(min, Settings[key] - step) refresh()
    end))
    track(up.MouseButton1Click:Connect(function()
        Settings[key] = math.min(max, Settings[key] + step) refresh()
    end))
    refresh()
end

toggle("Anti Lag", "antilag")
stepper("Jarak pandang", "viewDist", 50, 50, 2000)
toggle("Hide Player", "hideplayer")
toggle("Hide Effect", "hideeffect")
toggle("Boost FPS", "boost")
toggle("Fly", "fly")
stepper("Kecepatan terbang", "flySpeed", 10, 10, 300)
toggle("God Mode", "god")
toggle("Invisible", "invis")

-- PAGE 2
local head = row(page2, 70)
local hTitle = label(head, CONFIG.NAME, UDim2.new(1, -10, 0, 30), UDim2.fromOffset(5, 6), 18, Enum.Font.GothamBlack)
rgbText(hTitle)
label(head, "Copyright (c) Nuxzz - All Rights Reserved", UDim2.new(1, -10, 0, 26), UDim2.fromOffset(5, 38), 12)

local function linkRow(name, url, color)
    local f = row(page2, 64)
    label(f, url, UDim2.new(1, -10, 0, 24), UDim2.fromOffset(5, 3), 12)
    local b = button(f, "Salin Link " .. name, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 30))
    b.BackgroundColor3 = color
    track(b.MouseButton1Click:Connect(function()
        local copy = setclipboard or toclipboard
        if copy and pcall(copy, url) then
            notify("Link " .. name .. " disalin, tempel di browser")
        else
            notify("Buka manual: " .. url)
        end
    end))
end
linkRow("YouTube", CONFIG.YOUTUBE, Color3.fromRGB(205, 35, 45))
linkRow("Discord", CONFIG.DISCORD, Color3.fromRGB(88, 101, 242))

-- tombol naik / turun untuk fly (HP)
flyPad = make("Frame", {
    Size = UDim2.fromOffset(60, 126), Position = UDim2.new(1, -80, 0.35, 0),
    BackgroundTransparency = 1, Visible = false,
}, gui)
local upBtn = button(flyPad, "NAIK", UDim2.fromOffset(60, 60), UDim2.fromOffset(0, 0))
local downBtn = button(flyPad, "TURUN", UDim2.fromOffset(60, 60), UDim2.fromOffset(0, 66))
rgbStroke(upBtn) rgbStroke(downBtn)
local function hold(b, set)
    track(b.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            set(true)
            local c
            c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then set(false) c:Disconnect() end
            end)
        end
    end))
end
hold(upBtn, function(v) flyUp = v end)
hold(downBtn, function(v) flyDown = v end)

---------------------------------------------------------------- LOGO MINIMIZE
local logo = make("ImageButton", {
    Size = UDim2.fromOffset(60, 60), Position = UDim2.new(0, 20, 0.4, 0),
    BackgroundColor3 = Color3.fromRGB(70, 70, 76), BorderSizePixel = 0,
    AutoButtonColor = false, Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, logo)
rgbStroke(logo, 3)
local logoText = label(logo, "NXZ", UDim2.new(1, 0, 1, 0), UDim2.new(), 17, Enum.Font.GothamBlack)
rgbText(logoText)

local function restore()
    logo.Visible = false
    main.Visible = true
    if video.Video ~= "" then video:Play() end
end
draggable(logo, logo, restore)

track(minBtn.MouseButton1Click:Connect(function()
    main.Visible = false
    logo.Visible = true
    video:Pause()
end))
track(closeBtn.MouseButton1Click:Connect(destroyAll))

task.spawn(function()
    local asset = loadMedia(CONFIG.LOGO_URL, { "logo.png", "logo.jpg", "logo.jpeg" })
    if asset and alive then
        logo.Image = asset
        logoText.Visible = false
    end
end)
task.spawn(function()
    local asset = loadMedia(CONFIG.VIDEO_URL, { "background.webm", "background.mp4" })
    if asset and alive then
        pcall(function()
            video.Video = asset
            video:Play()
        end)
    end
end)

---------------------------------------------------------------- LOADING
local function loading()
    local box = make("Frame", {
        Size = UDim2.fromOffset(280, 190), Position = UDim2.new(0.5, -140, 0.5, -95),
        BackgroundColor3 = Color3.fromRGB(45, 45, 50), BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
    }, gui)
    corner(box, 16)
    rgbStroke(box, 3)
    local ring = make("Frame", {
        Size = UDim2.fromOffset(64, 64), Position = UDim2.new(0.5, 0, 0, 52),
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    }, box)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
    rgbStroke(ring, 5)
    local n = label(box, "N", UDim2.fromOffset(64, 64), UDim2.new(0.5, -32, 0, 20), 30, Enum.Font.GothamBlack)
    rgbText(n)
    local t = label(box, CONFIG.NAME, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 94), 17, Enum.Font.GothamBlack)
    rgbText(t)
    local status = label(box, "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 124), 12)
    local bar = make("Frame", {
        Size = UDim2.new(1, -40, 0, 8), Position = UDim2.fromOffset(20, 156),
        BackgroundColor3 = Color3.fromRGB(80, 80, 86), BorderSizePixel = 0,
    }, box)
    corner(bar, 4)
    local fill = make("Frame", {
        Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    corner(fill, 4)
    table.insert(rgbGradients, make("UIGradient", {}, fill))

    Tween:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Size = UDim2.fromOffset(78, 78) }):Play()

    local steps = { "Menyiapkan script...", "Memuat tampilan RGB...", "Memuat fitur...", "Siap!" }
    for i = 1, 100 do
        if not alive then return end
        fill.Size = UDim2.new(i / 100, 0, 1, 0)
        status.Text = steps[math.min(4, math.floor(i / 30) + 1)] .. " " .. i .. "%"
        task.wait(0.025)
    end
    task.wait(0.3)
    box:Destroy()
end

---------------------------------------------------------------- KEY LOGIN
local function keyScreen()
    local box = make("Frame", {
        Size = UDim2.fromOffset(280, 170), Position = UDim2.new(0.5, -140, 0.5, -85),
        BackgroundColor3 = Color3.fromRGB(75, 75, 82), BackgroundTransparency = 0.15,
        BorderSizePixel = 0, Active = true,
    }, gui)
    corner(box, 14)
    rgbStroke(box, 3)
    local t = label(box, "KEY LOGIN", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 6), 18, Enum.Font.GothamBlack)
    rgbText(t)
    local x = button(box, "X", UDim2.fromOffset(26, 24), UDim2.new(1, -32, 0, 8))
    local input = make("TextBox", {
        Size = UDim2.new(1, -30, 0, 36), Position = UDim2.fromOffset(15, 48),
        PlaceholderText = "Masukkan key", Text = "", ClearTextOnFocus = false,
        BackgroundColor3 = Color3.fromRGB(40, 40, 46), TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.Gotham, TextSize = 14, BorderSizePixel = 0,
    }, box)
    corner(input)
    local login = button(box, "LOGIN", UDim2.new(1, -30, 0, 34), UDim2.fromOffset(15, 94))
    local info = label(box, "Key ada di channel Nuxzz", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 136), 12)
    draggable(box, box)

    track(x.MouseButton1Click:Connect(destroyAll))
    local function check()
        local value = string.gsub(input.Text, "%s+", "")
        if value == CONFIG.KEY then
            box:Destroy()
            main.Visible = true
            if video.Video ~= "" then video:Play() end
            notify("Login berhasil, selamat datang " .. LP.DisplayName)
        else
            info.Text = "Key salah!"
            info.TextColor3 = Color3.fromRGB(255, 90, 90)
        end
    end
    track(login.MouseButton1Click:Connect(check))
    track(input.FocusLost:Connect(function(enter) if enter then check() end end))
end

task.spawn(function()
    loading()
    if alive then keyScreen() end
end)
