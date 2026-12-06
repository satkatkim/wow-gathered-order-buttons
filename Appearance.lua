-- 외관 설정 막대 (눈 버튼): 투명도와 크기
local _, ns = ...
local L = ns.L
local GAP_X, INSET, MIN_ALPHA, MAX_ALPHA = ns.GAP_X, ns.INSET, ns.MIN_ALPHA, ns.MAX_ALPHA
local SLIDER_SCALE, SLIDER_WIDTH, BAR_PADDING = ns.SLIDER_SCALE, ns.SLIDER_WIDTH, ns.BAR_PADDING
local BAR_ROW_HEIGHT, BAR_CLOSE_SIZE, MIN_SCALE = ns.BAR_ROW_HEIGHT, ns.BAR_CLOSE_SIZE, ns.MIN_SCALE
local MAX_SCALE, SIZE_BOX_WIDTH = ns.MAX_SCALE, ns.SIZE_BOX_WIDTH
local SIZE_BOX_HEIGHT, GRIP_SIZE, GRIP_OFFSET = ns.SIZE_BOX_HEIGHT, ns.GRIP_SIZE, ns.GRIP_OFFSET
local DB, SetPanelScale = ns.DB, ns.SetPanelScale

-- 다음 0.1 눈금 (0.95 → 0.9 / 1.0, 0.9 → 0.8 / 1.0).
-- 주의: 투명도는 1/255 단위로 저장되어 0.9가 0.902로 돌아오므로 0.01 단위로 먼저 반올림한다
local function NextTenth(value, direction)
    local hundredths = math.floor(value * 100 + 0.5)
    if direction > 0 then return (math.floor(hundredths / 10) + 1) / 10 end
    return (math.ceil(hundredths / 10) - 1) / 10
end

-- 바꾸면 바로 적용하고 저장한다. 막대는 패널 위에 붙지만 패널의 투명도와 크기를 따르지 않는다
local function NewAppearanceBar(ui)
    local panel = ui.panel
    local bar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    bar:SetIgnoreParentAlpha(true)
    bar:SetIgnoreParentScale(true)
    bar:SetPoint("BOTTOMLEFT", panel, "TOPLEFT")
    bar:SetBackdrop(panel:GetBackdrop())
    bar:SetBackdropColor(0, 0, 0, 0.85)
    bar:SetClampedToScreen(true)
    bar:EnableMouse(true)
    bar:Hide()

    local left = INSET + BAR_PADDING
    local function RowY(n)
        return -(INSET + BAR_PADDING + (n - 1) * (BAR_ROW_HEIGHT + GAP_X) + BAR_ROW_HEIGHT / 2)
    end
    local alphaLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    alphaLabel:SetText(L.EDIT_OPACITY)
    local sizeLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    sizeLabel:SetText(L.EDIT_SIZE)
    local labelWidth = math.max(alphaLabel:GetStringWidth(), sizeLabel:GetStringWidth())
    alphaLabel:SetPoint("LEFT", bar, "TOPLEFT", left, RowY(1))
    sizeLabel:SetPoint("LEFT", bar, "TOPLEFT", left, RowY(2))
    local sliderX = left + labelWidth + GAP_X * 2

    -- 슬라이더는 배율이 달라서 위치와 폭을 배율로 나눈다
    local function NewSlider(row)
        local s = CreateFrame("Frame", nil, bar, "MinimalSliderWithSteppersTemplate")
        s:SetScale(SLIDER_SCALE)
        s:SetPoint("LEFT", bar, "TOPLEFT", sliderX / SLIDER_SCALE, RowY(row) / SLIDER_SCALE)
        s:SetWidth(SLIDER_WIDTH / SLIDER_SCALE)
        return s
    end

    -- 슬라이더 + 숫자 입력칸 한 줄. apply(value)는 범위 맞춤과 저장까지 한다.
    -- 양옆 화살표와 Shift+위/아래는 다음 0.1 눈금, 위/아래는 0.01씩
    local function NewValueRow(row, minValue, maxValue, apply, current)
        local slider = NewSlider(row)
        slider:Init(current(), minValue, maxValue, math.floor((maxValue - minValue) * 100 + 0.5), {})
        local box = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
        box:SetScale(SLIDER_SCALE)
        box:SetSize(SIZE_BOX_WIDTH, SIZE_BOX_HEIGHT)
        box:SetFontObject(GameFontHighlight)
        box:SetAutoFocus(false)
        box:SetJustifyH("CENTER")
        box:SetPoint("LEFT", slider.Forward, "RIGHT", 4 + 5, 0)  -- 입력칸 테두리가 왼쪽으로 5 나와 있다

        local control = { slider = slider, box = box }
        local showing = false  -- 코드에서 값을 맞추는 중에는 다시 적용하지 않는다
        function control.Show(value)
            showing = true
            slider:SetValue(value)
            showing = false
            box:SetText(("%.2f"):format(value))
        end
        slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
            if not showing then apply(value) end
        end, bar)
        for stepper, direction in pairs({ [slider.Back] = -1, [slider.Forward] = 1 }) do
            stepper:SetScript("OnClick", function()
                apply(NextTenth(current(), direction))
                PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
            end)
        end
        box:SetScript("OnEnterPressed", function(self)
            local value = tonumber(self:GetText())
            if value then apply(value) else control.Show(current()) end
            self:ClearFocus()
        end)
        box:SetScript("OnArrowPressed", function(self, key)
            local direction = key == "UP" and 1 or key == "DOWN" and -1
            if not direction then return end
            local value = tonumber(self:GetText()) or current()
            if IsShiftKeyDown() then
                apply(NextTenth(value, direction))
            else
                apply(math.floor((value + direction * 0.01) * 100 + 0.5) / 100)
            end
            self:HighlightText(0, 0)
            self:SetCursorPosition(#self:GetText())
        end)
        box:SetScript("OnEscapePressed", function(self)
            control.Show(current())
            self:ClearFocus()
        end)
        return control
    end

    local alphaRow
    local function ApplyAlpha(alpha)
        alpha = math.floor(math.min(MAX_ALPHA, math.max(MIN_ALPHA, alpha)) * 100 + 0.5) / 100
        panel:SetAlpha(alpha)
        DB().alpha = alpha
        alphaRow.Show(alpha)
    end
    alphaRow = NewValueRow(1, MIN_ALPHA, MAX_ALPHA, ApplyAlpha, function() return panel:GetAlpha() end)

    -- 손잡이, 슬라이더, 숫자 입력 모두 이 함수로 크기를 바꾼다
    local sizeRow
    local function ApplyScale(scale)
        scale = math.min(MAX_SCALE, math.max(MIN_SCALE, scale))
        if math.abs(scale - panel:GetScale()) > 0.0001 then SetPanelScale(panel, scale) end
        DB().scale = scale
        DB().panelPoint = { "TOPLEFT", "BOTTOMLEFT", panel:GetLeft(), panel:GetTop() }
        sizeRow.Show(scale)
    end
    sizeRow = NewValueRow(2, MIN_SCALE, MAX_SCALE, ApplyScale, function() return panel:GetScale() end)

    local closeBar = CreateFrame("Button", nil, bar)
    closeBar:SetSize(BAR_CLOSE_SIZE, BAR_CLOSE_SIZE)
    closeBar:SetPoint("TOPRIGHT", -INSET - 2, -INSET - 2)
    closeBar:SetNormalAtlas("common-icon-redx")
    closeBar:SetHighlightAtlas("common-icon-redx", "ADD")
    closeBar:SetScript("OnClick", function() bar:Hide() end)

    local valueWidth = (SIZE_BOX_WIDTH + 5) * SLIDER_SCALE + 4
    bar:SetSize(sliderX + SLIDER_WIDTH + valueWidth + GAP_X + BAR_CLOSE_SIZE + INSET + 2,
        (INSET + BAR_PADDING) * 2 + BAR_ROW_HEIGHT * 2 + GAP_X)

    -- 크기 조절 손잡이 (패널 오른쪽 아래)
    local grip = CreateFrame("Button", nil, panel)
    grip:SetSize(GRIP_SIZE, GRIP_SIZE)
    grip:SetPoint("BOTTOMRIGHT", GRIP_OFFSET, -GRIP_OFFSET)
    grip:SetFrameLevel(panel:GetFrameLevel() + 50)
    grip:SetIgnoreParentAlpha(true)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:Hide()
    -- 패널 왼쪽 위 모서리에서 커서까지 거리가 변한 비율만큼 크기를 바꾼다
    local dragStart
    local function Distance()
        local cx, cy = GetCursorPosition()
        local es = panel:GetEffectiveScale()
        return math.max(1, math.sqrt((cx - panel:GetLeft() * es) ^ 2 + (panel:GetTop() * es - cy) ^ 2))
    end
    grip:SetScript("OnMouseDown", function()
        dragStart = { scale = panel:GetScale(), distance = Distance() }
    end)
    grip:SetScript("OnMouseUp", function() dragStart = nil end)
    grip:SetScript("OnUpdate", function()
        if not dragStart then return end
        ApplyScale(dragStart.scale * Distance() / dragStart.distance)
    end)

    local appearance = {
        bar = bar, grip = grip, alphaSlider = alphaRow.slider, alphaBox = alphaRow.box,
        sizeSlider = sizeRow.slider, sizeBox = sizeRow.box,
    }
    -- 최소화하면 손잡이가 제목 줄 버튼과 겹치므로, 막대가 열려 있고 펼쳐져 있을 때만 보인다
    function appearance.UpdateGrip()
        if not bar:IsShown() then dragStart = nil end
        grip:SetShown(bar:IsShown() and not DB().minimized)
    end
    bar:SetScript("OnShow", function()
        bar:SetScale(UIParent:GetEffectiveScale())
        alphaRow.Show(panel:GetAlpha())
        sizeRow.Show(panel:GetScale())
        appearance.UpdateGrip()
        if ui.OnAppearanceShown then ui.OnAppearanceShown(true) end
    end)
    bar:SetScript("OnHide", function()
        alphaRow.box:ClearFocus()
        sizeRow.box:ClearFocus()
        appearance.UpdateGrip()
        if ui.OnAppearanceShown then ui.OnAppearanceShown(false) end
    end)
    return appearance
end

ns.NewAppearanceBar = NewAppearanceBar
