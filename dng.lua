-- ╔══════════════════════════════════════════════════════════╗
-- ║  TravHub DNG Mobile  ·  Delivery Not Guaranteed  ·  v1.0 ║
-- ║  Delta-Compatible · Highlight ESP · Touch-Optimized      ║
-- ╚══════════════════════════════════════════════════════════╝

-- ══════════════════════════════════════════
--  SERVICES
-- ══════════════════════════════════════════
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local Workspace        = game:GetService("Workspace")
local LocalPlayer      = Players.LocalPlayer
local Camera           = Workspace.CurrentCamera

-- ══════════════════════════════════════════
--  ERROR SURFACING
-- ══════════════════════════════════════════
local function ShowError(msg)
    local s = tostring(msg):sub(1,120)
    warn("[TravHub DNG Mobile FATAL] "..s)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{Title="⚠ TravHub Error",Text=s,Duration=12})
    end)
end
local function ShowInfo(msg) warn("[TravHub DNG Mobile] "..tostring(msg)) end

local _ok, _err = xpcall(function()

-- ══════════════════════════════════════════
--  MATH LOCALS
-- ══════════════════════════════════════════
local mfloor  = math.floor
local mclamp  = math.clamp
local mrandom = math.random
local mhuge   = math.huge
local tinsert = table.insert

local function Safe(fn,...) pcall(fn,...) end

-- ══════════════════════════════════════════
--  AMETHYST PALETTE
-- ══════════════════════════════════════════
local AME = {
    deep   = Color3.fromRGB(38,12,72),
    dark   = Color3.fromRGB(64,20,110),
    mid    = Color3.fromRGB(120,50,200),
    bright = Color3.fromRGB(180,100,255),
    light  = Color3.fromRGB(220,160,255),
    white  = Color3.fromRGB(240,220,255),
    gold   = Color3.fromRGB(255,210,100),
    glow   = Color3.fromRGB(200,130,255),
}

-- ══════════════════════════════════════════
--  KEYAUTH CONFIG
-- ══════════════════════════════════════════
local KA_NAME    = "Mermorz's Application"
local KA_OWNERID = "hLIkGaxr8u"
local KA_SECRET  = "7f2253965f73618809126cba1ff66693c04f82888535c82709f9c17c9ceafdc1"
local KA_VER     = "1.0"
local KA_URL     = "https://keyauth.win/api/1.2/"

-- ══════════════════════════════════════════
--  HTTP WRAPPER
-- ══════════════════════════════════════════
local function _kaRequest(opts)
    local fn = nil
    if type(request)=="function"                              then fn=request
    elseif syn and type(syn.request)=="function"              then fn=syn.request
    elseif type(http_request)=="function"                     then fn=http_request
    elseif http and type(http.request)=="function"            then fn=http.request
    end
    if not fn then return nil,"No HTTP function found" end
    local ok,res = pcall(fn,opts)
    if not ok then return nil,tostring(res) end
    return res,nil
end

-- ══════════════════════════════════════════
--  KEYAUTH API
-- ══════════════════════════════════════════
local _kaSession = nil

local function _kaInit()
    local guid = HttpService:GenerateGUID(false):sub(1,32)
    local body = ("type=init&ver=%s&hash=&enckey=%s&name=%s&ownerid=%s&secret=%s"):format(
        KA_VER,
        HttpService:UrlEncode(guid),
        HttpService:UrlEncode(KA_NAME),
        HttpService:UrlEncode(KA_OWNERID),
        HttpService:UrlEncode(KA_SECRET)
    )
    local res,err = _kaRequest({
        Url=KA_URL, Method="POST",
        Headers={["Content-Type"]="application/x-www-form-urlencoded"},
        Body=body,
    })
    if err or not res then return false,"Network error: "..(err or "no response") end
    local ok,data = pcall(function() return HttpService:JSONDecode(res.Body) end)
    if not ok or not data then return false,"Bad init response" end
    if not data.success then return false,tostring(data.message or "Init failed") end
    _kaSession = data.sessionid
    return true,"OK"
end

local function _kaLicense(key)
    if not _kaSession then return false,"Session not initialised" end
    local hwid = tostring(LocalPlayer.UserId)
    local body = ("type=license&key=%s&hwid=%s&sessionid=%s&name=%s&ownerid=%s"):format(
        HttpService:UrlEncode(key),
        HttpService:UrlEncode(hwid),
        HttpService:UrlEncode(_kaSession),
        HttpService:UrlEncode(KA_NAME),
        HttpService:UrlEncode(KA_OWNERID)
    )
    local res,err = _kaRequest({
        Url=KA_URL, Method="POST",
        Headers={["Content-Type"]="application/x-www-form-urlencoded"},
        Body=body,
    })
    if err or not res then return false,"Network error: "..(err or "no response") end
    local ok,data = pcall(function() return HttpService:JSONDecode(res.Body) end)
    if not ok or not data then return false,"Bad license response" end
    return data.success==true, tostring(data.message or (data.success and "Accepted" or "Invalid key"))
end

-- ══════════════════════════════════════════
--  KEY GATE UI
-- ══════════════════════════════════════════
local _keyPassed = false

do
    local _saved = ""
    pcall(function()
        if type(isfile)=="function" and isfile("TravHub_DNG_Key.txt") then
            _saved = readfile("TravHub_DNG_Key.txt"):gsub("%s+","")
        end
    end)

    local _gui = Instance.new("ScreenGui")
    _gui.Name="TravHubDNGKeyGate"; _gui.ResetOnSpawn=false
    _gui.DisplayOrder=9999; _gui.ZIndexBehavior=Enum.ZIndexBehavior.Global
    pcall(function() _gui.Parent=LocalPlayer.PlayerGui end)
    if not _gui.Parent then pcall(function() _gui.Parent=LocalPlayer:WaitForChild("PlayerGui",5) end) end

    local _overlay = Instance.new("Frame")
    _overlay.Size=UDim2.new(1,0,1,0); _overlay.BackgroundColor3=Color3.new(0,0,0)
    _overlay.BackgroundTransparency=0.45; _overlay.BorderSizePixel=0; _overlay.ZIndex=1
    _overlay.Parent=_gui

    local _panel = Instance.new("Frame")
    _panel.Size=UDim2.new(0,490,0,240); _panel.Position=UDim2.new(0.5,-245,0.5,-120)
    _panel.BackgroundColor3=Color3.fromRGB(12,4,28); _panel.BackgroundTransparency=0.05
    _panel.BorderSizePixel=0; _panel.ZIndex=2; _panel.Active=true; _panel.Parent=_gui

    local _stroke = Instance.new("UIStroke")
    _stroke.Color=Color3.fromRGB(160,80,255); _stroke.Thickness=2; _stroke.Parent=_panel

    local function _mkC(xA,yA,w,h)
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,w,0,h)
        f.Position=UDim2.new(xA,0,yA,0); f.BackgroundColor3=Color3.fromRGB(200,130,255)
        f.BorderSizePixel=0; f.ZIndex=3; f.Parent=_panel
    end
    _mkC(0,0,22,2);_mkC(0,0,2,22);_mkC(1,0,-22,2);_mkC(1,0,-2,22)
    _mkC(0,1,22,-2);_mkC(0,1,2,-22);_mkC(1,1,-22,-2);_mkC(1,1,-2,-22)

    local function _lbl(txt,y,sz,col,vis)
        local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,sz+4)
        l.Position=UDim2.new(0,0,0,y); l.BackgroundTransparency=1; l.Text=txt
        l.TextColor3=col; l.Font=Enum.Font.GothamBold; l.TextSize=sz
        l.ZIndex=3; l.Visible=vis~=false; l.Parent=_panel; return l
    end
    _lbl("TRAV HUB · DNG",8,34,Color3.fromRGB(200,130,255))
    _lbl("Mobile Edition  ·  v1.0",54,12,Color3.fromRGB(160,130,200))

    local _sep=Instance.new("Frame"); _sep.Size=UDim2.new(1,-48,0,1); _sep.Position=UDim2.new(0,24,0,80)
    _sep.BackgroundColor3=Color3.fromRGB(100,60,160); _sep.BorderSizePixel=0; _sep.ZIndex=3; _sep.Parent=_panel

    local _step=_lbl("⟳  Connecting to KeyAuth...",88,12,Color3.fromRGB(160,130,200))
    _step.Font=Enum.Font.Gotham

    local _prmpt=_lbl("Enter your license key:",108,12,Color3.fromRGB(220,200,255),false)
    _prmpt.Font=Enum.Font.Gotham

    local _tb=Instance.new("TextBox"); _tb.Size=UDim2.new(1,-80,0,34)
    _tb.Position=UDim2.new(0,40,0,130); _tb.BackgroundColor3=Color3.fromRGB(28,8,58)
    _tb.BackgroundTransparency=0.1; _tb.BorderSizePixel=0; _tb.TextColor3=Color3.fromRGB(255,255,255)
    _tb.PlaceholderText=""; _tb.Font=Enum.Font.Gotham; _tb.TextSize=14
    _tb.ClearTextOnFocus=false; _tb.TextTruncate=Enum.TextTruncate.AtEnd
    _tb.ZIndex=4; _tb.Visible=false; _tb.Parent=_panel
    local _tbS=Instance.new("UIStroke"); _tbS.Color=Color3.fromRGB(160,80,255); _tbS.Thickness=1.5; _tbS.Parent=_tb

    local _gkBtn=Instance.new("TextButton"); _gkBtn.Size=UDim2.new(0,110,0,28)
    _gkBtn.Position=UDim2.new(0.5,-118,0,175); _gkBtn.BackgroundColor3=Color3.fromRGB(80,30,140)
    _gkBtn.BackgroundTransparency=0.1; _gkBtn.BorderSizePixel=0
    _gkBtn.Text="Get Key"; _gkBtn.TextColor3=Color3.fromRGB(220,180,255)
    _gkBtn.Font=Enum.Font.GothamBold; _gkBtn.TextSize=13; _gkBtn.ZIndex=5; _gkBtn.Parent=_panel
    local _gkS=Instance.new("UIStroke"); _gkS.Color=Color3.fromRGB(160,80,255); _gkS.Thickness=1.5; _gkS.Parent=_gkBtn
    local _gkCorner=Instance.new("UICorner"); _gkCorner.CornerRadius=UDim.new(0,5); _gkCorner.Parent=_gkBtn

    local _ekBtn=Instance.new("TextButton"); _ekBtn.Size=UDim2.new(0,110,0,28)
    _ekBtn.Position=UDim2.new(0.5,8,0,175); _ekBtn.BackgroundColor3=Color3.fromRGB(40,120,60)
    _ekBtn.BackgroundTransparency=0.1; _ekBtn.BorderSizePixel=0
    _ekBtn.Text="Enter Key"; _ekBtn.TextColor3=Color3.fromRGB(180,255,200)
    _ekBtn.Font=Enum.Font.GothamBold; _ekBtn.TextSize=13; _ekBtn.ZIndex=5; _ekBtn.Parent=_panel
    local _ekS=Instance.new("UIStroke"); _ekS.Color=Color3.fromRGB(80,200,120); _ekS.Thickness=1.5; _ekS.Parent=_ekBtn
    local _ekCorner=Instance.new("UICorner"); _ekCorner.CornerRadius=UDim.new(0,5); _ekCorner.Parent=_ekBtn

    local _hint=_lbl("Please wait...",_panel.Size.Y.Offset-26,11,Color3.fromRGB(120,100,160))
    _hint.Font=Enum.Font.Gotham

    local _drag=Instance.new("Frame"); _drag.Size=UDim2.new(1,0,0,128)
    _drag.Position=UDim2.new(0,0,0,0); _drag.BackgroundTransparency=1; _drag.ZIndex=5; _drag.Parent=_panel
    local _dg,_ds,_dp=false,nil,nil
    _drag.InputBegan:Connect(function(i) 
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then 
            _dg=true;_ds=i.Position;_dp=_panel.Position 
        end 
    end)
    _drag.InputEnded:Connect(function(i) 
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then 
            _dg=false 
        end 
    end)
    UserInputService.InputChanged:Connect(function(i)
        if _dg and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
            local d=i.Position-_ds
            _panel.Position=UDim2.new(_dp.X.Scale,_dp.X.Offset+d.X,_dp.Y.Scale,_dp.Y.Offset+d.Y)
        end
    end)

    local _busy=false; local _attempts=0
    local function _setHint(t,c) _hint.Text=t; _hint.TextColor3=c end
    local function _fadeOut()
        for i=0,10 do
            local t=i/10
            pcall(function() _overlay.BackgroundTransparency=0.45+t*0.55 end)
            pcall(function() _panel.BackgroundTransparency=0.05+t*0.95 end)
            task.wait(0.016)
        end
        pcall(function() _gui:Destroy() end)
        _keyPassed=true
    end

    local function _showInput()
        _step.Visible=false; _prmpt.Visible=true; _tb.Visible=true; _tb.TextEditable=true
        task.wait(0.1); pcall(function() _tb:CaptureFocus() end)
        _setHint("Type or paste your key, then press ENTER",Color3.fromRGB(120,100,160))
    end

    local function _validate(key)
        local k=key:gsub("%s+","")
        if _busy or #k<4 then return end
        _busy=true; _tb.TextEditable=false
        _tbS.Color=Color3.fromRGB(180,160,255)
        _setHint("⟳  Checking key...",Color3.fromRGB(180,160,255))
        task.spawn(function()
            local ok,msg=_kaLicense(k)
            if ok then
                pcall(function() if type(writefile)=="function" then writefile("TravHub_DNG_Key.txt",k) end end)
                _tbS.Color=Color3.fromRGB(80,255,120)
                _setHint("✦  Key accepted — loading mobile hub...  ✦",Color3.fromRGB(80,255,120))
                task.wait(0.8); _fadeOut()
            else
                _attempts+=1
                _setHint(("✗  %s  (%d attempt%s)"):format(msg,_attempts,_attempts~=1 and "s" or ""),Color3.fromRGB(255,80,80))
                _tbS.Color=Color3.fromRGB(255,80,80)
                _tb.Text=""; _prmpt.Visible=true; _tb.Visible=true; _tb.TextEditable=true
                _busy=false; task.wait(0.15); pcall(function() _tb:CaptureFocus() end)
                task.wait(2.5)
                if not _keyPassed then _tbS.Color=Color3.fromRGB(160,80,255); _setHint("Type or paste your key, then press ENTER",Color3.fromRGB(120,100,160)) end
            end
        end)
    end

    _tb.FocusLost:Connect(function(enter) if enter and not _busy then _validate(_tb.Text) end end)
    
    _gkBtn.MouseButton1Click:Connect(function()
        local url = "https://discord.gg/W2jQ87my"
        pcall(function() if type(setclipboard)=="function" then setclipboard(url) end end)
        _setHint("📋 Link copied: discord.gg/W2jQ87my", Color3.fromRGB(100,255,160))
    end)
    _gkBtn.MouseEnter:Connect(function() _gkBtn.BackgroundColor3=Color3.fromRGB(120,50,200) end)
    _gkBtn.MouseLeave:Connect(function() _gkBtn.BackgroundColor3=Color3.fromRGB(80,30,140) end)

    _ekBtn.MouseButton1Click:Connect(function()
        if not _busy then _validate(_tb.Text) end
    end)
    _ekBtn.MouseEnter:Connect(function() _ekBtn.BackgroundColor3=Color3.fromRGB(60,160,80) end)
    _ekBtn.MouseLeave:Connect(function() _ekBtn.BackgroundColor3=Color3.fromRGB(40,120,60) end)

    local _initDone=false
    task.delay(12,function()
        if not _initDone and not _keyPassed then
            _step.Text="⚠ Connection slow — enter key manually"
            _step.TextColor3=Color3.fromRGB(255,200,80)
            _showInput()
        end
    end)

    task.spawn(function()
        ShowInfo("Connecting to KeyAuth...")
        local initOk,initMsg=_kaInit()
        _initDone=true
        if not initOk then
            ShowInfo("KeyAuth init failed: "..initMsg)
            _step.Text="✗  "..initMsg; _step.TextColor3=Color3.fromRGB(255,100,100)
            _setHint("Retrying...",Color3.fromRGB(255,150,80)); task.wait(3)
            initOk,initMsg=_kaInit()
            if not initOk then
                ShowInfo("Retry failed — showing input")
                _step.Text="⚠ Can't reach KeyAuth"; _step.TextColor3=Color3.fromRGB(255,120,0)
                _setHint("Enter key manually",Color3.fromRGB(255,180,80))
                _showInput(); return
            end
        end
        _step.Text="✦  Connected"; _step.TextColor3=Color3.fromRGB(100,255,160)
        ShowInfo("Connected. Checking saved key...")
        task.wait(0.4)
        if _saved~="" then
            _setHint("⟳  Checking saved key...",Color3.fromRGB(180,160,255))
            _validate(_saved)
        else
            _showInput()
        end
    end)

    while not _keyPassed do task.wait(0.05) end
end

ShowInfo("Key gate passed. Loading mobile hub...")

-- ══════════════════════════════════════════
--  MOBILE BOOT ANIMATION (ScreenGui)
-- ══════════════════════════════════════════
local function PlayBoot()
    local bootGui = Instance.new("ScreenGui")
    bootGui.Name = "TravHubBoot"
    bootGui.DisplayOrder = 9998
    bootGui.ResetOnSpawn = false
    pcall(function() bootGui.Parent = LocalPlayer.PlayerGui end)
    
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1,0,1,0)
    bg.BackgroundColor3 = Color3.new(0,0,0)
    bg.BackgroundTransparency = 1
    bg.BorderSizePixel = 0
    bg.Parent = bootGui
    
    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0,400,0,220)
    panel.Position = UDim2.new(0.5,-200,0.5,-110)
    panel.BackgroundColor3 = AME.deep
    panel.BackgroundTransparency = 1
    panel.BorderSizePixel = 0
    panel.Parent = bootGui
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = AME.mid
    stroke.Thickness = 2
    stroke.Transparency = 1
    stroke.Parent = panel
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1,0,0,60)
    title.Position = UDim2.new(0,0,0.5,-80)
    title.BackgroundTransparency = 1
    title.Text = "TRAV HUB · DNG"
    title.TextColor3 = AME.bright
    title.TextSize = 36
    title.Font = Enum.Font.GothamBold
    title.TextTransparency = 1
    title.Parent = panel
    
    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1,0,0,30)
    sub.Position = UDim2.new(0,0,0.5,-20)
    sub.BackgroundTransparency = 1
    sub.Text = "Mobile Edition  ·  Delta Compatible"
    sub.TextColor3 = AME.light
    sub.TextSize = 12
    sub.Font = Enum.Font.Gotham
    sub.TextTransparency = 1
    sub.Parent = panel
    
    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(0,280,0,4)
    barBg.Position = UDim2.new(0.5,-140,0.5,40)
    barBg.BackgroundColor3 = AME.dark
    barBg.BackgroundTransparency = 1
    barBg.BorderSizePixel = 0
    barBg.Parent = panel
    
    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new(0,0,1,0)
    barFill.BackgroundColor3 = AME.bright
    barFill.BackgroundTransparency = 1
    barFill.BorderSizePixel = 0
    barFill.Parent = barBg
    
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1,0,0,20)
    status.Position = UDim2.new(0,0,0.5,55)
    status.BackgroundTransparency = 1
    status.Text = ""
    status.TextColor3 = AME.glow
    status.TextSize = 11
    status.Font = Enum.Font.Gotham
    status.TextTransparency = 1
    status.Parent = panel
    
    -- Fade in
    for i = 0, 20 do
        local t = i/20
        bg.BackgroundTransparency = 1 - t*0.85
        panel.BackgroundTransparency = 1 - t*0.9
        stroke.Transparency = 1 - t
        title.TextTransparency = 1 - t
        sub.TextTransparency = 1 - t
        barBg.BackgroundTransparency = 1 - t
        barFill.BackgroundTransparency = 1 - t
        status.TextTransparency = 1 - t
        task.wait(0.02)
    end
    
    -- Progress
    local steps = {"Initializing ESP...","Loading features...","Configuring safety...","Optimizing for mobile...","✦  Ready  ✦"}
    for idx, msg in ipairs(steps) do
        status.Text = msg
        local target = idx/#steps
        TweenService:Create(barFill, TweenInfo.new(0.4, Enum.EasingStyle.Sine), {Size = UDim2.new(target,0,1,0)}):Play()
        task.wait(0.5)
    end
    
    task.wait(0.3)
    
    -- Fade out
    for i = 0, 15 do
        local t = i/15
        bg.BackgroundTransparency = 0.15 + t*0.85
        panel.BackgroundTransparency = 0.1 + t*0.9
        stroke.Transparency = t
        title.TextTransparency = t
        sub.TextTransparency = t
        barBg.BackgroundTransparency = t
        barFill.BackgroundTransparency = t
        status.TextTransparency = t
        task.wait(0.02)
    end
    
    pcall(function() bootGui:Destroy() end)
end
Safe(PlayBoot)

-- ══════════════════════════════════════════
--  RAYFIELD LOADER
-- ══════════════════════════════════════════
ShowInfo("Loading Rayfield...")
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name="TravHub DNG Mobile  ✦  Delivery Not Guaranteed",
    Icon=0, LoadingTitle="TravHub DNG Mobile v1.0",
    LoadingSubtitle="Delta Edition",
    Theme="Amethyst",
    DisableRayfieldPrompts=true, DisableBuildWarnings=true,
    ConfigurationSaving={Enabled=true,FolderName="TravHub_DNG_Mobile",FileName="Config_v1"},
    KeySystem=false,
})

-- ══════════════════════════════════════════
--  STATE & ANTI-DETECTION
-- ══════════════════════════════════════════
local S = {
    -- ESP (Highlight-based)
    PackageESP = false,
    DeliveryESP = false,
    NPCHighlight = false,
    VehicleESP = false,
    ESPDistance = 500,
    ShowLabels = true,
    
    -- Movement (with humanization)
    SpeedEnabled = false,
    SpeedValue = 16,
    JumpEnabled = false,
    JumpValue = 50,
    Humanize = true,
    
    -- Auto Features
    AutoCollect = false,
    CollectDelay = 0.3,
    
    -- Teleport
    SafeTeleport = true,
}

-- Anti-detection: Randomize timing
local function RandomDelay(base)
    return base + (math.random(-50, 50) / 1000)
end

-- ══════════════════════════════════════════
--  MOBILE ESP (Highlight + BillboardGui)
-- ══════════════════════════════════════════
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "TravHubESP"
ESPFolder.Parent = Workspace

local ESPObjects = {}

local function IsPackage(obj)
    if not obj:IsA("Model") and not obj:IsA("Part") then return false end
    local name = obj.Name:lower()
    return name:find("package") or name:find("parcel") or name:find("box") or 
           name:find("delivery") or name:find("crate") or name:find("item")
end

local function IsDeliveryZone(obj)
    if not obj:IsA("Part") and not obj:IsA("Model") then return false end
    local name = obj.Name:lower()
    return name:find("delivery") or name:find("dropoff") or name:find("drop") or
           name:find("goal") or name:find("destination") or name:find("zone")
end

local function IsVehicle(obj)
    if not obj:IsA("Model") then return false end
    local name = obj.Name:lower()
    return (name:find("car") or name:find("truck") or name:find("van") or 
            name:find("vehicle") or name:find("bike")) and obj:FindFirstChild("VehicleSeat")
end

local function CreateESPHighlight(obj, color, icon, objType)
    if ESPObjects[obj] then return end
    
    -- Highlight
    local highlight = Instance.new("Highlight")
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0.2
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    
    -- BillboardGui for label
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = S.ESPDistance
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0.6, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.5
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextSize = 14
    label.Font = Enum.Font.GothamBold
    label.Text = icon .. " " .. obj.Name
    label.Parent = billboard
    
    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0.4, 0)
    distLabel.Position = UDim2.new(0, 0, 0.6, 0)
    distLabel.BackgroundTransparency = 1
    distLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    distLabel.TextStrokeTransparency = 0.5
    distLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    distLabel.TextSize = 11
    distLabel.Font = Enum.Font.Gotham
    distLabel.Text = ""
    distLabel.Parent = billboard
    
    -- Attach to object
    if obj:IsA("Part") then
        highlight.Parent = obj
        billboard.Adornee = obj
        billboard.Parent = obj
    elseif obj:IsA("Model") then
        local primary = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
        if primary then
            highlight.Parent = obj
            billboard.Adornee = primary
            billboard.Parent = primary
        end
    end
    
    ESPObjects[obj] = {
        highlight = highlight,
        billboard = billboard,
        label = label,
        distLabel = distLabel,
        type = objType,
        lastUpdate = 0
    }
end

local function UpdateESP()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    
    local now = tick()
    
    -- Clean up removed objects
    for obj, esp in pairs(ESPObjects) do
        if not obj.Parent then
            pcall(function() esp.highlight:Destroy() end)
            pcall(function() esp.billboard:Destroy() end)
            ESPObjects[obj] = nil
        end
    end
    
    -- Update existing ESP
    for obj, esp in pairs(ESPObjects) do
        local shouldShow = false
        if esp.type == "package" and S.PackageESP then shouldShow = true
        elseif esp.type == "delivery" and S.DeliveryESP then shouldShow = true
        elseif esp.type == "vehicle" and S.VehicleESP then shouldShow = true
        elseif esp.type == "npc" and S.NPCHighlight then shouldShow = true end
        
        if shouldShow then
            local pos
            if obj:IsA("Part") then pos = obj.Position
            elseif obj:IsA("Model") then
                local p = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                if p then pos = p.Position end
            end
            
            if pos then
                local dist = (myRoot.Position - pos).Magnitude
                if dist <= S.ESPDistance then
                    esp.highlight.Enabled = true
                    esp.billboard.Enabled = S.ShowLabels
                    
                    -- Throttle distance updates (every 0.5s)
                    if now - esp.lastUpdate > 0.5 then
                        esp.distLabel.Text = mfloor(dist) .. "m"
                        esp.lastUpdate = now
                    end
                else
                    esp.highlight.Enabled = false
                    esp.billboard.Enabled = false
                end
            else
                esp.highlight.Enabled = false
                esp.billboard.Enabled = false
            end
        else
            esp.highlight.Enabled = false
            esp.billboard.Enabled = false
        end
    end
end

local function ScanForObjects()
    if not S.PackageESP and not S.DeliveryESP and not S.VehicleESP then return end
    
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if not ESPObjects[obj] then
            if S.PackageESP and IsPackage(obj) then
                CreateESPHighlight(obj, Color3.fromRGB(100, 255, 100), "📦", "package")
            elseif S.DeliveryESP and IsDeliveryZone(obj) then
                CreateESPHighlight(obj, Color3.fromRGB(255, 200, 50), "🎯", "delivery")
            elseif S.VehicleESP and IsVehicle(obj) then
                CreateESPHighlight(obj, Color3.fromRGB(100, 200, 255), "🚗", "vehicle")
            end
        end
    end
end

-- ══════════════════════════════════════════
--  NPC HIGHLIGHT
-- ══════════════════════════════════════════
local function UpdateNPCHighlight()
    if not S.NPCHighlight then
        -- Remove all NPC highlights
        for obj, esp in pairs(ESPObjects) do
            if esp.type == "npc" then
                pcall(function() esp.highlight:Destroy() end)
                pcall(function() esp.billboard:Destroy() end)
                ESPObjects[obj] = nil
            end
        end
        return
    end
    
    for _, npc in ipairs(Workspace:GetDescendants()) do
        if npc:IsA("Model") and npc:FindFirstChild("Humanoid") then
            if not Players:GetPlayerFromCharacter(npc) and not ESPObjects[npc] then
                CreateESPHighlight(npc, Color3.fromRGB(255, 150, 50), "🧍", "npc")
            end
        end
    end
end

-- ══════════════════════════════════════════
--  HUMANIZED MOVEMENT
-- ══════════════════════════════════════════
local function UpdateMovement()
    local char = LocalPlayer.Character
    if not char then return end
    
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    
    local targetSpeed = S.SpeedEnabled and S.SpeedValue or 16
    local targetJump = S.JumpEnabled and S.JumpValue or 50
    
    if S.Humanize then
        TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Sine), {WalkSpeed = targetSpeed}):Play()
        TweenService:Create(humanoid, TweenInfo.new(0.3, Enum.EasingStyle.Sine), {JumpPower = targetJump}):Play()
    else
        humanoid.WalkSpeed = targetSpeed
        humanoid.JumpPower = targetJump
    end
end

-- ══════════════════════════════════════════
--  AUTO COLLECT (Rate-Limited)
-- ══════════════════════════════════════════
local lastCollectTime = 0

local function AutoCollectPackages()
    if not S.AutoCollect then return end
    
    local now = tick()
    if now - lastCollectTime < S.CollectDelay then return end
    
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if IsPackage(obj) then
            local pos
            if obj:IsA("Part") then
                pos = obj.Position
            elseif obj:IsA("Model") then
                local primary = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                if primary then pos = primary.Position end
            end
            
            if pos and (root.Position - pos).Magnitude <= 12 then
                if obj:IsA("Part") then
                    local cd = obj:FindFirstChild("ClickDetector")
                    if cd and fireclickdetector then
                        pcall(function() fireclickdetector(cd) end)
                        lastCollectTime = now
                        task.wait(RandomDelay(S.CollectDelay))
                        return
                    end
                    
                    if firetouchinterest then
                        pcall(function()
                            firetouchinterest(obj, root, 0)
                            task.wait(0.05)
                            firetouchinterest(obj, root, 1)
                        end)
                        lastCollectTime = now
                        task.wait(RandomDelay(S.CollectDelay))
                        return
                    end
                end
            end
        end
    end
end

-- ══════════════════════════════════════════
--  SAFE TELEPORT
-- ══════════════════════════════════════════
local isTeleporting = false

local function SafeTeleportTo(targetPos)
    if isTeleporting then
        Rayfield:Notify({Title="Teleport",Content="Already teleporting!",Duration=2})
        return
    end
    
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    isTeleporting = true
    
    if S.SafeTeleport then
        local startPos = root.Position
        local distance = (targetPos - startPos).Magnitude
        local steps = math.clamp(math.floor(distance / 20), 5, 30)
        
        for i = 1, steps do
            local alpha = i / steps
            local newPos = startPos:Lerp(targetPos, alpha)
            pcall(function()
                root.CFrame = CFrame.new(newPos)
            end)
            task.wait(0.03)
        end
    else
        pcall(function()
            root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
        end)
    end
    
    isTeleporting = false
end

local function TeleportToNearest(objectType)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then 
        Rayfield:Notify({Title="Teleport",Content="Character not found!",Duration=3})
        return 
    end
    
    local nearest, nearestDist = nil, mhuge
    
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local isTarget = false
        if objectType == "package" then
            isTarget = IsPackage(obj)
        elseif objectType == "delivery" then
            isTarget = IsDeliveryZone(obj)
        elseif objectType == "vehicle" then
            isTarget = IsVehicle(obj)
        end
        
        if isTarget then
            local pos
            if obj:IsA("Part") then
                pos = obj.Position
            elseif obj:IsA("Model") then
                local primary = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                if primary then pos = primary.Position end
            end
            
            if pos then
                local dist = (root.Position - pos).Magnitude
                if dist < nearestDist then
                    nearest = pos
                    nearestDist = dist
                end
            end
        end
    end
    
    if nearest then
        SafeTeleportTo(nearest)
        Rayfield:Notify({Title="Teleport",Content="Teleporting " .. mfloor(nearestDist) .. "m",Duration=2})
    else
        Rayfield:Notify({Title="Teleport",Content="No " .. objectType .. " found!",Duration=3})
    end
end

-- ══════════════════════════════════════════
--  RENDER LOOPS
-- ══════════════════════════════════════════
local scanTimer = 0
local updateTimer = 0
local npcTimer = 0

RunService.RenderStepped:Connect(function(dt)
    -- Throttle scanning (every 2 seconds)
    scanTimer = scanTimer + dt
    if scanTimer >= 2 then
        scanTimer = 0
        ScanForObjects()
    end
    
    -- Update ESP (every frame but throttled internally)
    updateTimer = updateTimer + dt
    if updateTimer >= 0.1 then
        updateTimer = 0
        UpdateESP()
    end
    
    -- Update NPCs (every 3 seconds)
    npcTimer = npcTimer + dt
    if npcTimer >= 3 then
        npcTimer = 0
        UpdateNPCHighlight()
    end
end)

RunService.Heartbeat:Connect(function()
    UpdateMovement()
    AutoCollectPackages()
end)

-- ══════════════════════════════════════════
--  UI TABS (Mobile-Optimized)
-- ══════════════════════════════════════════

-- ESP Tab
local ESPTab = Window:CreateTab("👁️ ESP", 4483362458)

ESPTab:CreateSection("Detection")
ESPTab:CreateToggle({
    Name = "📦 Package ESP",
    CurrentValue = false,
    Flag = "PackageESP",
    Callback = function(v)
        S.PackageESP = v
        if v then ScanForObjects() end
    end
})

ESPTab:CreateToggle({
    Name = "🎯 Delivery Zone ESP",
    CurrentValue = false,
    Flag = "DeliveryESP",
    Callback = function(v)
        S.DeliveryESP = v
        if v then ScanForObjects() end
    end
})

ESPTab:CreateToggle({
    Name = "🚗 Vehicle ESP",
    CurrentValue = false,
    Flag = "VehicleESP",
    Callback = function(v)
        S.VehicleESP = v
        if v then ScanForObjects() end
    end
})

ESPTab:CreateToggle({
    Name = "💡 Highlight NPCs",
    CurrentValue = false,
    Flag = "NPCHighlight",
    Callback = function(v)
        S.NPCHighlight = v
        UpdateNPCHighlight()
    end
})

ESPTab:CreateToggle({
    Name = "Show Labels",
    CurrentValue = true,
    Flag = "ShowLabels",
    Callback = function(v)
        S.ShowLabels = v
    end
})

ESPTab:CreateSlider({
    Name = "ESP Distance",
    Range = {50, 1500},
    Increment = 50,
    Suffix = " studs",
    CurrentValue = 500,
    Flag = "ESPDistance",
    Callback = function(v)
        S.ESPDistance = v
    end
})

-- Movement Tab
local MoveTab = Window:CreateTab("🏃 Movement", 4483362458)

MoveTab:CreateSection("Speed Control")
MoveTab:CreateToggle({
    Name = "Enable Custom Speed",
    CurrentValue = false,
    Flag = "SpeedEnabled",
    Callback = function(v)
        S.SpeedEnabled = v
        UpdateMovement()
    end
})

MoveTab:CreateSlider({
    Name = "Speed Value",
    Range = {16, 150},
    Increment = 1,
    CurrentValue = 16,
    Flag = "SpeedValue",
    Callback = function(v)
        S.SpeedValue = v
    end
})

MoveTab:CreateSection("Jump Control")
MoveTab:CreateToggle({
    Name = "Enable Custom Jump",
    CurrentValue = false,
    Flag = "JumpEnabled",
    Callback = function(v)
        S.JumpEnabled = v
        UpdateMovement()
    end
})

MoveTab:CreateSlider({
    Name = "Jump Power",
    Range = {50, 200},
    Increment = 5,
    CurrentValue = 50,
    Flag = "JumpValue",
    Callback = function(v)
        S.JumpValue = v
    end
})

MoveTab:CreateSection("Anti-Detection")
MoveTab:CreateToggle({
    Name = "🛡️ Humanized Movement",
    CurrentValue = true,
    Flag = "Humanize",
    Callback = function(v)
        S.Humanize = v
    end
})

-- Auto Tab
local AutoTab = Window:CreateTab("🤖 Auto", 4483362458)

AutoTab:CreateSection("Auto Collection")
AutoTab:CreateToggle({
    Name = "Enable Auto Collect",
    CurrentValue = false,
    Flag = "AutoCollect",
    Callback = function(v)
        S.AutoCollect = v
        if v then
            Rayfield:Notify({Title="Auto Collect",Content="Walk near packages!",Duration=3})
        end
    end
})

AutoTab:CreateSlider({
    Name = "Collection Delay",
    Range = {0.1, 2.0},
    Increment = 0.1,
    Suffix = " sec",
    CurrentValue = 0.3,
    Flag = "CollectDelay",
    Callback = function(v)
        S.CollectDelay = v
    end
})

AutoTab:CreateLabel("⚠️ Higher delay = safer")
AutoTab:CreateLabel("Works within 12 studs")

-- Teleport Tab
local TPTab = Window:CreateTab("📍 Teleport", 4483362458)

TPTab:CreateSection("Quick Teleports")
TPTab:CreateButton({
    Name = "📦 TP to Package",
    Callback = function()
        TeleportToNearest("package")
    end
})

TPTab:CreateButton({
    Name = "🎯 TP to Delivery",
    Callback = function()
        TeleportToNearest("delivery")
    end
})

TPTab:CreateButton({
    Name = "🚗 TP to Vehicle",
    Callback = function()
        TeleportToNearest("vehicle")
    end
})

TPTab:CreateSection("Safety")
TPTab:CreateToggle({
    Name = "🛡️ Safe Teleport",
    CurrentValue = true,
    Flag = "SafeTeleport",
    Callback = function(v)
        S.SafeTeleport = v
    end
})

TPTab:CreateLabel("Safe: Gradual movement")
TPTab:CreateLabel("⚠️ Can still be detected")

-- Info Tab
local InfoTab = Window:CreateTab("ℹ️ Info", 4483362458)

InfoTab:CreateSection("TravHub DNG Mobile")
InfoTab:CreateLabel("v1.0 · Delta Edition")
InfoTab:CreateLabel("Mobile-Optimized ESP")
InfoTab:CreateLabel("")

InfoTab:CreateSection("Features")
InfoTab:CreateLabel("✦ Highlight-Based ESP")
InfoTab:CreateLabel("✦ BillboardGui Labels")
InfoTab:CreateLabel("✦ Touch-Friendly UI")
InfoTab:CreateLabel("✦ Performance Optimized")
InfoTab:CreateLabel("✦ Anti-Detection")

InfoTab:CreateSection("Mobile Tips")
InfoTab:CreateLabel("1. Lower ESP distance on mobile")
InfoTab:CreateLabel("2. Disable labels for FPS boost")
InfoTab:CreateLabel("3. Use humanized movement")
InfoTab:CreateLabel("4. Higher delays = safer")

InfoTab:CreateSection("Support")
InfoTab:CreateLabel("Discord: discord.gg/W2jQ87my")
InfoTab:CreateLabel("Made by Trav")

-- Load and notify
Rayfield:LoadConfiguration()
Rayfield:Notify({Title="TravHub DNG Mobile ✦",Content="Loaded for Delta! 🚚",Duration=4})
ShowInfo("Mobile hub loaded successfully.")

-- end xpcall wrapper
end, function(err) return debug.traceback(err,2) end)

if not _ok then
    warn("[TravHub DNG Mobile FATAL]\n"..tostring(_err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{
            Title="⚠ TravHub DNG Crashed",
            Text=tostring(_err):sub(1,140),
            Duration=15,
        })
    end)
end
