-- 패널 만들기: 제목 줄, 요소, 원래 버튼 따라가기, 설정/외관 연결, 저장값 적용
local _, ns = ...
local L = ns.L
local PADDING, GAP_X, MODE_BUTTON_PADDING = ns.PADDING, ns.GAP_X, ns.MODE_BUTTON_PADDING
local GREEN_R, GREEN_G, GREEN_B = ns.GREEN_R, ns.GREEN_G, ns.GREEN_B
local DONE_GLOW_ALPHA, BUTTON_HEIGHT = ns.DONE_GLOW_ALPHA, ns.BUTTON_HEIGHT
local HINT_INDENT_X, INSET, TITLE_HEIGHT = ns.HINT_INDENT_X, ns.INSET, ns.TITLE_HEIGHT
local CORNER_BUTTON_SIZE, CORNER_GAP = ns.CORNER_BUTTON_SIZE, ns.CORNER_GAP
local EYE_BUTTON, EYE_CROP, DEFAULT_ALPHA = ns.EYE_BUTTON, ns.EYE_CROP, ns.DEFAULT_ALPHA
local SETTINGS_ICON, FILL_R, FILL_G, FILL_B = ns.SETTINGS_ICON, ns.FILL_R, ns.FILL_G, ns.FILL_B
local ICON_INSET, INFO_ROW_HEIGHT = ns.ICON_INSET, ns.INFO_ROW_HEIGHT
local INFO_ICON_SIZE, AUCTIONATOR_CALLER = ns.INFO_ICON_SIZE, ns.AUCTIONATOR_CALLER
local MINIMIZED_HEIGHT, DEFAULT_X, DEFAULT_Y = ns.MINIMIZED_HEIGHT, ns.DEFAULT_X, ns.DEFAULT_Y
local GetVisiblePopups, AcceptNewPopups, DB = ns.GetVisiblePopups, ns.AcceptNewPopups, ns.DB
local MoneyText, CalculateOwnCost, orangeFont = ns.MoneyText, ns.CalculateOwnCost, ns.orangeFont
local orangeHighlightFont, SetAtlasRegion = ns.orangeHighlightFont, ns.SetAtlasRegion
local NewButtonTexture, NewCornerButton = ns.NewButtonTexture, ns.NewCornerButton
local NewButton, SetTextFit, NewChoiceGroup = ns.NewButton, ns.SetTextFit, ns.NewChoiceGroup
local LayoutPanel, NewLayoutEditor = ns.LayoutPanel, ns.NewLayoutEditor
local NewAppearanceBar = ns.NewAppearanceBar

local function CreatePanel(ov)
    local info = ov.OrderInfo
    local back, start, release = info.BackButton, info.StartOrderButton, info.ReleaseOrderButton
    local create, complete = ov.CreateButton, ov.CompleteOrderButton
    if not (back and start and release and create and complete) then return end

    -- 여러 파일이 함께 쓰는 프레임과 함수는 ui 표에 모은다
    local ui = { el = {} }
    local panel = CreateFrame("Frame", "GatheredOrderButtonsPanel", ov, "BackdropTemplate")
    ui.panel = panel
    -- 주의: '고객 참고 사항' 입력칸이 HIGH strata라서 그 위에서도 클릭되도록 HIGH로 둔다 (가방 등보다 위에 그려진다)
    panel:SetFrameStrata("HIGH")
    panel:SetFrameLevel(ov:GetFrameLevel() + 100)
    panel:SetClampedToScreen(true)
    panel:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",  -- 단색. 툴팁 배경은 그림 자체가 반투명해서 1.0이어도 비친다
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = INSET, right = INSET, top = INSET, bottom = INSET },
    })
    panel:SetBackdropColor(0, 0, 0, 1)  -- 비치는 정도는 패널 투명도로만 정한다

    -- 버튼이 없는 빈 곳을 끌어서 옮긴다
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    -- 끄는 도중 주문 화면이 닫혀도 따라다니지 않게 이동을 끝낸다. 설정 화면은 취소, 외관 설정 막대는 닫는다
    panel:SetScript("OnHide", function(self)
        self:StopMovingOrSizing()
        if ui.CancelSettings then ui.CancelSettings() end
        if ui.appearance then ui.appearance.bar:Hide() end
    end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)  -- 위치는 직접 저장한다
        -- 최소화/펼치기로 높이가 바뀌어도 제목 줄이 제자리에 있도록 왼쪽 위 기준으로 저장한다
        local left, top = self:GetLeft(), self:GetTop()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        DB().panelPoint = { "TOPLEFT", "BOTTOMLEFT", left, top }
    end)

    -- 제목 줄: GOB [설정][외관][최소화][닫기]. 띠는 마우스를 받지 않으므로 끌면 패널이 옮겨진다
    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", INSET, -INSET)
    titleBar:SetPoint("TOPRIGHT", -INSET, -INSET)
    titleBar:SetHeight(TITLE_HEIGHT)
    local titleBg = titleBar:CreateTexture(nil, "BACKGROUND")
    titleBg:SetAllPoints()
    titleBg:SetColorTexture(0.2, 0.2, 0.2, 0.5)
    local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", PADDING - INSET, 0)
    title:SetText("GOB")

    -- text가 함수면 보여 줄 때마다 글자를 새로 정한다
    local function SetTooltip(b, text)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(type(text) == "function" and text() or text)
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
    end

    local closeBtn = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
    closeBtn:SetSize(CORNER_BUTTON_SIZE, CORNER_BUTTON_SIZE)
    closeBtn:SetPoint("RIGHT", 0, 0)
    closeBtn:SetScript("OnClick", function() panel:Hide() end)
    SetTooltip(closeBtn, L.CLOSE)
    -- 닫아도 주문 화면을 다시 열면 다시 보인다
    ov:HookScript("OnShow", function() panel:Show() end)

    local minBtn = CreateFrame("Button", nil, titleBar)
    minBtn:SetSize(CORNER_BUTTON_SIZE, CORNER_BUTTON_SIZE)
    minBtn:SetPoint("RIGHT", closeBtn, "LEFT", -CORNER_GAP, 0)
    minBtn:SetHighlightAtlas("RedButton-Highlight", "ADD")
    local function SetMinimizeIcon(minimized)
        local atlas = minimized and "RedButton-Expand" or "RedButton-Condense"
        if C_Texture.GetAtlasInfo(atlas) then
            minBtn:SetNormalAtlas(atlas)
            minBtn:SetPushedAtlas(atlas .. "-Pressed")
        else
            minBtn:SetNormalFontObject(GameFontNormal)
            minBtn:SetText(minimized and "+" or "-")
        end
        if GameTooltip:IsOwned(minBtn) then minBtn:GetScript("OnEnter")(minBtn) end
    end
    SetTooltip(minBtn, function() return DB().minimized and L.EXPAND or L.MINIMIZE end)

    -- 금테 버튼 안쪽을 빨간색으로 칠하고 아이콘(atlas 또는 텍스처 경로)을 얹는다
    local function SetIcon(b, icon)
        b.inner:SetColorTexture(FILL_R, FILL_G, FILL_B)
        local tex = NewButtonTexture(b, "OVERLAY", ICON_INSET, 1 - ICON_INSET, ICON_INSET, 1 - ICON_INSET)
        if C_Texture.GetAtlasInfo(icon) then tex:SetAtlas(icon) else tex:SetTexture(icon) end
        return tex
    end

    local appearanceBtn = NewCornerButton(titleBar)
    appearanceBtn:SetPoint("RIGHT", minBtn, "LEFT", -CORNER_GAP, 0)
    SetAtlasRegion(appearanceBtn.inner, EYE_BUTTON, EYE_CROP, 1 - EYE_CROP, EYE_CROP, 1 - EYE_CROP)
    SetTooltip(appearanceBtn, L.APPEARANCE)

    local settingsBtn = NewCornerButton(titleBar)
    settingsBtn:SetPoint("RIGHT", appearanceBtn, "LEFT", -CORNER_GAP, 0)
    SetIcon(settingsBtn, SETTINGS_ICON)
    SetTooltip(settingsBtn, L.SETTINGS)

    local refreshInfo

    -- 설정 화면의 [완료][취소]. 평소 제목 줄 버튼 자리에 나타난다
    local modeButtons = {}
    local function AddModeButton(text, anchor)
        local b = CreateFrame("Button", nil, titleBar, "UIPanelButtonTemplate")
        b:SetText(text)
        b:SetSize(b:GetTextWidth() + MODE_BUTTON_PADDING, TITLE_HEIGHT - 2)
        b:SetPoint("RIGHT", anchor or titleBar, anchor and "LEFT" or "RIGHT", anchor and -GAP_X or 0, 0)
        b:Hide()
        modeButtons[#modeButtons + 1] = b
        return b
    end
    local cancelBtn = AddModeButton(L.CANCEL)
    local doneBtn = AddModeButton(L.DONE, cancelBtn)
    -- 완료 버튼은 초록색: 빨간 그림을 흑백으로 바꿔 초록빛을 입히고, 같은 그림을 ADD로 한 번 더 그려 밝힌다
    local glows = {}
    for i, tex in ipairs({ doneBtn.Left, doneBtn.Middle, doneBtn.Right }) do
        tex:SetDesaturated(true)
        tex:SetVertexColor(GREEN_R, GREEN_G, GREEN_B)
        local glow = doneBtn:CreateTexture(nil, "BORDER")
        glow:SetAllPoints(tex)
        glow:SetDesaturated(true)
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(GREEN_R, GREEN_G, GREEN_B, DONE_GLOW_ALPHA)
        glows[i] = { base = tex, glow = glow }
    end
    -- 주의: 눌림/뗌/보임 때 블리자드가 바탕 그림 파일을 바꾸므로 덧그림도 따라 바꿔야 한다
    local function SyncGlow()
        for _, g in ipairs(glows) do
            g.glow:SetTexture(g.base:GetTexture())
            g.glow:SetTexCoord(g.base:GetTexCoord())
        end
    end
    SyncGlow()
    for _, event in ipairs({ "OnMouseDown", "OnMouseUp", "OnShow", "OnEnable", "OnDisable" }) do
        doneBtn:HookScript(event, SyncGlow)
    end

    -- 제목 줄에 필요한 폭 (평소 / 설정 화면)
    ui.titleWidth = title:GetStringWidth() + GAP_X + (CORNER_BUTTON_SIZE + CORNER_GAP) * 4 + PADDING + INSET
    ui.settingsTitleWidth = title:GetStringWidth() + GAP_X + PADDING + INSET
    for _, b in ipairs(modeButtons) do ui.settingsTitleWidth = ui.settingsTitleWidth + b:GetWidth() + GAP_X end

    -- 버튼 영역. 최소화하면 이 프레임만 숨기고 패널은 제목 줄 높이로 줄인다
    local content = CreateFrame("Frame", nil, panel)
    content:SetAllPoints()
    ui.content = content

    local expandedHeight = MINIMIZED_HEIGHT  -- 펼쳤을 때 높이 (Layout이 정한다)
    local function SetMinimized(minimized)
        content:SetShown(not minimized)
        panel:SetHeight(minimized and MINIMIZED_HEIGHT or expandedHeight)
        SetMinimizeIcon(minimized)
        if ui.appearance then ui.appearance.UpdateGrip() end
    end
    minBtn:SetScript("OnClick", function()
        DB().minimized = not DB().minimized
        SetMinimized(DB().minimized)
    end)
    function ui.ResizePanel(width, height) panel:SetSize(width, height) end

    -- 패널 요소. 각각 배치 격자의 한 칸에 놓인다
    local function NewElement(key, height)
        local e = CreateFrame("Frame", nil, content)
        e:SetSize(1, height)
        ui.el[key] = e
        return e
    end
    local backEl = NewElement("back", BUTTON_HEIGHT)          -- ① 뒤로 / 주문 취소 / 완료 안내 문구
    local progressEl = NewElement("progress", BUTTON_HEIGHT)  -- ② 주문 시작 → 제작 → 주문 완료
    -- ②에 쓰지 않는 제작 버튼을 넣어 두는 숨은 프레임 (일반 '제작' 버튼은 글자를 따라가는 데 계속 쓴다)
    local spareCraft = CreateFrame("Frame", nil, content)
    spareCraft:Hide()

    local backBtn = NewButton(backEl, function() back:Click() end, back)
    local releaseBtn = NewButton(backEl, function() release:Click() end, release)
    local startBtn = NewButton(progressEl, function() start:Click() end, start)
    local completeBtn = NewButton(progressEl, function() complete:Click() end, complete)
    local normalBtn = NewButton(progressEl, function() create:Click() end, create)
    local skipBtn = NewButton(progressEl, function()
        -- 주의: 제작과 팝업 수락은 같은 클릭 이벤트 안에서 처리해야 한다
        local before = GetVisiblePopups()
        create:Click()
        AcceptNewPopups(before)
    end, create)
    skipBtn:SetNormalFontObject(orangeFont)
    skipBtn:SetHighlightFontObject(orangeHighlightFont)
    for _, b in ipairs({ backBtn, releaseBtn, startBtn, completeBtn }) do b:SetPoint("LEFT") end

    -- 제작 후 빈 ① 자리에 '주문 완료'를 누르라는 안내 (②를 쓰지 않으면 숨긴다)
    local completeHint = backEl:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    completeHint:SetPoint("LEFT", HINT_INDENT_X, 0)
    completeHint:SetText(L.COMPLETE_HINT)
    completeHint:Hide()

    -- 배치에 아무 요소도 없을 때의 안내
    ui.emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ui.emptyText:SetJustifyH("LEFT")
    ui.emptyText:SetText(L.EMPTY_LAYOUT)
    ui.emptyText:Hide()
    ui.completeHint = completeHint

    -- ②에 쓸 제작 버튼을 설정에 따라 정한다
    local primaryCraft, secondaryCraft
    local function ApplyCraftRoles()
        primaryCraft, secondaryCraft = skipBtn, normalBtn
        if DB().progressCraft == "normal" then primaryCraft, secondaryCraft = normalBtn, skipBtn end
        primaryCraft:SetParent(progressEl)
        secondaryCraft:SetParent(spareCraft)
        for _, b in ipairs({ primaryCraft, secondaryCraft }) do
            b:ClearAllPoints()
            b:SetPoint("LEFT")
        end
    end
    -- 단계가 바뀌어도 자리가 흔들리지 않게 가장 넓은 내용에 폭을 맞춘다
    backEl.GetContentWidth = function()
        return math.max(backBtn:GetWidth(), releaseBtn:GetWidth(), completeHint:GetStringWidth() + HINT_INDENT_X)
    end
    progressEl.GetContentWidth = function()
        return math.max(startBtn:GetWidth(), completeBtn:GetWidth(), primaryCraft:GetWidth())
    end

    local form = ov.OrderDetails and ov.OrderDetails.SchematicForm

    -- 정보 요소: 보수, 재료비, 마무리 재료/집중
    local function NewInfoRow(key, label)
        local row = NewElement(key, INFO_ROW_HEIGHT)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.label:SetPoint("LEFT", HINT_INDENT_X, 0)
        row.label:SetText(label)
        row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.value:SetPoint("LEFT", row.label, "RIGHT", GAP_X, 0)
        return row
    end
    -- 보수: 당신의 몫(수수료 - 무역연합 몫)과 아이템/화폐 보상
    local rewardRow = NewInfoRow("reward", L.REWARD_LABEL)
    local costRow = NewInfoRow("mats", L.COST_LABEL)
    local choiceGroup = NewChoiceGroup(content, form)
    ui.el.choices = choiceGroup

    local rewardIcons = {}
    local function GetRewardIcon(i)
        if not rewardIcons[i] then
            local b = CreateFrame("Button", nil, rewardRow)
            b:SetSize(INFO_ICON_SIZE, INFO_ICON_SIZE)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetAllPoints()
            b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
            b.count:SetPoint("BOTTOMRIGHT", 2, -2)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if self.reward.itemLink then
                    GameTooltip:SetHyperlink(self.reward.itemLink)
                else
                    GameTooltip:SetCurrencyByID(self.reward.currencyType, self.reward.count)
                end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
            local anchor = i == 1 and rewardRow.value or rewardIcons[i - 1]
            b:SetPoint("LEFT", anchor, "RIGHT", GAP_X, 0)
            rewardIcons[i] = b
        end
        return rewardIcons[i]
    end

    local function UpdateRewards()
        local order = ov.order
        rewardRow.value:SetText(order and MoneyText(math.max(0, order.tipAmount - order.consortiumCut)) or "-")
        local rewards = order and order.npcOrderRewards or {}
        for i, reward in ipairs(rewards) do
            local b = GetRewardIcon(i)
            b.reward = reward
            if reward.itemLink then
                b.icon:SetTexture(select(5, C_Item.GetItemInfoInstant(reward.itemLink)))
            else
                local currency = C_CurrencyInfo.GetCurrencyInfo(reward.currencyType)
                b.icon:SetTexture(currency and currency.iconFileID)
            end
            b.count:SetText(reward.count > 1 and reward.count or "")
            b:Show()
        end
        for i = #rewards + 1, #rewardIcons do rewardIcons[i]:Hide() end
    end
    rewardRow.GetContentWidth = function()
        local width = HINT_INDENT_X + rewardRow.label:GetStringWidth() + GAP_X + rewardRow.value:GetStringWidth()
        for _, b in ipairs(rewardIcons) do
            if b:IsShown() then width = width + GAP_X + INFO_ICON_SIZE end
        end
        return width
    end

    -- Auctionator가 없거나 계산 중 오류가 나면 '확인 불가'
    local function UpdateCost()
        local ok, total = pcall(CalculateOwnCost, ov)
        if ok and total then
            costRow.value:SetText(MoneyText(total))
        else
            costRow.value:SetText(L.COST_UNAVAILABLE)
        end
    end
    costRow.GetContentWidth = function()
        return HINT_INDENT_X + costRow.label:GetStringWidth() + GAP_X + costRow.value:GetStringWidth()
    end

    -- 설정 화면이 열려 있으면 그쪽이 크기를 정한다
    local function Layout()
        if ui.settings then return end
        local width, height = LayoutPanel(ui)
        expandedHeight = height
        panel:SetWidth(width)
        if not DB().minimized then panel:SetHeight(height) end
    end

    -- 원래 버튼의 표시/활성/글자를 따라간다. 글자가 바뀌었으면 true
    local function Mirror(dst, src, shown)
        dst:SetShown(shown)
        if not shown then return false end
        dst:SetEnabled(src:IsEnabled())
        return SetTextFit(dst, src:GetText())
    end

    local shownCompleted  -- 마지막 배치 때 제작 완료 화면이었는지
    local sync = CreateFrame("Frame", nil, content)
    sync:SetScript("OnUpdate", function()  -- 패널이 펼쳐져 있을 때만 돈다
        -- '뒤로'와 '주문 취소'는 같은 칸이므로 '주문 취소'를 우선한다
        local changed = Mirror(backBtn, back, back:IsShown() and not release:IsShown())
        changed = Mirror(startBtn, start, start:IsShown()) or changed
        changed = Mirror(releaseBtn, release, release:IsShown()) or changed
        changed = Mirror(completeBtn, complete, complete:IsShown() and not release:IsShown()) or changed
        completeHint:SetShown(completeBtn:IsShown() and not backBtn:IsShown() and ui.progressUsed or false)

        local craftShown = create:IsShown() and release:IsShown()
        if Mirror(normalBtn, create, craftShown) then
            SetTextFit(skipBtn, L.SKIP_FORMAT:format(normalBtn:GetText()))
            changed = true
        end
        skipBtn:SetShown(craftShown)
        skipBtn:SetEnabled(normalBtn:IsEnabled())

        if choiceGroup.Update() or completeBtn:IsShown() ~= shownCompleted then
            refreshInfo()
        elseif changed then
            Layout()
        end
    end)

    -- 정보 요소의 내용을 갱신하고 다시 배치한다. 제작 완료 화면에서는 정보 요소를 숨긴다
    refreshInfo = function()
        shownCompleted = completeBtn:IsShown()
        local showInfo = not shownCompleted
        choiceGroup.Update()
        rewardRow.active = showInfo
        costRow.active = showInfo
        choiceGroup.active = showInfo and choiceGroup.hasIcons
        if rewardRow.active then UpdateRewards() end
        if costRow.active then UpdateCost() end
        Layout()
    end

    -- 외관 설정 막대가 열려 있는 동안 눈 버튼을 밝게 둔다
    local appearance = NewAppearanceBar(ui)
    ui.appearance = appearance
    function ui.OnAppearanceShown(shown)
        if shown then appearanceBtn:LockHighlight() else appearanceBtn:UnlockHighlight() end
    end
    appearanceBtn:SetScript("OnClick", function() appearance.bar:SetShown(not appearance.bar:IsShown()) end)

    -- 설정 화면: 완료하면 저장, 취소하면 버린다 (편집 중에는 실제 패널을 바꾸지 않는다)
    local editor = NewLayoutEditor(ui)
    ui.editor = editor
    -- 점검용
    ui.settingsBtn, ui.appearanceBtn, ui.minBtn = settingsBtn, appearanceBtn, minBtn
    ui.doneBtn, ui.cancelBtn = doneBtn, cancelBtn
    ui.sync = sync
    ns.ui = ui
    local cornerButtons = { settingsBtn, appearanceBtn, minBtn, closeBtn }
    local function ShowSettings(on)
        ui.settings = on
        for _, b in ipairs(cornerButtons) do b:SetShown(not on) end
        for _, b in ipairs(modeButtons) do b:SetShown(on) end
        if on then
            appearance.bar:Hide()
            content:Hide()
            editor.Enter()
        else
            editor.Exit()
            ApplyCraftRoles()
            refreshInfo()
            SetMinimized(DB().minimized)
        end
    end
    settingsBtn:SetScript("OnClick", function() ShowSettings(true) end)
    doneBtn:SetScript("OnClick", function()
        editor.Save()
        ShowSettings(false)
    end)
    local function CancelSettings()
        if ui.settings then ShowSettings(false) end
    end
    ui.CancelSettings = CancelSettings
    cancelBtn:SetScript("OnClick", CancelSettings)

    local function ApplySaved()
        ApplyCraftRoles()
        refreshInfo()
        SetMinimized(DB().minimized)
        panel:SetAlpha(DB().alpha or DEFAULT_ALPHA)
        panel:SetScale(DB().scale or 1)
        local saved = DB().panelPoint
        panel:ClearAllPoints()
        if saved then
            panel:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
        else
            panel:SetPoint("TOPLEFT", ov.OrderDetails or ov, "TOPLEFT", DEFAULT_X, DEFAULT_Y)
        end
    end
    -- 주의: SavedVariables는 파일 실행 뒤에 로드되므로 패널이 보일 때마다 적용한다
    panel:SetScript("OnShow", ApplySaved)
    ns.resetPanel = function()
        if ui.settings then ShowSettings(false) end
        appearance.bar:Hide()
        ApplySaved()
        if ov:IsVisible() then panel:Show() end
    end

    -- 주문, 보수, 재료 배정, Auctionator 가격이 바뀌면 다시 계산한다.
    -- 손님이 제공한 재료 칸은 SchematicPostInit에서 정해지므로 그 뒤에도 계산한다
    local function RefreshIfShown() if panel:IsShown() and not ui.settings then refreshInfo() end end
    hooksecurefunc(ov, "SetOrder", RefreshIfShown)
    hooksecurefunc(ov, "UpdateRewards", RefreshIfShown)
    hooksecurefunc(ov, "SchematicPostInit", RefreshIfShown)
    if form and form.RegisterCallback and ProfessionsRecipeSchematicFormMixin then
        form:RegisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, RefreshIfShown, panel)
    end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.RegisterForDBUpdate then
        pcall(api.RegisterForDBUpdate, AUCTIONATOR_CALLER, RefreshIfShown)
    end

    SetTextFit(normalBtn, create:GetText() or L.CRAFT)
    SetTextFit(skipBtn, L.SKIP_FORMAT:format(normalBtn:GetText()))
    ApplyCraftRoles()
    -- 이미 주문 화면이 열린 상태에서 만들어지면 OnShow가 오지 않는다
    if panel:IsVisible() then ApplySaved() else refreshInfo() end
end

ns.CreatePanel = CreatePanel
