-- 주문 제작 화면 위에 떠 있는 버튼 패널. 버튼은 모두 원래 블리자드 버튼을 대신 눌러주는 복제본이다.
-- 버튼은 왼쪽 정렬된 고정 칸에 진행 단계별로 바뀌어 나타나므로, 주문 하나를 마우스 이동 없이 처리할 수 있다.
--   1줄: 뒤로 → 주문 취소 → (제작 후) 주문 완료 안내 문구
--   2줄: 주문 시작 → 제작 (확인 생략) | 제작 → 주문 완료
--   (켜져 있으면) 보수 줄, 내 재료비 줄 (재료비는 Auctionator 가격, 손님이 제공한 재료 제외)
-- 위치, 최소화 상태, 투명도, 보수/재료비 표시 여부는 GatheredOrderButtonsDB에 저장되며 '/gob reset'(또는 '/gatheredorderbuttons reset')으로 초기화한다.
-- 번역 글자는 Locales/*.lua 에서 채운다.
local _, ns = ...
local L = ns.L
local MAX_POPUPS = STATICPOPUP_NUMDIALOGS or 4
local PADDING = 10
local ROW_GAP = 6
local GAP_X = 4
local TEXT_PADDING = 32
local BUTTON_HEIGHT = 22
local MIN_BUTTON_WIDTH = 90
local HINT_INDENT_X = 4  -- 주문 완료 안내 문구의 왼쪽 들여쓰기 (대략 공백 한 칸)
local INSET = 4  -- 패널 테두리 두께
local TITLE_HEIGHT = 22
local TITLE_ICON_SIZE = 18  -- 제목 줄 왼쪽 애드온 아이콘 크기
local CORNER_BUTTON_SIZE = 20  -- 제목 줄의 투명도/최소화/닫기 버튼 크기
local CORNER_GAP = 2  -- 제목 줄 버튼 사이 간격
-- 투명도 버튼: 최소화 버튼 그림(금테 + 화살표) 위에, 눈 버튼 그림의 테두리를 잘라낸 안쪽만 얹어
-- 닫기/최소화 버튼과 같은 금테 디자인으로 만든다.
local EYE_BUTTON = "128-redbutton-visibilityon"
local EYE_CROP = 0.25  -- 눈 그림에서 각 변을 잘라낼 비율 (원래 테두리 제거)
local EYE_INSET = 0.22  -- 눈 그림을 버튼 각 변에서 띄울 비율 (금테가 보이도록)
local BAR_CLOSE_SIZE = 14  -- 투명도 막대 닫기 버튼(투명 배경에 빨간 X) 크기
local BAR_CLOSE_GAP = 2  -- 닫기 버튼 오른쪽 여백. 값(%) 글자와 닫기 버튼 사이는 이 값의 두 배
local MIN_ALPHA, MAX_ALPHA, ALPHA_STEPS = 0.1, 1, 9  -- 투명도 막대: 0.1 ~ 1, 0.1 간격
local ALPHA_BAR_HEIGHT = 30
local ALPHA_BAR_WIDTH_RATIO = 0.6  -- 투명도 막대 폭 = 패널 폭의 60%
local ALPHA_SLIDER_SCALE = 0.8  -- 투명도 막대 안 슬라이더 크기 배율
local ALPHA_TEXT_WIDTH = 34  -- 슬라이더 오른쪽 '100%' 글자 자리
-- 보수/재료비 토글 버튼 그림: 화살표를 가리는 빨간 바탕(가로로 긴 빨간 버튼의 가운데) 위에 아이콘을 얹는다
local FILL_BUTTON, FILL_CROP_X, FILL_CROP_Y = "128-RedButton", 0.4, 0.3
local REWARD_ICON = "ParagonReputation_Bag"
local COST_ICON = "auctioneer"
local ICON_INSET = 0.18  -- 아이콘을 버튼 각 변에서 띄울 비율
local INFO_ROW_HEIGHT = 20  -- 보수/재료비 줄 높이
local INFO_ICON_SIZE = 18  -- 보수 아이템 아이콘 크기
local AUCTIONATOR_CALLER = "GatheredOrderButtons"  -- Auctionator API에 넘기는 호출자 이름
local CONTENT_TOP = INSET + TITLE_HEIGHT  -- 버튼 영역이 시작되는 위치 (패널 위쪽 기준)
local EXPANDED_HEIGHT = CONTENT_TOP + PADDING * 2 + 2 * BUTTON_HEIGHT + ROW_GAP
local MINIMIZED_HEIGHT = CONTENT_TOP + INSET
-- 처음 위치: 오른쪽 제작 정보 영역 왼쪽 위 기준 (한 번 옮기면 저장된 위치를 씀)
local DEFAULT_X, DEFAULT_Y = 255, -27

-- 블리자드 StaticPopup 구조가 패치마다 바뀌어 왔으므로 구버전/신버전 모두 대응
local function GetAcceptButton(dialog)
    if dialog.GetButton1 then return dialog:GetButton1() end
    if dialog.ButtonContainer and dialog.ButtonContainer.Button1 then return dialog.ButtonContainer.Button1 end
    return dialog.button1
end

local function GetVisiblePopups()
    local visible = {}
    for i = 1, MAX_POPUPS do
        local dialog = _G["StaticPopup" .. i]
        if dialog and dialog:IsShown() then
            visible[dialog] = true
        end
    end
    return visible
end

local function AcceptNewPopups(before)
    for i = 1, MAX_POPUPS do
        local dialog = _G["StaticPopup" .. i]
        if dialog and dialog:IsShown() and not before[dialog] then
            local accept = GetAcceptButton(dialog)
            if accept and accept:IsShown() and accept:IsEnabled() then
                accept:Click()
            end
        end
    end
end

-- 원래 버튼의 툴팁(제작 불가 사유 등)을 그대로 쓰되, 패널을 어디로 옮겨도 보이도록 복제 버튼 오른쪽 위에 띄운다
-- (바로 위는 1줄 버튼을, 아래는 마우스 포인터에 가리므로 오른쪽 위)
local function MirrorTooltip(dst, src)
    dst:SetScript("OnEnter", function()
        local onEnter = src:GetScript("OnEnter")
        if onEnter then onEnter(src) end
        if GameTooltip:IsShown() and GameTooltip:GetOwner() == src then
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("BOTTOMLEFT", dst, "TOPRIGHT")
        end
    end)
    dst:SetScript("OnLeave", function()
        local onLeave = src:GetScript("OnLeave")
        if onLeave then onLeave(src) else GameTooltip_Hide() end
    end)
end

-- '제작 (확인 생략)' 버튼을 구분하는 주황색 글자 (마우스 오버 시 밝은 주황, 비활성 시 기본 회색)
local orangeFont = CreateFont("GatheredOrderButtonsOrangeFont")
orangeFont:CopyFontObject(GameFontNormal)
orangeFont:SetTextColor(1, 0.35, 0.1)
local orangeHighlightFont = CreateFont("GatheredOrderButtonsOrangeHighlightFont")
orangeHighlightFont:CopyFontObject(GameFontHighlight)
orangeHighlightFont:SetTextColor(1, 0.62, 0.45)

-- SavedVariables는 파일 실행 뒤에 로드되므로, 쓸 때마다 이 함수로 꺼낸다
local function DB()
    GatheredOrderButtonsDB = GatheredOrderButtonsDB or {}
    return GatheredOrderButtonsDB
end

-- atlas 그림의 각 변을 비율만큼 잘라 텍스처에 입힌다. atlas가 없으면 false
local function SetAtlasCropped(tex, atlas, cropX, cropY)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not info then return false end
    local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local dx, dy = (r - l) * cropX, (b - t) * cropY
    tex:SetTexture(info.file or info.filename)
    tex:SetTexCoord(l + dx, r - dx, t + dy, b - dy)
    return true
end

-- 텍스처를 버튼 각 변에서 비율만큼 띄워 배치한다
local function SetInset(tex, ratio)
    local pad = CORNER_BUTTON_SIZE * ratio
    tex:SetPoint("TOPLEFT", pad, -pad)
    tex:SetPoint("BOTTOMRIGHT", -pad, pad)
end

-- 제목 줄 버튼: 닫기/최소화와 같은 금테 디자인을 위해 최소화 버튼 그림을 바탕으로 쓴다
local function NewCornerButton(parent, anchor)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(CORNER_BUTTON_SIZE, CORNER_BUTTON_SIZE)
    b:SetPoint("RIGHT", anchor, "LEFT", -CORNER_GAP, 0)
    b:SetNormalAtlas("RedButton-Condense")
    b:SetPushedAtlas("RedButton-Condense-Pressed")
    b:SetHighlightAtlas("RedButton-Highlight", "ADD")
    return b
end

local function MoneyText(amount)
    local text = GetMoneyString(amount, true)
    return text ~= "" and text or "0"
end

-- 손님이 제공한 재료 칸을 빼고, Auctionator에 저장된 가격으로 내가 부담할 재료비를 계산한다.
-- Auctionator의 CalculateCraftCost와 같은 방식: 상점 가격이 있으면 상점 가격, 없으면 경매장 가격.
-- 고른 재료는 고른 품질로, 아직 고르지 않은 필수 재료는 가장 싼 품질로 계산한다.
-- 돌려주는 값: 금액(계산할 수 없으면 nil), 가격을 모르는 재료가 있는지
local function CalculateOwnCost(ov)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    local form = ov.OrderDetails and ov.OrderDetails.SchematicForm
    local schematic = form and form.recipeSchematic
    local transaction = form and form:GetTransaction()
    if not (api and schematic and transaction) then return nil end

    local function UnitPrice(itemID)
        return api.GetVendorPriceByItemID(AUCTIONATOR_CALLER, itemID)
            or api.GetAuctionPriceByItemID(AUCTIONATOR_CALLER, itemID)
    end

    local provided = ov.reagentSlotProvidedByCustomer or {}
    local total, missing = 0, false
    for slotIndex, slot in ipairs(schematic.reagentSlotSchematics) do
        if #slot.reagents > 0 and not provided[slotIndex] then
            local selected = 0
            local allocations = transaction:GetAllocations(slotIndex)
            if allocations then
                selected = allocations:Accumulate()
                for _, reagent in ipairs(slot.reagents) do
                    local allocation = reagent.itemID and allocations:FindAllocationByReagent(reagent)
                    local quantity = allocation and allocation:GetQuantity() or 0
                    if quantity > 0 then
                        local price = UnitPrice(reagent.itemID)
                        if price then total = total + price * quantity else missing = true end
                    end
                end
            end
            if slot.reagentType == Enum.CraftingReagentType.Basic and selected < slot.quantityRequired then
                local cheapest
                for _, reagent in ipairs(slot.reagents) do
                    local price = reagent.itemID and UnitPrice(reagent.itemID)
                    if price and (not cheapest or price < cheapest) then cheapest = price end
                end
                if cheapest then
                    total = total + cheapest * (slot.quantityRequired - selected)
                else
                    missing = true
                end
            end
        end
    end
    return total, missing
end

-- 버튼 영역을 펼쳤을 때 패널 높이 (켜져 있는 보수/재료비 줄 수만큼 늘어난다)
local function ExpandedHeight()
    local rows = (DB().hideRewards and 0 or 1) + (DB().hideCost and 0 or 1)
    return EXPANDED_HEIGHT + rows * (INFO_ROW_HEIGHT + ROW_GAP)
end

-- 초기화된 저장값을 패널에 바로 적용하는 함수 (패널을 만들 때 채움, '/gob reset'에서 사용)
local resetPanel

local function NewButton(parent, onClick, src)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetHeight(BUTTON_HEIGHT)
    -- 비활성 상태에서도 툴팁(제작 불가 사유 등)이 뜨도록 마우스 진입/이탈 이벤트를 받는다 (원래 버튼과 같은 설정)
    b:SetMotionScriptsWhileDisabled(true)
    b:Hide()
    b:SetScript("OnClick", onClick)
    MirrorTooltip(b, src)
    return b
end

-- 글자가 실제로 바뀌었을 때만 글자와 폭을 다시 맞추고, 바뀌었는지 돌려준다
local function SetTextFit(b, text)
    if not text or text == b:GetText() then return false end
    b:SetText(text)
    b:SetWidth(math.max(MIN_BUTTON_WIDTH, b:GetTextWidth() + TEXT_PADDING))
    return true
end

local function CreatePanel(ov)
    local info = ov.OrderInfo
    local back, start, release = info.BackButton, info.StartOrderButton, info.ReleaseOrderButton
    local create, complete = ov.CreateButton, ov.CompleteOrderButton
    if not (back and start and release and create and complete) then return end

    local panel = CreateFrame("Frame", "GatheredOrderButtonsPanel", ov, "BackdropTemplate")
    -- 블리자드가 '고객 참고 사항' 입력칸을 HIGH strata로 띄워 두었으므로, 그 위에서도 클릭되도록 패널도 HIGH로 올린다.
    -- (이 때문에 가방 등 MEDIUM strata의 다른 창보다도 위에 그려진다)
    panel:SetFrameStrata("HIGH")
    panel:SetFrameLevel(ov:GetFrameLevel() + 100)
    panel:SetClampedToScreen(true)
    panel:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = INSET, right = INSET, top = INSET, bottom = INSET },
    })
    panel:SetBackdropColor(0, 0, 0, 0.5)

    -- 버튼이 없는 빈 곳(테두리 안쪽 여백)을 끌어서 옮긴다
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    -- 끄는 도중 주문 화면이 닫혀도 마우스를 계속 따라다니지 않게 이동을 끝낸다
    panel:SetScript("OnHide", panel.StopMovingOrSizing)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- 위치는 직접 저장하므로 블리자드 레이아웃 캐시에는 남기지 않는다
        self:SetUserPlaced(false)
        -- 최소화/펼치기로 높이가 바뀌어도 제목 줄이 제자리에 있도록 왼쪽 위 모서리 기준으로 저장한다
        local left, top = self:GetLeft(), self:GetTop()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        DB().panelPoint = { "TOPLEFT", "BOTTOMLEFT", left, top }
    end)

    -- 제목 줄: 반투명 띠, 왼쪽에 애드온 아이콘, 오른쪽에 보수/재료비/투명도/최소화/닫기 버튼.
    -- 띠는 마우스를 받지 않으므로 끌면 패널이 옮겨진다.
    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", INSET, -INSET)
    titleBar:SetPoint("TOPRIGHT", -INSET, -INSET)
    titleBar:SetHeight(TITLE_HEIGHT)
    local titleBg = titleBar:CreateTexture(nil, "BACKGROUND")
    titleBg:SetAllPoints()
    titleBg:SetColorTexture(0.2, 0.2, 0.2, 0.5)
    -- 애드온 아이콘 (이름은 길어서 아이콘으로 대신한다). 아래 버튼들의 왼쪽 끝(PADDING)에 맞춘다
    local titleIcon = titleBar:CreateTexture(nil, "OVERLAY")
    titleIcon:SetSize(TITLE_ICON_SIZE, TITLE_ICON_SIZE)
    titleIcon:SetPoint("LEFT", PADDING - INSET, 0)
    titleIcon:SetTexture("Interface\\AddOns\\GatheredOrderButtons\\Icon")

    local closeBtn = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
    closeBtn:SetSize(CORNER_BUTTON_SIZE, CORNER_BUTTON_SIZE)
    closeBtn:SetPoint("RIGHT", 0, 0)
    closeBtn:SetScript("OnClick", function() panel:Hide() end)
    -- 패널은 주문 화면(ov)의 자식이므로, 닫은 뒤 주문 화면을 다시 열 때 다시 보여준다
    ov:HookScript("OnShow", function() panel:Show() end)

    -- 최소화 버튼 그림: 블리자드 창 접기/펼치기 아이콘(atlas)을 쓰고, 없으면 글자로 대신한다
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
    end

    -- 투명도 막대: 패널 바로 위 오른쪽에 붙는 작은 창 (폭은 패널의 ALPHA_BAR_WIDTH_RATIO). 패널 전체(버튼, 글자, 배경)의 투명도를 조절한다.
    -- 막대 자체는 패널 투명도의 영향을 받지 않아 항상 또렷하게 보인다.
    local alphaBar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    alphaBar:SetIgnoreParentAlpha(true)
    alphaBar:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT")  -- 폭은 Layout에서 패널 폭에 맞춘다
    alphaBar:SetHeight(ALPHA_BAR_HEIGHT)
    alphaBar:SetBackdrop(panel:GetBackdrop())
    alphaBar:SetBackdropColor(0, 0, 0, 0.85)
    alphaBar:EnableMouse(true)
    alphaBar:Hide()

    local slider = CreateFrame("Frame", nil, alphaBar, "MinimalSliderWithSteppersTemplate")
    slider:SetScale(ALPHA_SLIDER_SCALE)
    slider:SetPoint("LEFT", INSET, 0)
    -- 오른쪽에 막대 닫기 버튼(앞뒤 여백 포함)과 '100%' 글자 자리를 남긴다.
    -- 슬라이더만 배율이 달라서, 막대 단위인 닫기 버튼 자리는 배율로 나눠 맞춘다.
    local closeArea = INSET + BAR_CLOSE_GAP + BAR_CLOSE_SIZE + BAR_CLOSE_GAP * 2
    slider:SetPoint("RIGHT", -closeArea / ALPHA_SLIDER_SCALE - ALPHA_TEXT_WIDTH, 0)

    local closeBar = CreateFrame("Button", nil, alphaBar)
    closeBar:SetSize(BAR_CLOSE_SIZE, BAR_CLOSE_SIZE)
    closeBar:SetPoint("RIGHT", -INSET - BAR_CLOSE_GAP, 0)
    closeBar:SetNormalAtlas("common-icon-redx")
    closeBar:SetHighlightAtlas("common-icon-redx", "ADD")
    closeBar:SetScript("OnClick", function() alphaBar:Hide() end)

    -- 값 글자는 원래 오른쪽 화살표에서 25만큼 떨어져 막대 밖으로 나가므로, 닫기 버튼 바로 왼쪽에 오른쪽 정렬로 둔다
    slider.RightText:ClearAllPoints()
    slider.RightText:SetPoint("RIGHT", closeBar, "LEFT", -BAR_CLOSE_GAP * 2, 0)
    slider.RightText:SetJustifyH("RIGHT")
    local function SetPanelAlpha(alpha)
        alpha = math.floor(alpha * 10 + 0.5) / 10  -- 0.1 단위로 맞춘다
        panel:SetAlpha(alpha)
        DB().alpha = alpha
    end
    slider:Init(DB().alpha or MAX_ALPHA, MIN_ALPHA, MAX_ALPHA, ALPHA_STEPS, {
        [MinimalSliderWithSteppersMixin.Label.Right] = function(value)
            return ("%d%%"):format(math.floor(value * 100 + 0.5))
        end,
    })
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        SetPanelAlpha(value)
    end, alphaBar)

    -- 투명도 버튼: 누를 때마다 투명도 막대를 열고 닫는다
    local alphaBtn = NewCornerButton(titleBar, minBtn)
    local eye = alphaBtn:CreateTexture(nil, "OVERLAY")  -- 버튼 배경(Normal/Pushed) 위에 그려 화살표를 가린다
    if SetAtlasCropped(eye, EYE_BUTTON, EYE_CROP, EYE_CROP) then SetInset(eye, EYE_INSET) end
    alphaBtn:SetScript("OnClick", function() alphaBar:SetShown(not alphaBar:IsShown()) end)

    -- 보수/재료비 토글 버튼: 누를 때마다 해당 줄을 켜고 끈다. 꺼져 있으면 아이콘을 흐리게 그린다.
    -- refreshInfo는 아래에서 보수/재료비 줄을 만든 뒤 채운다
    local refreshInfo
    local function NewToggleButton(anchor, icon, dbKey, tooltip)
        local b = NewCornerButton(titleBar, anchor)
        local fill = b:CreateTexture(nil, "OVERLAY", nil, 0)
        if SetAtlasCropped(fill, FILL_BUTTON, FILL_CROP_X, FILL_CROP_Y) then SetInset(fill, EYE_INSET) end
        local tex = b:CreateTexture(nil, "OVERLAY", nil, 1)
        tex:SetAtlas(icon)
        SetInset(tex, ICON_INSET)
        b.UpdateIcon = function()
            local off = DB()[dbKey] or false
            tex:SetDesaturated(off)
            tex:SetAlpha(off and 0.4 or 1)
        end
        b:SetScript("OnClick", function()
            DB()[dbKey] = not DB()[dbKey]
            refreshInfo()
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tooltip)
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        return b
    end
    local costToggle = NewToggleButton(alphaBtn, COST_ICON, "hideCost", L.TOGGLE_COST)
    local rewardToggle = NewToggleButton(costToggle, REWARD_ICON, "hideRewards", L.TOGGLE_REWARDS)

    -- 버튼 영역. 최소화하면 이 프레임만 숨기고 패널은 제목 줄 높이로 줄인다
    local content = CreateFrame("Frame", nil, panel)
    content:SetAllPoints()

    local function SetMinimized(minimized)
        content:SetShown(not minimized)
        panel:SetHeight(minimized and MINIMIZED_HEIGHT or ExpandedHeight())
        SetMinimizeIcon(minimized)
    end
    minBtn:SetScript("OnClick", function()
        DB().minimized = not DB().minimized
        SetMinimized(DB().minimized)
    end)

    -- 저장된 최소화 상태/투명도/위치를 적용한다 (저장값이 없으면 기본값)
    local function ApplySaved()
        refreshInfo()  -- 보수/재료비 줄 표시 여부와 내용도 저장값에 맞춘다
        SetMinimized(DB().minimized)
        local alpha = DB().alpha or MAX_ALPHA
        panel:SetAlpha(alpha)
        slider:SetValue(alpha)  -- 막대 위치도 맞춘다
        local saved = DB().panelPoint
        panel:ClearAllPoints()
        if saved then
            panel:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
        else
            panel:SetPoint("TOPLEFT", ov.OrderDetails or ov, "TOPLEFT", DEFAULT_X, DEFAULT_Y)
        end
    end
    -- SavedVariables는 파일 실행 뒤에 로드되므로 패널이 보일 때마다 적용한다
    panel:SetScript("OnShow", ApplySaved)
    resetPanel = function()
        alphaBar:Hide()
        ApplySaved()
        -- 닫아 둔 상태에서 초기화하면 주문 화면이 열려 있을 때 다시 보여준다
        if ov:IsVisible() then panel:Show() end
    end

    -- 줄마다 칸 하나. 같은 칸의 버튼들은 상황에 따라 하나만(또는 제작 두 개만) 보인다
    local slots = {}
    for i = 1, 2 do
        local slot = CreateFrame("Frame", nil, content)
        local y = -CONTENT_TOP - PADDING - (i - 1) * (BUTTON_HEIGHT + ROW_GAP)
        slot:SetHeight(BUTTON_HEIGHT)
        slot:SetPoint("TOPLEFT", PADDING, y)
        slot:SetPoint("TOPRIGHT", -PADDING, y)
        slots[i] = slot
    end

    local backBtn = NewButton(slots[1], function() back:Click() end, back)
    backBtn:SetPoint("LEFT")
    local releaseBtn = NewButton(slots[1], function() release:Click() end, release)
    releaseBtn:SetPoint("LEFT")
    local startBtn = NewButton(slots[2], function() start:Click() end, start)
    startBtn:SetPoint("LEFT")

    local normalBtn = NewButton(slots[2], function() create:Click() end, create)
    local skipBtn = NewButton(slots[2], function()
        -- 같은 하드웨어 클릭 이벤트 안에서 제작과 팝업 수락을 모두 처리한다
        local before = GetVisiblePopups()
        create:Click()
        AcceptNewPopups(before)
    end, create)
    skipBtn:SetNormalFontObject(orangeFont)
    skipBtn:SetHighlightFontObject(orangeHighlightFont)
    skipBtn:SetPoint("LEFT")
    normalBtn:SetPoint("LEFT", skipBtn, "RIGHT", GAP_X, 0)
    local completeBtn = NewButton(slots[2], function() complete:Click() end, complete)
    completeBtn:SetPoint("LEFT")

    -- 제작 후에는 1줄이 비므로, 아래 '주문 완료' 버튼을 누르라는 안내 문구를 보여준다
    local completeHint = slots[1]:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    -- 아래 '주문 완료' 버튼과 왼쪽 끝을 맞추되, 버튼 테두리가 안쪽에 그려지므로 글자를 조금 띄운다
    completeHint:SetPoint("LEFT", HINT_INDENT_X, 0)
    completeHint:SetText(L.COMPLETE_HINT)
    completeHint:Hide()

    -- 보수 줄: 의뢰인이 주는 돈(수수료 - 무역연합 몫 = '당신의 몫')과 아이템/화폐 보상
    local infoTop = -CONTENT_TOP - PADDING - 2 * BUTTON_HEIGHT - ROW_GAP
    local function NewInfoRow(label)
        local row = CreateFrame("Frame", nil, content)
        row:SetHeight(INFO_ROW_HEIGHT)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.label:SetPoint("LEFT", HINT_INDENT_X, 0)
        row.label:SetText(label)
        row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.value:SetPoint("LEFT", row.label, "RIGHT", GAP_X, 0)
        return row
    end
    local rewardRow = NewInfoRow(L.REWARD_LABEL)
    local costRow = NewInfoRow(L.COST_LABEL)

    -- 보수 아이템/화폐 아이콘. 필요한 만큼만 만들어 다시 쓴다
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
                local info = C_CurrencyInfo.GetCurrencyInfo(reward.currencyType)
                b.icon:SetTexture(info and info.iconFileID)
            end
            b.count:SetText(reward.count > 1 and reward.count or "")
            b:Show()
        end
        for i = #rewards + 1, #rewardIcons do rewardIcons[i]:Hide() end
    end

    -- 재료비 줄: Auctionator가 없거나 계산 중 오류가 나면 '불러올 수 없음'
    local function UpdateCost()
        local ok, total, missing = pcall(CalculateOwnCost, ov)
        if ok and total then
            costRow.value:SetText(MoneyText(total) .. (missing and " " .. L.COST_PARTIAL or ""))
        else
            costRow.value:SetText(L.COST_UNAVAILABLE)
        end
    end

    local function RowWidth(row)
        local width = HINT_INDENT_X + row.label:GetStringWidth() + GAP_X + row.value:GetStringWidth()
        if row == rewardRow then
            for _, b in ipairs(rewardIcons) do
                if b:IsShown() then width = width + GAP_X + INFO_ICON_SIZE end
            end
        end
        return width
    end

    -- 버튼 폭이 바뀌면 패널 폭을 가장 넓은 줄에 맞춘다
    local function Layout()
        local craftWidth = skipBtn:GetWidth() + GAP_X + normalBtn:GetWidth()
        local widest = math.max(craftWidth, backBtn:GetWidth(), startBtn:GetWidth(),
            releaseBtn:GetWidth(), completeBtn:GetWidth(), completeHint:GetStringWidth() + HINT_INDENT_X)
        if rewardRow:IsShown() then widest = math.max(widest, RowWidth(rewardRow)) end
        if costRow:IsShown() then widest = math.max(widest, RowWidth(costRow)) end
        -- 제목 줄에는 애드온 아이콘 오른쪽에 보수/재료비/투명도/최소화/닫기 버튼 자리가 필요하다
        local titleWidth = TITLE_ICON_SIZE + GAP_X + (CORNER_BUTTON_SIZE + CORNER_GAP) * 5
        local panelWidth = math.max(widest + PADDING * 2, titleWidth + PADDING + INSET)
        panel:SetWidth(panelWidth)
        alphaBar:SetWidth(panelWidth * ALPHA_BAR_WIDTH_RATIO)
    end

    -- 원래 버튼들의 표시 여부/활성 상태/글자를 따라간다 (버튼 영역이 보일 때만 동작)
    local function Mirror(dst, src, shown)
        dst:SetShown(shown)
        if not shown then return false end
        dst:SetEnabled(src:IsEnabled())
        return SetTextFit(dst, src:GetText())
    end

    local sync = CreateFrame("Frame", nil, content)
    sync:SetScript("OnUpdate", function()
        -- '뒤로'와 '주문 취소'는 같은 칸이므로 겹치지 않게 '주문 취소'를 우선한다
        local changed = Mirror(backBtn, back, back:IsShown() and not release:IsShown())
        changed = Mirror(startBtn, start, start:IsShown()) or changed
        changed = Mirror(releaseBtn, release, release:IsShown()) or changed
        changed = Mirror(completeBtn, complete, complete:IsShown() and not release:IsShown()) or changed
        completeHint:SetShown(completeBtn:IsShown() and not backBtn:IsShown())

        local craftShown = create:IsShown() and release:IsShown()
        if Mirror(normalBtn, create, craftShown) then
            SetTextFit(skipBtn, L.SKIP_FORMAT:format(normalBtn:GetText()))
            changed = true
        end
        skipBtn:SetShown(craftShown)
        skipBtn:SetEnabled(normalBtn:IsEnabled())

        if changed then Layout() end
    end)

    -- 보수/재료비 줄의 표시 여부, 위치, 내용을 맞추고 패널 크기를 다시 계산한다
    refreshInfo = function()
        local showRewards, showCost = not DB().hideRewards, not DB().hideCost
        rewardRow:SetShown(showRewards)
        costRow:SetShown(showCost)
        local y = infoTop
        for _, row in ipairs({ rewardRow, costRow }) do
            if row:IsShown() then
                y = y - ROW_GAP
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", PADDING, y)
                row:SetPoint("TOPRIGHT", -PADDING, y)
                y = y - INFO_ROW_HEIGHT
            end
        end
        if showRewards then UpdateRewards() end
        if showCost then UpdateCost() end
        rewardToggle.UpdateIcon()
        costToggle.UpdateIcon()
        if not DB().minimized then panel:SetHeight(ExpandedHeight()) end
        Layout()
    end

    -- 주문이 바뀌거나 보수가 나중에 도착하면 보수를, 재료 배정이 바뀌거나 Auctionator 가격이 갱신되면 재료비를 다시 계산한다.
    -- 손님이 제공한 재료 칸은 SchematicPostInit에서 정해지므로 그 뒤에 계산한다.
    local function RefreshIfShown() if panel:IsShown() then refreshInfo() end end
    hooksecurefunc(ov, "SetOrder", RefreshIfShown)
    hooksecurefunc(ov, "UpdateRewards", RefreshIfShown)
    hooksecurefunc(ov, "SchematicPostInit", RefreshIfShown)
    local form = ov.OrderDetails and ov.OrderDetails.SchematicForm
    if form and form.RegisterCallback and ProfessionsRecipeSchematicFormMixin then
        form:RegisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, RefreshIfShown, panel)
    end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.RegisterForDBUpdate then
        pcall(api.RegisterForDBUpdate, AUCTIONATOR_CALLER, RefreshIfShown)
    end

    SetTextFit(normalBtn, create:GetText() or L.CRAFT)
    SetTextFit(skipBtn, L.SKIP_FORMAT:format(normalBtn:GetText()))
    -- 이미 주문 화면이 열린 상태에서 만들어지면 OnShow가 오지 않으므로 바로 한 번 배치
    if panel:IsVisible() then ApplySaved() else refreshInfo() end
end

local function Init()
    local ov = ProfessionsFrame and ProfessionsFrame.OrdersPage and ProfessionsFrame.OrdersPage.OrderView
    -- 패치로 블리자드 프레임 이름이 바뀌면 에러 대신 조용히 비활성화
    if ov and ov.OrderInfo then CreatePanel(ov) end
end

-- '/gob reset' (또는 '/gatheredorderbuttons reset'): 패널 위치, 최소화 상태, 투명도, 표시 설정을 처음 상태로 되돌린다
SLASH_GATHEREDORDERBUTTONS1 = "/gob"
SLASH_GATHEREDORDERBUTTONS2 = "/gatheredorderbuttons"
SlashCmdList.GATHEREDORDERBUTTONS = function(msg)
    if strtrim(msg):lower() == "reset" then
        wipe(DB())
        if resetPanel then resetPanel() end
        print(L.RESET_DONE)
    else
        print(L.SLASH_USAGE)
    end
end

if C_AddOns.IsAddOnLoaded("Blizzard_Professions") then
    Init()
else
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self, _, name)
        if name == "Blizzard_Professions" then
            Init()
            self:UnregisterEvent("ADDON_LOADED")
        end
    end)
end
