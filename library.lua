-- SleekUI Module -- Modern, mobile-friendly UI library for Roblox -- Features: Button, Toggle, TextBox, Dropdown, MultiDropdown, Slider, ColorPicker -- Mobile support: optional open button -- Smooth dragging, rounded corners, soft shadow, theme support -- Usage: -- local SleekUI = require(path.to.SleekUI) -- local ui = SleekUI:Init(playerGui or screenGui, {Theme = "dark", MobileOpenButton = true}) -- local btn = ui:CreateButton({Text = "Test", Size = UDim2.new(0,120,0,36), Position = UDim2.new(0.5,-60,0.2,0), OnClick = function() print("clicked") end})

local TweenService = game:GetService("TweenService") local UserInputService = game:GetService("UserInputService") local Players = game:GetService("Players") local RunService = game:GetService("RunService")

local SleekUI = {} SleekUI.__index = SleekUI

-- Default themes local THEMES = { dark = { Background = Color3.fromRGB(28,28,30), Accent = Color3.fromRGB(88,101,242), PrimaryText = Color3.fromRGB(235,235,240), SecondaryText = Color3.fromRGB(170,170,180), Shadow = Color3.fromRGB(0,0,0), Element = Color3.fromRGB(40,40,44), }, light = { Background = Color3.fromRGB(245,245,247), Accent = Color3.fromRGB(66,133,244), PrimaryText = Color3.fromRGB(20,20,20), SecondaryText = Color3.fromRGB(90,90,95), Shadow = Color3.fromRGB(0,0,0), Element = Color3.fromRGB(255,255,255), } }

local function tnew(class, props) local inst = Instance.new(class) if props then for k,v in pairs(props) do pcall(function() inst[k] = v end) end end return inst end

local function applyRound(frame, radius) radius = radius or UDim.new(0,8) local uc = frame:FindFirstChildOfClass("UICorner") or tnew("UICorner") uc.Parent = frame uc.CornerRadius = radius end

local function createShadow(parent, sizeOffset) sizeOffset = sizeOffset or Vector2.new(8,8) local shadow = tnew("Frame") shadow.Name = "_SleekShadow" shadow.AnchorPoint = parent.AnchorPoint shadow.Position = parent.Position + UDim2.new(0, sizeOffset.X/2, 0, sizeOffset.Y/2) shadow.Size = parent.Size + UDim2.new(0, sizeOffset.X, 0, sizeOffset.Y) shadow.BackgroundTransparency = 0.85 shadow.BorderSizePixel = 0 shadow.ZIndex = parent.ZIndex - 1 shadow.Parent = parent.Parent applyRound(shadow, UDim.new(0, math.clamp(sizeOffset.X/2, 4, 64))) -- dynamic color handled by parent library return shadow end

local function makeDraggable(frame, handle) handle = handle or frame local dragging = false local dragInput, dragStart, startPos

handle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

handle.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging and dragStart and startPos then
        local delta = input.Position - dragStart
        local parentSize = frame.Parent.AbsoluteSize
        local absX = startPos.X.Offset + delta.X
        local absY = startPos.Y.Offset + delta.Y
        -- clamp to screen
        absX = math.clamp(absX, 0, parentSize.X - frame.AbsoluteSize.X)
        absY = math.clamp(absY, 0, parentSize.Y - frame.AbsoluteSize.Y)
        frame.Position = UDim2.new(0, absX, 0, absY)
    end
end)

end

-- Utility: tween helper local function tween(instance, props, time, style, direction) local info = TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out) local t = TweenService:Create(instance, info, props) t:Play() return t end

-- Create core UI container function SleekUI:Init(parent, opts) opts = opts or {} local self = setmetatable({}, SleekUI) self.Parent = parent or (Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui")) self.ThemeName = opts.Theme or "dark" self.Theme = opts.Theme and THEMES[opts.Theme] or THEMES.dark self.ZIndex = opts.ZIndex or 2 self.MobileOpenButton = opts.MobileOpenButton ~= false -- default true self.Modal = tnew("ScreenGui") self.Modal.Name = opts.ScreenName or "SleekUI" self.Modal.ResetOnSpawn = false self.Modal.Parent = self.Parent

-- root container
self.Root = tnew("Frame", {
    Name = "SleekUI_Root",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5,0,0.5,0),
    Size = UDim2.new(0,520,0,360),
    BackgroundColor3 = self.Theme.Background,
    BorderSizePixel = 0,
    ZIndex = self.ZIndex,
})
self.Root.Parent = self.Modal
applyRound(self.Root, UDim.new(0,12))

-- shadow
local shadow = createShadow(self.Root, Vector2.new(14,14))
shadow.BackgroundColor3 = Color3.new(0,0,0)
shadow.BackgroundTransparency = 0.86

-- header
local header = tnew("Frame", {Name = "Header", Parent = self.Root, Size = UDim2.new(1,0,0,44), BackgroundTransparency = 1})
local title = tnew("TextLabel", {Parent = header, Size = UDim2.new(1,-10,1,0), Position = UDim2.new(0,8,0,0), BackgroundTransparency = 1, Text = opts.Title or "SleekUI", TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.GothamSemibold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left})

makeDraggable(self.Root, header)

-- content area
local content = tnew("ScrollingFrame", {Name = "Content", Parent = self.Root, Position = UDim2.new(0,12,0,56), Size = UDim2.new(1,-24,1,-68), BackgroundTransparency = 1, CanvasSize = UDim2.new(0,0,0,0), ScrollBarThickness = 6})
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.ScrollBarImageColor3 = self.Theme.Accent

self.Content = content
self.Root.Size = opts.Size or self.Root.Size

-- mobile open button
if self.MobileOpenButton and UserInputService.TouchEnabled then
    local openBtn = tnew("ImageButton", {Name = "OpenSleekUI", Parent = self.Modal, Size = UDim2.new(0,56,0,56), Position = UDim2.new(1,-72,1,-96), BackgroundColor3 = self.Theme.Accent, AutoButtonColor = false, ZIndex = self.ZIndex+1})
    applyRound(openBtn, UDim.new(0,14))
    local icon = tnew("TextLabel", {Parent = openBtn, Text = "≡", BackgroundTransparency = 1, Size = UDim2.new(1,1,1,1), TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 28})
    openBtn.MouseButton1Click:Connect(function()
        local visible = self.Root.Visible
        self.Root.Visible = not visible
    end)
    -- start hidden on mobile
    self.Root.Visible = false
end

-- store components
self._components = {}
return self

end

-- internal element helper function SleekUI:_makeBaseElement(props) local frame = tnew("Frame", { Name = props.Name or "Element", Parent = self.Content, Size = props.Size or UDim2.new(1,0,0,40), BackgroundColor3 = props.ElementColor or self.Theme.Element, BorderSizePixel = 0, }) applyRound(frame, UDim.new(0,8)) frame.LayoutOrder = #self._components + 1 frame.Padding = props.Padding or 8 frame.ZIndex = self.ZIndex -- shadow per element local sh = createShadow(frame, Vector2.new(6,6)) sh.BackgroundColor3 = self.Theme.Shadow sh.BackgroundTransparency = 0.88 sh.ZIndex = frame.ZIndex - 1 return frame end

-- Button function SleekUI:CreateButton(opts) opts = opts or {} local frame = self:_makeBaseElement({Name = opts.Name or "Button", Size = opts.Size}) frame.BackgroundColor3 = opts.BackgroundColor or self.Theme.Element local label = tnew("TextLabel", {Parent = frame, Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, Text = opts.Text or "Button", TextColor3 = self.Theme.PrimaryText, Font = opts.Font or Enum.Font.Gotham, TextSize = opts.TextSize or 16})

-- press animation
local btn = tnew("TextButton", {Parent = frame, Size = UDim2.new(1,1,1,1), BackgroundTransparency = 1, Text = ""})
btn.MouseButton1Click:Connect(function()
    tween(frame, {BackgroundColor3 = (opts.HoverColor or self.Theme.Accent)}, 0.12)
    delay(0.12, function() tween(frame, {BackgroundColor3 = opts.BackgroundColor or self.Theme.Element}, 0.18) end)
    if opts.OnClick then
        pcall(opts.OnClick)
    end
end)

table.insert(self._components, frame)
return frame

end

-- Toggle function SleekUI:CreateToggle(opts) opts = opts or {} local frame = self:_makeBaseElement({Name = opts.Name or "Toggle", Size = opts.Size}) local label = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0.7,0,1,0), BackgroundTransparency = 1, Text = opts.Text or "Toggle", TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left}) local sw = tnew("Frame", {Parent = frame, Size = UDim2.new(0,44,0,24), AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-12,0.5,0), BackgroundColor3 = Color3.fromRGB(170,170,170)}) applyRound(sw, UDim.new(0,12)) local knob = tnew("Frame", {Parent = sw, Size = UDim2.new(0,20,0,20), Position = UDim2.new(0,2,0.5,-10), BackgroundColor3 = Color3.new(1,1,1)}) applyRound(knob, UDim.new(0,10)) local state = false

local function update(instant)
    if state then
        tween(sw, {BackgroundColor3 = opts.OnColor or self.Theme.Accent}, instant and 0 or 0.18)
        tween(knob, {Position = UDim2.new(1,-22,0.5,-10)}, instant and 0 or 0.18)
    else
        tween(sw, {BackgroundColor3 = Color3.fromRGB(160,160,160)}, instant and 0 or 0.18)
        tween(knob, {Position = UDim2.new(0,2,0.5,-10)}, instant and 0 or 0.18)
    end
end

local btn = tnew("TextButton", {Parent = frame, BackgroundTransparency = 1, Size = UDim2.new(1,0,1,0), Text = ""})
btn.MouseButton1Click:Connect(function()
    state = not state
    update()
    if opts.OnToggle then pcall(opts.OnToggle, state) end
end)

update(true)
table.insert(self._components, frame)
return {
    Frame = frame,
    Get = function() return state end,
    Set = function(v) state = not not v; update(true) end
}

end

-- TextBox function SleekUI:CreateTextBox(opts) opts = opts or {} local frame = self:_makeBaseElement({Name = opts.Name or "TextBox", Size = opts.Size or UDim2.new(1,0,0,44)}) local box = tnew("TextBox", {Parent = frame, Size = UDim2.new(1,-12,1,-12), Position = UDim2.new(0,6,0,6), BackgroundTransparency = 1, Text = opts.Placeholder or "", PlaceholderColor3 = self.Theme.SecondaryText, TextColor3 = self.Theme.PrimaryText, ClearTextOnFocus = false, Font = opts.Font or Enum.Font.Gotham, TextSize = opts.TextSize or 14}) box.FocusLost:Connect(function(enter) if enter and opts.OnSubmit then pcall(opts.OnSubmit, box.Text) end end) table.insert(self._components, frame) return box end

-- Dropdown function SleekUI:CreateDropdown(opts) opts = opts or {} local frame = self:_makeBaseElement({Name = opts.Name or "Dropdown", Size = opts.Size or UDim2.new(1,0,0,40)}) local label = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0.7,0,1,0), BackgroundTransparency = 1, Text = opts.Placeholder or "Select...", TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left}) local arrow = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0,24,1,0), AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-12,0.5,0), BackgroundTransparency = 1, Text = "▾", TextSize = 18, Font = Enum.Font.Gotham, TextColor3 = self.Theme.SecondaryText})

local expanded = false
local options = opts.Options or {}
local list = tnew("Frame", {Name = "Options", Parent = self.Modal, Size = UDim2.new(frame.AbsoluteSize.X,0,0,0), BackgroundTransparency = 1})
local layout = tnew("UIListLayout", {Parent = list, Padding = UDim.new(0,6)})

local function rebuild()
    for i,v in pairs(list:GetChildren()) do if v:IsA("GuiObject") and v.Name ~= "_bg" then v:Destroy() end end
    local height = 0
    for i,opt in ipairs(options) do
        local it = tnew("TextButton", {Parent = list, Size = UDim2.new(0,frame.AbsoluteSize.X - 20,0,36), BackgroundColor3 = self.Theme.Element, BorderSizePixel = 0, Text = opt, AutoButtonColor = false})
        applyRound(it, UDim.new(0,8))
        local lab = tnew("TextLabel", {Parent = it, Size = UDim2.new(1,1,1,0), BackgroundTransparency = 1, Text = opt, TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 14})
        it.MouseButton1Click:Connect(function()
            label.Text = opt
            expanded = false
            list.Visible = false
            if opts.OnSelect then pcall(opts.OnSelect, opt) end
        end)
        height = height + 42
    end
    list.Size = UDim2.new(0, frame.AbsoluteSize.X, 0, height)
    list.Position = frame.AbsolutePosition + Vector2.new(0, frame.AbsoluteSize.Y + 6)
end

frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(rebuild)
frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() if expanded then list.Position = frame.AbsolutePosition + Vector2.new(0, frame.AbsoluteSize.Y + 6) end end)

local btn = tnew("TextButton", {Parent = frame, Size = UDim2.new(1,1,1,1), BackgroundTransparency = 1, Text = ""})
btn.MouseButton1Click:Connect(function()
    expanded = not expanded
    list.Visible = expanded
    if expanded then
        rebuild()
    end
end)

list.Visible = false
table.insert(self._components, frame)
return {
    Frame = frame,
    SetOptions = function(newOpts) options = newOpts; rebuild() end,
    Set = function(val) label.Text = val end,
    Get = function() return label.Text end
}

end

-- MultiDropdown (select multiple) function SleekUI:CreateMultiDropdown(opts) opts = opts or {} local frame = self:_makeBaseElement({Name = opts.Name or "MultiDropdown", Size = opts.Size or UDim2.new(1,0,0,48)}) local label = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0.7,0,1,0), BackgroundTransparency = 1, Text = opts.Placeholder or "Select...", TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left}) local pills = tnew("Frame", {Parent = frame, Size = UDim2.new(1,-12,1,-12), Position = UDim2.new(0,6,0,6), BackgroundTransparency = 1}) local options = opts.Options or {} local selected = {}

local function updateLabel()
    local keys = {}
    for k,_ in pairs(selected) do table.insert(keys, k) end
    if #keys == 0 then
        label.Text = opts.Placeholder or "Select..."
    else
        label.Text = table.concat(keys, ", ")
    end
end

-- expand list (re-use Dropdown style)
local list = tnew("Frame", {Name = "Options", Parent = self.Modal, Size = UDim2.new(0,frame.AbsoluteSize.X,0,0), BackgroundTransparency = 1})
local function rebuild()
    for i,v in pairs(list:GetChildren()) do if v:IsA("GuiObject") and v.Name ~= "_bg" then v:Destroy() end end
    local height = 0
    for i,opt in ipairs(options) do
        local it = tnew("TextButton", {Parent = list, Size = UDim2.new(0,frame.AbsoluteSize.X - 20,0,36), BackgroundColor3 = self.Theme.Element, BorderSizePixel = 0, Text = "", AutoButtonColor = false})
        applyRound(it, UDim.new(0,8))
        local lab = tnew("TextLabel", {Parent = it, Size = UDim2.new(0.7,1,1,0), BackgroundTransparency = 1, Text = opt, TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left})
        local cb = tnew("TextLabel", {Parent = it, Size = UDim2.new(0,24,0,24), AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-12,0.5,0), BackgroundColor3 = Color3.fromRGB(200,200,200), Text = "", BorderSizePixel = 0})
        applyRound(cb, UDim.new(0,6))
        it.MouseButton1Click:Connect(function()
            if selected[opt] then selected[opt] = nil else selected[opt] = true end
            cb.BackgroundColor3 = selected[opt] and (opts.CheckColor or self.Theme.Accent) or Color3.fromRGB(200,200,200)
            updateLabel()
            if opts.OnChange then pcall(opts.OnChange, selected) end
        end)
        height = height + 42
    end
    list.Size = UDim2.new(0, frame.AbsoluteSize.X, 0, height)
    list.Position = frame.AbsolutePosition + Vector2.new(0, frame.AbsoluteSize.Y + 6)
end

local expanded = false
local btn = tnew("TextButton", {Parent = frame, Size = UDim2.new(1,1,1,1), BackgroundTransparency = 1, Text = ""})
btn.MouseButton1Click:Connect(function()
    expanded = not expanded
    list.Visible = expanded
    if expanded then rebuild() end
end)

list.Visible = false
table.insert(self._components, frame)

return {
    Frame = frame,
    GetSelected = function() return selected end,
    SetOptions = function(newOpts) options = newOpts; rebuild() end
}

end

-- Slider function SleekUI:CreateSlider(opts) opts = opts or {} local min = opts.Min or 0 local max = opts.Max or 100 local step = opts.Step or 1 local value = opts.Value or min

local frame = self:_makeBaseElement({Name = opts.Name or "Slider", Size = opts.Size or UDim2.new(1,0,0,56)})
local label = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0.6,0,0,24), Position = UDim2.new(0,8,0,6), BackgroundTransparency = 1, Text = opts.Text or "Slider", TextColor3 = self.Theme.PrimaryText, Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left})
local valLab = tnew("TextLabel", {Parent = frame, Size = UDim2.new(0.3, -16,0,24), Position = UDim2.new(1,-(0.3*frame.AbsoluteSize.X),0,6), BackgroundTransparency = 1, Text = tostring(value), TextColor3 = self.Theme.SecondaryText, Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right})

local bar = tnew("Frame", {Parent = frame, Size = UDim2.new(1,-24,0,12), Position = UDim2.new(0,12,0,34), BackgroundColor3 = Color3.fromRGB(120,120,120), BorderSizePixel = 0})
applyRound(bar, UDim.new(0,6))
local fill = tnew("Frame", {Parent = bar, Size = UDim2.new((value-min)/(max-min),0,1,0), BackgroundColor3 = opts.Fill or self.Theme.Accent, BorderSizePixel = 0})
applyRound(fill, UDim.new(0,6))

local dragging = false
local function updateFromX(x)
    local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
    local raw = min + (max-min) * rel
    raw = math.round(raw/step) * step
    value = raw
    fill.Size = UDim2.new((value-min)/(max-min),0,1,0)
    valLab.Text = tostring(value)
    if opts.OnChange then pcall(opts.OnChange, value) end
end

bar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        updateFromX(i.Position.X)
    end
end)
bar.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        updateFromX(i.Position.X)
    end
end)

table.insert(self._components, frame)
return {
    Frame = frame,
    Get = function() return value end,
    Set = function(v) value = math.clamp(v, min, max); fill.Size = UDim2.new((value-min)/(max-min),0,1,0); valLab.Text = tostring(value) end
}

end

-- Color Picker (simple hue + saturation/value box) function SleekUI:CreateColorPicker(opts) opts = opts or {} local initial = opts.Color or self.Theme.Accent local frame = self:_makeBaseElement({Name = opts.Name or "ColorPicker", Size = opts.Size or UDim2.new(1,0,0,140)}) local preview = tnew("Frame", {Parent = frame, Size = UDim2.new(0,48,0,48), Position = UDim2.new(1,-56,0,8), BackgroundColor3 = initial, BorderSizePixel = 0}) applyRound(preview, UDim.new(0,8)) local hueBar = tnew("Frame", {Parent = frame, Size = UDim2.new(1,-80,0,12), Position = UDim2.new(0,8,0,60), BackgroundColor3 = Color3.fromRGB(255,0,0), BorderSizePixel = 0}) applyRound(hueBar, UDim.new(0,6)) local svBox = tnew("Frame", {Parent = frame, Size = UDim2.new(1,-80,0,60), Position = UDim2.new(0,8,0,80), BackgroundColor3 = Color3.fromRGB(255,255,255), BorderSizePixel = 0}) applyRound(svBox, UDim.new(0,8))

-- For simplicity we'll show a simple palette and let user pick from gradients using overlay images.
-- A more advanced version would draw gradients dynamically or use ImageLabels.

local picker = tnew("TextButton", {Parent = svBox, Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, Text = "Select Color"})
picker.MouseButton1Click:Connect(function()
    -- open a basic Roblox Color3 selection via Color3.fromHSV picker simulated
    -- We'll offer 6 preset swatches and a randomize button for quick selection
    local menu = tnew("Frame", {Parent = self.Modal, Size = UDim2.new(0,220,0,180), Position = UDim2.new(0.5,-110,0.5,-90), BackgroundColor3 = self.Theme.Element, BorderSizePixel = 0})
    applyRound(menu, UDim.new(0,10))
    local presets = {Color3.fromRGB(255,0,0), Color3.fromRGB(0,255,0), Color3.fromRGB(0,0,255), Color3.fromRGB(255,255,0), Color3.fromRGB(255,128,0), Color3.fromRGB(128,0,255)}
    for i,c in ipairs(presets) do
        local sw = tnew("TextButton", {Parent = menu, Size = UDim2.new(0,64,0,64), Position = UDim2.new(0,8 + (i-1)*68,0,8), BackgroundColor3 = c, BorderSizePixel = 0})
        applyRound(sw, UDim.new(0,8))
        sw.MouseButton1Click:Connect(function()
            preview.BackgroundColor3 = c
            menu:Destroy()
            if opts.OnChange then pcall(opts.OnChange, c) end
        end)
    end
    local close = tnew("TextButton", {Parent = menu, Size = UDim2.new(0,200,0,32), Position = UDim2.new(0,8,0,140), Text = "Close", BackgroundColor3 = self.Theme.Accent, BorderSizePixel = 0})
    applyRound(close, UDim.new(0,6))
    close.MouseButton1Click:Connect(function() menu:Destroy() end)
end)

table.insert(self._components, frame)
return {
    Frame = frame,
    Get = function() return preview.BackgroundColor3 end,
    Set = function(c) preview.BackgroundColor3 = c end
}

end

-- Theme setter function SleekUI:SetTheme(name) if THEMES[name] then self.ThemeName = name self.Theme = THEMES[name] -- quick update core elements (root/background/shadows) self.Root.BackgroundColor3 = self.Theme.Background for _,v in ipairs(self._components) do if v:IsA("Frame") then v.BackgroundColor3 = self.Theme.Element end end end end

-- Quick helpers: Save/Load presets (simple table) function SleekUI:SavePreset(name, dataStore) -- placeholder: user can implement DataStore saving warn("SleekUI:SavePreset not implemented — implement using DataStoreService if you want persistence.") end

-- Return module return SleekUI
