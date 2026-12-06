-- 주문 제작 화면 위에 떠 있는 버튼 패널. 버튼은 모두 원래 블리자드 버튼을 대신 눌러주는 복제본이다.
-- 버튼은 왼쪽 정렬된 고정 칸에 진행 단계별로 바뀌어 나타나므로, 주문 하나를 마우스 이동 없이 처리할 수 있다.
--   1줄: 뒤로 → 주문 취소 → (제작 후) 주문 완료 안내 문구
--   2줄: 주문 시작 → 제작 (확인 생략) → 주문 완료 (설정에서 확인 생략 대신 일반 '제작'을 고를 수 있다)
--   (켜져 있으면) 보수 줄
--   (켜져 있으면) 재료비 줄 (Auctionator 가격, 손님이 제공한 재료 제외).
--     같은 줄 오른쪽 끝에 마무리 재료 칸과 집중 버튼 (켜져 있고 해당 제작법에 있을 때만)
-- 제목 줄의 외관 설정 버튼(눈)으로 투명도와 패널 크기(0.7~1.5배)를,
-- 설정 버튼(톱니바퀴)으로 각 요소의 자리(4행 2열 격자)와 사용 여부를 바꾸고, 배치나 모든 설정을 초기화한다.
-- 위치, 최소화 상태, 투명도, 표시 항목, 배치, 크기는 GatheredOrderButtonsDB에 저장되며 '/gob reset'(또는 '/gatheredorderbuttons reset')으로 초기화한다.
-- 번역 글자는 Locales/*.lua 에서 채운다.
local _, ns = ...
local L = ns.L
local MAX_POPUPS = STATICPOPUP_NUMDIALOGS or 4
local PADDING = 10
local ROW_GAP = 6
local GAP_X = 4
local TEXT_PADDING = 32
local MODE_BUTTON_PADDING = 24  -- 설정 화면 제목 줄 버튼(완료/취소)의 글자 양옆 여백 합
local GREEN_R, GREEN_G, GREEN_B = 0.2, 1, 0.2  -- 완료 버튼 색 (흑백 버튼 그림에 곱하는 색. 1이 가장 밝다)
local DONE_GLOW_ALPHA = 0.35  -- 완료 버튼을 더 밝게 하려고 위에 더해 그리는 그림의 세기 (0이면 안 밝힘)
local BUTTON_HEIGHT = 22
local MIN_BUTTON_WIDTH = 90
local HINT_INDENT_X = 4  -- 주문 완료 안내 문구의 왼쪽 들여쓰기 (대략 공백 한 칸)
local INSET = 4  -- 패널 테두리 두께
local TITLE_HEIGHT = 22
local CORNER_BUTTON_SIZE = 20  -- 제목 줄의 설정/외관 설정/최소화/닫기 버튼 크기
local CORNER_GAP = 2  -- 제목 줄 버튼 사이 간격
-- 제목 줄의 금테 버튼은 최소화 버튼 그림에서 금테만 잘라 쓰고, 안쪽은 빨간색으로 칠한 뒤 아이콘을 얹는다
local FRAME_RATIO = 0.22  -- 버튼 크기에서 금테가 차지하는 비율 (각 변)
local EYE_BUTTON = "128-redbutton-visibilityon"  -- 외관 설정 버튼 그림 (눈)
local EYE_CROP = 0.25  -- 눈 그림에서 각 변을 잘라낼 비율 (원래 테두리 제거)
local MIN_ALPHA, MAX_ALPHA = 0.1, 1  -- 투명도 범위 (0.01 단위)
local DEFAULT_ALPHA = 0.9  -- 처음 투명도 (배경은 불투명하므로 100%면 뒤가 보이지 않는다)
local SLIDER_SCALE = 0.8  -- 외관 설정 막대 안 슬라이더와 숫자 입력칸의 크기 배율
local SLIDER_WIDTH = 140  -- 슬라이더 폭 (막대 기준)
local BAR_PADDING = 6  -- 외관 설정 막대의 안쪽 여백
local BAR_ROW_HEIGHT = 20  -- 외관 설정 막대의 한 줄 높이
local BAR_CLOSE_SIZE = 14  -- 외관 설정 막대 닫기 버튼 크기
local SETTINGS_ICON = "questlog-icon-setting"  -- 설정 버튼 아이콘 (톱니바퀴)
local FILL_R, FILL_G, FILL_B = 0.36, 0.04, 0.03  -- 금테 버튼 안쪽 빨간색
local CONCENTRATION_ICON = "Interface\\ICONS\\UI_Concentration"
local ICON_INSET = 0.18  -- 아이콘을 버튼 각 변에서 띄울 비율
local INFO_ROW_HEIGHT = 20  -- 보수/재료비 줄 높이
local INFO_ICON_SIZE = 20  -- 보수 아이템 아이콘 크기
local CHOICE_ICON_SIZE = 24  -- 집중 버튼과 마무리 재료 칸 크기
local CHOICE_GROUP_GAP = 6  -- 마무리 재료 칸과 집중 버튼 사이 간격
local HOLDER_COLOR, HOLDER_HOVER = 0.12, 0.3  -- 설정 화면 요소 이름표 배경 밝기 (평소, 사용 안 함에서 마우스를 올렸을 때)
local REMOVE_BUTTON_SIZE = 14  -- 패널 설정 화면에서 요소 이름표의 '사용 안 함(x)' 버튼 크기
-- 배치 격자: 4행 2열. 요소는 칸 하나씩 차지하고, ①(뒤로/주문 취소)과 ④(보수)는 늘 행 전체(2열)를 차지한다.
-- 버튼 요소가 있는 행은 항상 자리를 지키고, 정보 요소만 있는 행은 보일 것이 없으면 접힌다.
-- 열 폭은 그 열에서 가장 넓은 요소에 맞춘다 (행 전체를 쓰는 요소는 열 폭 계산에서 빠진다).
-- 쓰지 않는 요소는 배치에서 false. 모든 요소를 쓰지 않을 수 있다.
local GRID_ROWS, GRID_COLS = 4, 2
local COL_GAP = GAP_X
local ELEMENTS = { "back", "progress", "reward", "mats", "choices" }
local BUTTON_ELEMENT = { back = true, progress = true }
local SPAN_ELEMENT = { back = true, reward = true }
local DEFAULT_LAYOUT = { back = { 1, 1 }, progress = { 2, 1 } }
local EDIT_CELL_MIN_WIDTH = 140  -- 배치 편집 화면의 칸 최소 폭
local MIN_SCALE, MAX_SCALE = 0.7, 1.5  -- 창 크기 범위 (단위 없이 자유롭게)
local SIZE_BOX_WIDTH, SIZE_BOX_HEIGHT = 40, 20  -- 투명도/크기 숫자 입력칸 크기 (SLIDER_SCALE 배율 적용 전)
local GRIP_SIZE = 16  -- 창 크기 조절 손잡이 크기
local GRIP_OFFSET = 6  -- 손잡이를 패널 오른쪽 아래 모서리 밖으로 내미는 정도 (버튼을 가리지 않게)
local AUCTIONATOR_CALLER = "GatheredOrderButtons"  -- Auctionator API에 넘기는 호출자 이름
local CONTENT_TOP = INSET + TITLE_HEIGHT  -- 버튼 영역이 시작되는 위치 (패널 위쪽 기준)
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
-- 원래 버튼은 dst.src에 두므로, 마무리 재료 칸처럼 원래 버튼이 바뀌는 경우 dst.src만 갈아 끼우면 된다
local function MirrorTooltip(dst, source)
    dst.src = source
    dst:SetScript("OnEnter", function()
        local src = dst.src
        local onEnter = src:GetScript("OnEnter")
        if onEnter then onEnter(src) end
        if GameTooltip:IsShown() and GameTooltip:GetOwner() == src then
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("BOTTOMLEFT", dst, "TOPRIGHT")
        end
    end)
    dst:SetScript("OnLeave", function()
        local src = dst.src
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

-- 배치 표 복사. 칸은 { 행, 열 } (행 전체를 쓰는 요소는 열이 1), 쓰지 않는 요소는 false
local function CopyLayout(src)
    local t = {}
    for _, key in ipairs(ELEMENTS) do
        local cell = src[key]
        t[key] = cell and { cell[1], SPAN_ELEMENT[key] and 1 or cell[2] } or false
    end
    return t
end

-- 2.1.0까지 제목 줄 + 버튼으로 켜고 끄던 표시 항목을 새 배치로 옮긴다 (배치가 아직 저장되지 않았을 때 한 번만).
-- 그때 화면과 같은 순서로 놓는다: 3행 보수, 4행 재료비(1열)와 마무리 재료/집중(2열). 저장값이 없던 항목은 꺼져 있던 것이다.
local OLD_TOGGLE_KEYS = { "showRewards", "showCost", "showConcentration", "showFinishing" }
local function MigrateOldToggles(db)
    if db.layout ~= nil then return end
    local found = false
    for _, key in ipairs(OLD_TOGGLE_KEYS) do
        if db[key] ~= nil then found = true end
    end
    if not found then return end
    local layout = CopyLayout(DEFAULT_LAYOUT)
    if db.showRewards then layout.reward = { 3, 1 } end
    if db.showCost then layout.mats = { 4, 1 } end
    if db.showFinishing or db.showConcentration then
        layout.choices = { 4, 2 }
        db.choiceNoFinishing = not db.showFinishing or nil
        db.choiceNoConcentration = not db.showConcentration or nil
    end
    db.layout = layout
    for _, key in ipairs(OLD_TOGGLE_KEYS) do db[key] = nil end
end

-- 저장된 배치를 검사해서 돌려준다. 없거나 잘못되었으면(칸이 겹침, 범위를 벗어남) 기본 배치
local function GetLayout()
    MigrateOldToggles(DB())
    local saved = DB().layout
    if type(saved) == "table" then
        local used, ok = {}, true
        local function Use(row, col)
            if used[row * 10 + col] then ok = false end
            used[row * 10 + col] = true
        end
        for _, key in ipairs(ELEMENTS) do
            local cell = saved[key]  -- false/nil: 쓰지 않는 요소
            local valid = type(cell) == "table" and type(cell[1]) == "number" and type(cell[2]) == "number"
                and cell[1] >= 1 and cell[1] <= GRID_ROWS and cell[2] >= 1 and cell[2] <= GRID_COLS
            if valid then
                Use(cell[1], SPAN_ELEMENT[key] and 1 or cell[2])
                if SPAN_ELEMENT[key] then Use(cell[1], 2) end
            elseif cell then
                ok = false
            end
        end
        if ok then return CopyLayout(saved) end
    end
    return CopyLayout(DEFAULT_LAYOUT)
end

-- 배치에서 (행, 열) 칸을 차지한 요소 이름. 행 전체를 쓰는 요소는 두 칸 모두를 차지한다
local function ElementAt(layout, row, col)
    for key, cell in pairs(layout) do
        if cell and cell[1] == row and (SPAN_ELEMENT[key] or cell[2] == col) then return key end
    end
end

-- atlas 그림에서 비율로 지정한 영역만 텍스처에 입힌다 (0 = 왼쪽/위, 1 = 오른쪽/아래)
local function SetAtlasRegion(tex, atlas, left, right, top, bottom)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not info then return end
    local l, t = info.leftTexCoord, info.topTexCoord
    local w, h = info.rightTexCoord - l, info.bottomTexCoord - t
    tex:SetTexture(info.file or info.filename)
    tex:SetTexCoord(l + w * left, l + w * right, t + h * top, t + h * bottom)
end

-- 버튼 안의 영역(비율)에 놓이는 텍스처를 만든다. 조각 사이에 틈이 생기지 않도록 픽셀 맞춤을 끈다
local function NewButtonTexture(b, layer, left, right, top, bottom)
    local tex = b:CreateTexture(nil, layer)
    tex:SetSnapToPixelGrid(false)
    tex:SetTexelSnappingBias(0)
    tex:SetPoint("TOPLEFT", CORNER_BUTTON_SIZE * left, -CORNER_BUTTON_SIZE * top)
    tex:SetPoint("BOTTOMRIGHT", b, "TOPLEFT", CORNER_BUTTON_SIZE * right, -CORNER_BUTTON_SIZE * bottom)
    return tex
end

-- 제목 줄/토글 버튼: 닫기/최소화 버튼과 같은 금테만 최소화 버튼 그림에서 네 조각으로 잘라 그린다.
-- 그림 전체를 깔고 덮어 가리면 패널을 투명하게 할 때 가운데 화살표가 비치므로, 가운데는 아예 그리지 않는다.
-- b.inner: 금테 안쪽을 채우는 텍스처
local function NewCornerButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(CORNER_BUTTON_SIZE, CORNER_BUTTON_SIZE)
    local near, far = FRAME_RATIO, 1 - FRAME_RATIO
    local regions = { { 0, 1, 0, near }, { 0, 1, far, 1 }, { 0, near, near, far }, { far, 1, near, far } }
    local edges = {}
    for i, r in ipairs(regions) do edges[i] = NewButtonTexture(b, "ARTWORK", unpack(r)) end
    local function SetFrameAtlas(atlas)
        for i, r in ipairs(regions) do SetAtlasRegion(edges[i], atlas, unpack(r)) end
    end
    SetFrameAtlas("RedButton-Condense")
    b:SetScript("OnMouseDown", function() SetFrameAtlas("RedButton-Condense-Pressed") end)
    b:SetScript("OnMouseUp", function() SetFrameAtlas("RedButton-Condense") end)
    b:SetHighlightAtlas("RedButton-Highlight", "ADD")
    b.inner = NewButtonTexture(b, "ARTWORK", near, far, near, far)
    return b
end

local function MoneyText(amount)
    local text = GetMoneyString(amount, true)
    return text ~= "" and text or "0"
end

-- 손님이 제공한 재료 칸을 빼고, Auctionator에 저장된 가격으로 내가 부담할 재료비를 계산한다.
-- Auctionator의 CalculateCraftCost와 같은 방식: 상점 가격이 있으면 상점 가격, 없으면 경매장 가격.
-- 고른 재료는 고른 품질로, 아직 고르지 않은 필수 재료는 가장 싼 품질로 계산한다.
-- 저장된 가격이 없는 재료(귀속 마무리 재료 등)는 Auctionator처럼 0으로 친다.
-- 돌려주는 값: 금액 (계산할 수 없으면 nil)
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
    local total = 0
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
                        if price then total = total + price * quantity end
                    end
                end
            end
            if slot.reagentType == Enum.CraftingReagentType.Basic and selected < slot.quantityRequired then
                local cheapest
                for _, reagent in ipairs(slot.reagents) do
                    local price = reagent.itemID and UnitPrice(reagent.itemID)
                    if price and (not cheapest or price < cheapest) then cheapest = price end
                end
                if cheapest then total = total + cheapest * (slot.quantityRequired - selected) end
            end
        end
    end
    return total
end

-- 초기화된 저장값을 패널에 바로 적용하는 함수 (패널을 만들 때 채움, '/gob reset'에서 사용)
local resetPanel

-- 모든 설정 초기화 ('/gob reset', 설정 화면의 '모든 설정 초기화'): 저장값을 지우고 패널을 처음 상태로 되돌린다
local function ResetAllSettings()
    wipe(DB())
    if resetPanel then resetPanel() end
    print(L.RESET_DONE)
end

-- 되돌릴 수 없는 초기화 전에 묻는 확인 창. '예'를 누르면 onAccept를 부른다
local function Confirm(which, text, onAccept)
    StaticPopupDialogs[which] = StaticPopupDialogs[which] or {
        button1 = YES,
        button2 = NO,
        OnAccept = function(_, callback) callback() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopupDialogs[which].text = text
    StaticPopup_Show(which, nil, nil, onAccept)
end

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

-- 집중 버튼이나 마무리 재료 칸의 공통 모양: 아이콘 + 블리자드 집중 버튼과 같은 테두리
local function NewChoiceButton(row, source)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(CHOICE_ICON_SIZE, CHOICE_ICON_SIZE)
    b:SetMotionScriptsWhileDisabled(true)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0, 0, 0, 0.6)
    b.icon = b:CreateTexture(nil, "BORDER")
    b.icon:SetAllPoints()
    b:SetNormalAtlas("UI-HUD-ActionBar-IconFrame")
    b:SetHighlightAtlas("UI-HUD-ActionBar-IconFrame-Mouseover", "ADD")
    MirrorTooltip(b, source)
    return b
end

-- 마무리 재료 칸과 집중 버튼을 복제한 아이콘 묶음(⑥). 원래 화면의 '제작 세부 정보' 아래쪽을 그대로 따라간다.
-- 패널 설정에서 둘 중 하나씩 끌 수 있다(choiceNoFinishing, choiceNoConcentration).
-- group.Update(): 원래 상태를 반영하고, 아이콘 구성이 바뀌어 패널을 다시 배치해야 하면 true.
-- 보여 줄 아이콘이 있는지는 group.hasIcons (실제 표시 여부는 배치가 정한다)
local function NewChoiceGroup(parent, form)
    local group = CreateFrame("Frame", nil, parent)
    group:SetSize(1, CHOICE_ICON_SIZE)
    group.hasIcons = false
    group.GetContentWidth = function() return group:GetWidth() end
    group.Update = function() return false end
    local choices = form and form.Details and form.Details.CraftingChoicesContainer
    local concentrate = choices and choices.ConcentrateContainer
    local finishing = choices and choices.FinishingReagentSlotContainer
    local toggle = concentrate and concentrate.ConcentrateToggleButton
    if not (toggle and finishing) then return group end

    local concBtn = NewChoiceButton(group, toggle)
    concBtn.icon:SetTexture(CONCENTRATION_ICON)
    concBtn.checked = concBtn:CreateTexture(nil, "OVERLAY")
    concBtn.checked:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
    concBtn.checked:SetAllPoints()
    concBtn:SetScript("OnClick", function(self)
        toggle:Click()
        self:GetScript("OnEnter")(self)  -- 켜기/끄기에 따라 달라지는 툴팁을 다시 띄운다
    end)

    -- 마무리 재료: 원래 칸의 클릭 동작을 그대로 실행하고, 재료 선택 창만 패널의 칸 옆으로 옮긴다.
    -- 선택 창은 바깥을 누르는 순간 닫히므로 버튼을 뗄 때(OnClick) 연다.
    -- 열어 둔 칸을 다시 눌렀을 때는 방금 닫힌 창을 또 열지 않는다.
    local flyoutAnchor, flyoutOpener, flyoutClosedAt
    hooksecurefunc("OpenProfessionsItemFlyout", function(_, _, behavior)
        local flyout, anchor = behavior.flyout, flyoutAnchor
        flyoutOpener, flyoutAnchor = anchor, nil
        if not (flyout and anchor) then return end
        flyout:ClearAllPoints()
        flyout:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 5, 0)
        flyout:SetClampedToScreen(true)
        flyout:SetFrameLevel(group:GetFrameLevel() + 100)  -- 패널 버튼들보다 위에 그린다
    end)
    hooksecurefunc("CloseProfessionsItemFlyout", function() flyoutClosedAt = GetTime() end)

    local finBtns = {}
    local function GetFinishingButton(i)
        if finBtns[i] then return finBtns[i] end
        local b = NewChoiceButton(group)
        b.plus = b:CreateTexture(nil, "OVERLAY")
        b.plus:SetAtlas("Professions-Slot-Plus")
        b.plus:SetSize(CHOICE_ICON_SIZE / 2, CHOICE_ICON_SIZE / 2)
        b.plus:SetPoint("CENTER")
        b.lock = b:CreateTexture(nil, "OVERLAY")
        b.lock:SetAtlas("AdventureMapIcon-Lock")
        b.lock:SetSize(CHOICE_ICON_SIZE * 0.45, CHOICE_ICON_SIZE * 0.6)
        b.lock:SetPoint("CENTER")
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnMouseDown", function(self)
            self.closing = flyoutOpener == self and (IsProfessionsItemFlyoutOpen() or flyoutClosedAt == GetTime())
        end)
        b:SetScript("OnClick", function(self, button)
            if button == "LeftButton" and self.closing then
                if IsProfessionsItemFlyoutOpen() then CloseProfessionsItemFlyout() end
                return
            end
            local onMouseDown = self.src:GetScript("OnMouseDown")
            if not onMouseDown then return end
            flyoutAnchor = self
            onMouseDown(self.src, button, true)
            flyoutAnchor = nil
        end)
        finBtns[i] = b
        return b
    end

    local function UpdateFinishingButton(b, slot)
        b.src = slot.Button
        local reagent = slot:GetReagent()
        local texture
        if reagent and reagent.itemID then
            texture = C_Item.GetItemIconByID(reagent.itemID)
        elseif reagent and reagent.currencyID then
            local info = C_CurrencyInfo.GetCurrencyInfo(reagent.currencyID)
            texture = info and info.iconFileID
        end
        b.icon:SetTexture(texture)
        local overlay = slot.Button.InputOverlay
        b.plus:SetShown(overlay.AddIcon:IsShown())
        b.plus:SetDesaturated(overlay.AddIcon:IsDesaturated())
        b.lock:SetShown(overlay.LockedIcon:IsShown())
    end

    -- 왼쪽부터 마무리 재료 칸들, 그다음 집중 버튼 순서로 놓는다
    local shownConc, shownCount
    group.Update = function()
        local visible = choices:IsVisible()
        local showConc = visible and concentrate:IsShown() and not DB().choiceNoConcentration or false
        local slots = visible and finishing:IsShown() and not DB().choiceNoFinishing and form.reagentSlots
            and form:GetSlotsByReagentType(Enum.CraftingReagentType.Finishing) or {}
        if showConc then
            local enabled = toggle:IsEnabled()
            concBtn:SetEnabled(enabled)
            concBtn.icon:SetDesaturated(not enabled)
            concBtn.checked:SetShown(toggle:GetChecked())
        end
        for i, slot in ipairs(slots) do UpdateFinishingButton(GetFinishingButton(i), slot) end

        if showConc == shownConc and #slots == shownCount then return false end
        shownConc, shownCount = showConc, #slots
        local x = 0
        for i, b in ipairs(finBtns) do
            b:SetShown(i <= #slots)
            if i <= #slots then
                if i > 1 then x = x + GAP_X end
                b:ClearAllPoints()
                b:SetPoint("LEFT", x, 0)
                x = x + CHOICE_ICON_SIZE
            end
        end
        concBtn:SetShown(showConc)
        if showConc then
            if #slots > 0 then x = x + CHOICE_GROUP_GAP end
            concBtn:ClearAllPoints()
            concBtn:SetPoint("LEFT", x, 0)
            x = x + CHOICE_ICON_SIZE
        end
        group:SetWidth(math.max(x, 1))
        group.hasIcons = x > 0
        return true
    end
    return group
end

-- 저장된 배치대로 요소를 격자에 놓고, 패널에 필요한 폭과 펼친 높이를 돌려준다.
-- ui.el[이름]: 요소 프레임. e.GetContentWidth(): 내용 폭, e.active: (정보 요소) 지금 보여 줄 것이 있는지.
-- 버튼 요소는 상태에 따라 내용이 바뀌어도 늘 자리를 지키고, 폭도 바뀔 수 있는 모든 내용 중 가장 넓은 것으로 잡는다.
local function LayoutPanel(ui)
    local layout = GetLayout()
    ui.progressUsed = layout.progress and true or false  -- 주문 완료 안내 문구는 ②를 쓸 때만 보인다
    -- 배치에 아무 요소도 없으면 설정에서 추가하라는 안내를 보여 준다
    local empty = true
    for _, key in ipairs(ELEMENTS) do
        if layout[key] then empty = false end
    end
    ui.emptyText:SetShown(empty)
    local rows, colWidth, spanWidth = {}, { 0, 0 }, 0
    for r = 1, GRID_ROWS do rows[r] = {} end
    for key, e in pairs(ui.el) do
        local cell = layout[key]
        local show = cell and (BUTTON_ELEMENT[key] or e.active) or false
        e:SetShown(show)
        if cell then
            local row = rows[cell[1]]
            if BUTTON_ELEMENT[key] then row.button = true end
            if show then
                row.shown = true
                if SPAN_ELEMENT[key] then
                    spanWidth = math.max(spanWidth, e.GetContentWidth())
                else
                    colWidth[cell[2]] = math.max(colWidth[cell[2]], e.GetContentWidth())
                end
            end
        end
    end
    -- 위에서부터 보이는 행만 쌓는다. 버튼 행은 버튼 높이, 정보 행은 정보 줄 높이
    local y = -CONTENT_TOP - PADDING
    for r = 1, GRID_ROWS do
        local row = rows[r]
        if row.button or row.shown then
            local height = row.button and BUTTON_HEIGHT or INFO_ROW_HEIGHT
            row.center = y - height / 2
            y = y - height - ROW_GAP
        end
    end
    local x = { PADDING, PADDING + (colWidth[1] > 0 and colWidth[1] + COL_GAP or 0) }
    for key, e in pairs(ui.el) do
        local cell = layout[key]
        if cell and e:IsShown() then
            e:ClearAllPoints()
            e:SetPoint("LEFT", ui.content, "TOPLEFT", x[cell[2]], rows[cell[1]].center)
            e:SetWidth(math.max(e.GetContentWidth(), 1))
        end
    end
    local gridWidth = colWidth[1] + (colWidth[2] > 0 and (colWidth[1] > 0 and COL_GAP or 0) + colWidth[2] or 0)
    local width = math.max(PADDING * 2 + math.max(gridWidth, spanWidth), ui.titleWidth)
    if empty then
        ui.emptyText:ClearAllPoints()
        ui.emptyText:SetPoint("TOPLEFT", ui.content, "TOPLEFT", PADDING + HINT_INDENT_X, -CONTENT_TOP - PADDING)
        return math.max(width, PADDING * 2 + HINT_INDENT_X + ui.emptyText:GetStringWidth()),
            CONTENT_TOP + PADDING * 2 + ui.emptyText:GetStringHeight()
    end
    if y == -CONTENT_TOP - PADDING then return width, MINIMIZED_HEIGHT end  -- 보이는 행이 없으면 제목 줄만
    return width, PADDING - y - ROW_GAP
end

-- 창 크기를 바꾼다. 왼쪽 위 모서리가 화면에서 제자리에 있도록 위치도 다시 잡는다
-- (SetPoint 좌표는 패널 자신의 배율 단위라서, 배율이 바뀌면 같은 화면 위치가 되도록 환산한다)
local function SetPanelScale(panel, scale)
    local left, top = panel:GetLeft(), panel:GetTop()
    local before = panel:GetEffectiveScale()
    panel:SetScale(scale)
    if left and top then
        local after = panel:GetEffectiveScale()
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * before / after, top * before / after)
    end
end

-- 설정 화면. 배치 구역: 요소의 자리와 사용 여부, 진행 버튼에 쓸 제작 버튼, ⑥ 묶음의 마무리 재료/집중 켜고 끄기, 배치 설정 초기화.
-- 기타 구역: 모든 설정 초기화.
-- 4행 2열 칸(초록) 위에 요소 이름표를 끌어다 놓아 자리를 바꾸고, 이름표의 x로 그 요소를 쓰지 않게 한다.
-- 끄는 동안 놓일 칸은 밝게 표시하고, 두 열 사이 틈에 놓으면 그 행의 빈 칸(왼쪽 먼저)에 들어간다.
-- 쓰지 않는 요소는 아래 '사용 안 함' 칸에 모이고, 다시 칸으로 끌어오면 쓰게 된다.
-- 편집 중에는 실제 버튼을 숨겨 실수로 주문이 진행되지 않게 하고, 완료를 눌러야 저장된다.
local function NewLayoutEditor(ui)
    local L = ui.L
    local layer = CreateFrame("Frame", nil, ui.panel)
    layer:SetAllPoints()
    layer:SetIgnoreParentAlpha(true)  -- 투명도를 낮춰도 설정 화면은 또렷하게 보이게
    layer:Hide()
    local work, workNormal  -- 편집 중인 배치 사본, 진행 버튼에 일반 '제작'을 쓰는지
    local workChoice  -- 편집 중인 ⑥ 묶음 설정 { noFinishing, noConcentration }
    local cellWidth = EDIT_CELL_MIN_WIDTH

    -- 칸 배경색. 끄는 동안 놓일 칸은 밝은 색(hover)으로 바꾼다
    local function NewCell(color, hover)
        local cell = CreateFrame("Frame", nil, layer)
        local bg = cell:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        function cell.SetHover(on) bg:SetColorTexture(unpack(on and hover or color)) end
        cell.SetHover(false)
        return cell
    end
    local CELL_COLOR, CELL_HOVER = { 0.1, 0.55, 0.2, 0.45 }, { 0.3, 0.9, 0.4, 0.7 }
    local cells, rowAreas = {}, {}
    for row = 1, GRID_ROWS do
        for col = 1, GRID_COLS do
            local cell = NewCell(CELL_COLOR, CELL_HOVER)
            cell.row, cell.col = row, col
            cells[#cells + 1] = cell
        end
        -- 행 전체(두 칸과 그 사이 틈)를 덮는 보이지 않는 영역. 틈에 놓았는지 알아보는 데 쓴다
        rowAreas[row] = CreateFrame("Frame", nil, layer)
        rowAreas[row].row = row
    end
    local function CellAt(row, col)
        return cells[(row - 1) * GRID_COLS + col]
    end
    local tray = NewCell({ 0.35, 0.35, 0.35, 0.45 }, { 0.6, 0.6, 0.6, 0.7 })  -- '사용 안 함' 칸 (쓰지 않는 요소가 모이는 곳)
    local trayLabel = layer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    trayLabel:SetText(L.EDIT_UNUSED)
    local radioLabel = layer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    radioLabel:SetText(L.EDIT_PROGRESS_CRAFT)

    -- 구역 제목 (글자 아래에 가로줄)
    local function NewSection(text)
        local header = layer:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        header:SetText(text)
        header.rule = layer:CreateTexture(nil, "ARTWORK")
        header.rule:SetColorTexture(1, 0.82, 0, 0.4)
        header.rule:SetHeight(1)
        return header
    end
    local layoutHeader = NewSection(L.SECTION_LAYOUT)
    local otherHeader = NewSection(L.SECTION_OTHER)
    -- 초기화 버튼 (누르면 확인 창을 띄운다)
    local function NewResetButton(text)
        local b = CreateFrame("Button", nil, layer, "UIPanelButtonTemplate")
        b:SetText(text)
        b:SetSize(b:GetTextWidth() + TEXT_PADDING, BUTTON_HEIGHT)
        return b
    end
    local resetLayoutBtn = NewResetButton(L.RESET_LAYOUT)
    local resetAllBtn = NewResetButton(L.RESET_ALL)

    local function ElementName(key)
        if key == "choices" then
            return L.EL_FINISHING .. " / " .. L.EL_CONCENTRATION
        end
        return L["EL_" .. key:upper()]
    end

    -- 행 하나에 놓인 요소들
    local function KeysInRow(row)
        local keys = {}
        for key, cell in pairs(work) do
            if cell and cell[1] == row then keys[#keys + 1] = key end
        end
        return keys
    end

    -- 쓰지 않는 요소를 눌렀을 때 들어갈 칸: 가장 위의 빈 칸 (왼쪽 먼저). 행 전체 요소는 비어 있는 행
    local function FirstEmptySlot(key)
        for row = 1, GRID_ROWS do
            if SPAN_ELEMENT[key] then
                if #KeysInRow(row) == 0 then return { row, 1 } end
            else
                for col = 1, GRID_COLS do
                    if not ElementAt(work, row, col) then return { row, col } end
                end
            end
        end
    end

    -- 끌어 놓은 요소를 칸(cell) 또는 '사용 안 함' 칸(tray)으로 옮긴다. 놓을 수 없으면 그대로 둔다.
    -- 행 전체를 쓰는 요소가 끼면 두 행이 통째로 자리를 바꾼다 (요소들은 열 위치를 유지한다).
    -- 원래 자리가 없던(쓰지 않던) 요소와 자리를 바꾸면, 밀려난 요소는 '사용 안 함'으로 간다.
    local function Drop(key, cell)
        local from = work[key]
        if cell == tray then
            work[key] = false
            return
        end
        local row, col = cell.row, cell.col
        local other = ElementAt(work, row, col)
        if other == key then return end
        local fromRow = from and from[1]
        if SPAN_ELEMENT[key] or (other and SPAN_ELEMENT[other]) then
            if fromRow == row then return end
            local moving = KeysInRow(row)
            local leaving = fromRow and KeysInRow(fromRow) or {}
            for _, k in ipairs(moving) do work[k] = fromRow and { fromRow, work[k][2] } or false end
            for _, k in ipairs(leaving) do
                if k ~= key then work[k] = { row, work[k][2] } end
            end
            -- 끌어 온 요소도 원래 열을 유지한다 (쓰지 않던 요소면 놓은 칸의 열)
            work[key] = { row, SPAN_ELEMENT[key] and 1 or (from and from[2] or col) }
            return
        end
        if other then
            work[other] = from and { from[1], from[2] } or false
        end
        work[key] = { row, col }
    end

    -- 마우스 아래에서 요소를 놓을 곳: 칸, 두 열 사이 틈(그 행의 빈 칸, 왼쪽 먼저. 둘 다 차 있으면 왼쪽), '사용 안 함' 칸
    local function FindTarget(key)
        for _, cell in ipairs(cells) do
            if cell:IsMouseOver() then return cell end
        end
        for row, area in ipairs(rowAreas) do
            if area:IsMouseOver() then
                for col = 1, GRID_COLS do
                    local other = ElementAt(work, row, col)
                    if not other or other == key then return CellAt(row, col) end
                end
                return CellAt(row, 1)
            end
        end
        if tray:IsMouseOver() then return tray end
    end

    -- 놓일 칸을 밝게 표시한다. 두 행이 통째로 자리를 바꾸게 되면 그 행 전체를 밝힌다
    local function ShowTarget(key, target)
        local wholeRow
        if target and target ~= tray then
            local other = ElementAt(work, target.row, target.col)
            local from = work[key]
            wholeRow = (SPAN_ELEMENT[key] or (other and SPAN_ELEMENT[other])) and not (from and from[1] == target.row)
        end
        for _, cell in ipairs(cells) do
            cell.SetHover(cell == target or (wholeRow and cell.row == target.row) or false)
        end
        tray.SetHover(target == tray)
    end

    local Refresh
    local holders = {}
    for _, key in ipairs(ELEMENTS) do
        local h = CreateFrame("Button", nil, layer)
        local bg = h:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        -- '사용 안 함'에 있는 요소는 마우스를 올리면 밝아진다 (누르면 격자로 들어간다는 표시)
        function h.SetLit(on)
            local c = on and HOLDER_HOVER or HOLDER_COLOR
            bg:SetColorTexture(c, c, c, 0.95)
        end
        h.SetLit(false)
        h:SetScript("OnEnter", function(self) self.SetLit(not work[key]) end)
        h:SetScript("OnLeave", function(self) self.SetLit(false) end)
        h.label = h:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        h.label:SetPoint("CENTER")
        h:SetMovable(true)
        h:RegisterForDrag("LeftButton")
        -- '사용 안 함'에 있는 요소를 누르면 가장 위의 빈 칸으로 들어간다 (끌어서 옮긴 경우는 제외)
        h:SetScript("OnMouseDown", function(self) self.dragged = false end)
        h:SetScript("OnClick", function(self)
            if self.dragged or work[key] then return end
            local slot = FirstEmptySlot(key)
            if slot then
                work[key] = slot
                Refresh()
            end
        end)
        h:SetScript("OnDragStart", function(self)
            self.dragged = true
            self:SetFrameLevel(layer:GetFrameLevel() + 20)
            self:StartMoving()
            self:SetScript("OnUpdate", function() ShowTarget(key, FindTarget(key)) end)
        end)
        h:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self:StopMovingOrSizing()
            self:SetUserPlaced(false)
            local target = FindTarget(key)
            ShowTarget(key, nil)
            if target then Drop(key, target) end
            Refresh()
        end)
        -- x: 이 요소를 쓰지 않는다
        do
            local remove = CreateFrame("Button", nil, h)
            remove:SetSize(REMOVE_BUTTON_SIZE, REMOVE_BUTTON_SIZE)
            remove:SetPoint("RIGHT", -2, 0)
            remove:SetNormalAtlas("common-icon-redx")
            remove:SetHighlightAtlas("common-icon-redx", "ADD")
            remove:SetScript("OnClick", function()
                work[key] = false
                Refresh()
            end)
            h.remove = remove
        end
        h.span = SPAN_ELEMENT[key]
        holders[key] = h
    end

    -- ⑥ 묶음: 마무리 재료와 집중을 각각 켜고 끈다
    local choiceLabel = layer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    choiceLabel:SetText(L.EDIT_CHOICES)
    local choiceChecks = {}
    for i, field in ipairs({ "noFinishing", "noConcentration" }) do
        local c = CreateFrame("CheckButton", nil, layer, "UICheckButtonTemplate")
        c:SetSize(BUTTON_HEIGHT, BUTTON_HEIGHT)
        c.Text:SetFontObject(GameFontHighlight)
        c.Text:SetText(i == 1 and L.EDIT_SHOW_FINISHING or L.EDIT_SHOW_CONCENTRATION)
        c:SetScript("OnClick", function(self) workChoice[field] = not self:GetChecked() end)
        c.field = field
        choiceChecks[i] = c
    end

    local radios = {}
    for i, normal in ipairs({ false, true }) do
        local r = CreateFrame("CheckButton", nil, layer, "UIRadioButtonTemplate")
        r.text:SetFontObject(GameFontHighlight)
        r.text:SetText(normal and L.CRAFT or L.SKIP_FORMAT:format(L.CRAFT))
        r:SetScript("OnClick", function()
            workNormal = normal
            Refresh()
        end)
        radios[i] = r
    end

    -- 칸, 이름표, '사용 안 함' 칸, 진행 버튼 선택의 위치를 편집 중인 배치에 맞추고 패널 크기를 정한다.
    -- 줄 순서: [배치] 구역 제목, 격자(4행), '사용 안 함' 글자, '사용 안 함' 칸(쓰지 않는 요소 2개씩),
    -- 진행 버튼 선택 글자, 선택지, ⑥ 묶음 글자, 마무리 재료/집중 켜고 끄기, 배치 설정 초기화 버튼,
    -- [기타] 구역 제목, 모든 설정 초기화 버튼
    Refresh = function()
        local widest = 0
        for key, h in pairs(holders) do
            h.label:SetText(ElementName(key))
            widest = math.max(widest, h.label:GetStringWidth())
        end
        -- 칸 폭: 가장 긴 이름표(+ x 버튼)에 맞춘다
        cellWidth = math.max(EDIT_CELL_MIN_WIDTH, widest + REMOVE_BUTTON_SIZE * 2 + 8)
        local h = BUTTON_HEIGHT
        local spanWidth = cellWidth * 2 + COL_GAP
        local extraY = 0  -- 구역 사이에 더 띄운 높이
        local function LinePoint(n, col)
            return PADDING + (col - 1) * (cellWidth + COL_GAP), -CONTENT_TOP - PADDING - (n - 1) * (h + ROW_GAP) - extraY
        end
        local function Place(frame, n, col, width)
            local x, y = LinePoint(n, col)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", layer, "TOPLEFT", x, y)
            frame:SetSize(width or cellWidth, h)
        end
        local function PlaceText(text, n)
            local x, y = LinePoint(n, 1)
            text:ClearAllPoints()
            text:SetPoint("LEFT", layer, "TOPLEFT", x + HINT_INDENT_X, y - h / 2)
        end

        local function PlaceSection(header, n)
            PlaceText(header, n)
            local _, y = LinePoint(n, 1)
            header.rule:ClearAllPoints()
            header.rule:SetPoint("TOPLEFT", layer, "TOPLEFT", PADDING, y - h)
            header.rule:SetPoint("TOPRIGHT", layer, "TOPRIGHT", -PADDING, y - h)
        end
        local function PlaceButton(b, n)
            local x, y = LinePoint(n, 1)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", layer, "TOPLEFT", x, y)
        end

        local GRID_TOP = 1  -- 격자 위의 줄 수 (배치 구역 제목)
        PlaceSection(layoutHeader, 1)
        for _, cell in ipairs(cells) do Place(cell, GRID_TOP + cell.row, cell.col) end
        for row, area in ipairs(rowAreas) do Place(area, GRID_TOP + row, 1, spanWidth) end
        local line = GRID_TOP + GRID_ROWS  -- 지금까지 쓴 줄 수

        -- 쓰는 요소는 격자 칸에, 쓰지 않는 요소는 '사용 안 함' 칸에 두 개씩 놓는다
        line = line + 1
        PlaceText(trayLabel, line)
        local unused = {}
        for _, key in ipairs(ELEMENTS) do
            local holder = holders[key]
            holder:SetFrameLevel(layer:GetFrameLevel() + 5)
            local cell = work[key]
            if cell then
                Place(holder, GRID_TOP + cell[1], cell[2], SPAN_ELEMENT[key] and spanWidth or nil)
                if holder.remove then holder.remove:Show() end
                holder.SetLit(false)  -- 눌러서 격자로 옮긴 직후에도 밝은 색이 남지 않게
            else
                unused[#unused + 1] = holder
                if holder.remove then holder.remove:Hide() end
            end
        end
        -- '사용 안 함' 칸: 한 칸 요소는 두 개씩, 행 전체 요소는 여기서도 한 줄을 다 쓴다
        local trayLine, trayCol = line + 1, 1
        for _, holder in ipairs(unused) do
            if holder.span then
                if trayCol == 2 then trayLine, trayCol = trayLine + 1, 1 end
                Place(holder, trayLine, 1, spanWidth)
                trayLine = trayLine + 1
            else
                Place(holder, trayLine, trayCol)
                if trayCol == 2 then trayLine, trayCol = trayLine + 1, 1 else trayCol = 2 end
            end
        end
        local trayLines = math.max(1, trayLine - line - (trayCol == 1 and 1 or 0))
        Place(tray, line + 1, 1, spanWidth)
        tray:SetHeight(trayLines * h + (trayLines - 1) * ROW_GAP)
        line = line + trayLines

        line = line + 1
        PlaceText(radioLabel, line)
        line = line + 1
        for i, r in ipairs(radios) do
            local x, y = LinePoint(line, i)
            r:ClearAllPoints()
            r:SetPoint("LEFT", layer, "TOPLEFT", x, y - h / 2)
            r:SetChecked((i == 2) == workNormal)
        end

        line = line + 1
        PlaceText(choiceLabel, line)
        line = line + 1
        for i, c in ipairs(choiceChecks) do
            local x, y = LinePoint(line, i)
            c:ClearAllPoints()
            c:SetPoint("LEFT", layer, "TOPLEFT", x, y - h / 2)
            c:SetChecked(not workChoice[c.field])
        end
        line = line + 1
        PlaceButton(resetLayoutBtn, line)

        line = line + 1
        extraY = (h + ROW_GAP) / 2  -- 기타 구역은 반 줄 더 띄운다
        PlaceSection(otherHeader, line)
        line = line + 1
        PlaceButton(resetAllBtn, line)

        local _, bottom = LinePoint(line, 1)
        local width = math.max(PADDING * 2 + spanWidth, ui.settingsTitleWidth,
            PADDING * 2 + HINT_INDENT_X + math.max(radioLabel:GetStringWidth(), choiceLabel:GetStringWidth()),
            PADDING * 2 + math.max(resetLayoutBtn:GetWidth(), resetAllBtn:GetWidth()))
        ui.ResizePanel(width, PADDING - bottom + h)
    end

    local editor = {
        holders = holders, cells = cells, rowAreas = rowAreas, tray = tray, radios = radios,
        choiceChecks = choiceChecks, resetLayoutBtn = resetLayoutBtn, resetAllBtn = resetAllBtn,
    }
    local function SavedChoice()
        return {
            noFinishing = DB().choiceNoFinishing or false,
            noConcentration = DB().choiceNoConcentration or false,
        }
    end
    function editor.Enter()
        work, workNormal = GetLayout(), DB().progressCraft == "normal"
        workChoice = SavedChoice()
        layer:Show()
        Refresh()
    end
    function editor.Exit() layer:Hide() end
    function editor.Save()
        DB().layout = CopyLayout(work)
        DB().progressCraft = workNormal and "normal" or nil
        DB().choiceNoFinishing = workChoice.noFinishing or nil
        DB().choiceNoConcentration = workChoice.noConcentration or nil
        DB().choiceConcentrationFirst = nil  -- 개발 중에만 있던 순서 설정 정리
    end
    -- 배치 설정 초기화: 확인하면 배치 구역의 모든 항목을 기본값으로 바로 저장한다 (취소해도 되돌리지 않는다)
    resetLayoutBtn:SetScript("OnClick", function()
        Confirm("GATHEREDORDERBUTTONS_RESET_LAYOUT", L.CONFIRM_RESET_LAYOUT, function()
            work, workNormal = CopyLayout(DEFAULT_LAYOUT), false
            workChoice = { noFinishing = false, noConcentration = false }
            editor.Save()
            if layer:IsShown() then Refresh() end
        end)
    end)
    -- 모든 설정 초기화: 확인하면 설정 화면을 닫고 패널을 처음 상태로 되돌린다
    resetAllBtn:SetScript("OnClick", function()
        Confirm("GATHEREDORDERBUTTONS_RESET_ALL", L.CONFIRM_RESET_ALL, ResetAllSettings)
    end)
    return editor
end

-- 다음 0.1 눈금: 0.95에서 아래로 0.9, 위로 1.0. 이미 눈금 위면 0.1 옮긴다.
-- 게임이 투명도를 1/255 단위로 저장해서 0.9가 0.902처럼 돌아오므로, 먼저 0.01 단위 정수로 반올림해 계산한다
local function NextTenth(value, direction)
    local hundredths = math.floor(value * 100 + 0.5)
    if direction > 0 then return (math.floor(hundredths / 10) + 1) / 10 end
    return (math.ceil(hundredths / 10) - 1) / 10
end

-- 외관 설정 막대: 투명도와 크기 (제목 줄 눈 버튼으로 연다). 바꾸면 바로 적용하고 저장한다.
-- 막대는 패널 바로 위 왼쪽에 붙고, 패널의 투명도와 크기를 따르지 않는다.
-- 패널은 왼쪽 위 모서리를 기준으로 커지고 작아지므로, 크기를 바꿔도 막대는 움직이지 않는다.
-- 막대가 열려 있는 동안 패널 오른쪽 아래에 크기 조절 손잡이가 나타난다.
local function NewAppearanceBar(ui)
    local L, panel = ui.L, ui.panel
    local bar = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    bar:SetIgnoreParentAlpha(true)
    bar:SetIgnoreParentScale(true)
    bar:SetPoint("BOTTOMLEFT", panel, "TOPLEFT")
    bar:SetBackdrop(panel:GetBackdrop())
    bar:SetBackdropColor(0, 0, 0, 0.85)
    bar:SetClampedToScreen(true)
    bar:EnableMouse(true)
    bar:Hide()

    -- 줄 n의 세로 가운데 (막대 위쪽 기준)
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

    -- 슬라이더는 배율이 달라서 위치와 폭을 배율로 나눠 막대 기준에 맞춘다
    local function NewSlider(row)
        local s = CreateFrame("Frame", nil, bar, "MinimalSliderWithSteppersTemplate")
        s:SetScale(SLIDER_SCALE)
        s:SetPoint("LEFT", bar, "TOPLEFT", sliderX / SLIDER_SCALE, RowY(row) / SLIDER_SCALE)
        s:SetWidth(SLIDER_WIDTH / SLIDER_SCALE)
        return s
    end

    -- 막대 + 숫자 입력칸 한 줄. 값은 0.01 단위이고, 숫자는 실수(예: 0.90)로 보여 준다.
    --   apply(value): 값을 적용한다 (범위 맞춤과 저장 포함). current(): 지금 값
    -- 막대는 패널 크기를 따르지 않으므로, 끄는 동안에도 바로 적용한다.
    -- 막대 양옆 화살표는 다음 0.1 눈금으로 옮긴다 (0.95 → 0.9 / 1.0)
    -- 입력칸: Enter로 적용, Esc로 되돌림, 위/아래 화살표로 0.01씩 (Shift를 누르고 있으면 다음 0.1 눈금으로)
    local function NewValueRow(row, minValue, maxValue, apply, current)
        local slider = NewSlider(row)
        slider:Init(current(), minValue, maxValue, math.floor((maxValue - minValue) * 100 + 0.5), {})
        local box = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
        box:SetScale(SLIDER_SCALE)  -- 슬라이더와 같은 비율로
        box:SetSize(SIZE_BOX_WIDTH, SIZE_BOX_HEIGHT)
        box:SetFontObject(GameFontHighlight)
        box:SetAutoFocus(false)
        box:SetJustifyH("CENTER")
        box:SetPoint("LEFT", slider.Forward, "RIGHT", 4 + 5, 0)  -- 입력칸 테두리가 왼쪽으로 5 나와 있다

        local control = { slider = slider, box = box }
        local showing = false  -- 막대 값을 코드에서 맞추는 중이면 그 변경은 다시 적용하지 않는다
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

    -- 투명도: 패널 배경, 버튼, 글자 전체
    local alphaRow
    local function ApplyAlpha(alpha)
        alpha = math.floor(math.min(MAX_ALPHA, math.max(MIN_ALPHA, alpha)) * 100 + 0.5) / 100
        panel:SetAlpha(alpha)
        DB().alpha = alpha
        alphaRow.Show(alpha)
    end
    alphaRow = NewValueRow(1, MIN_ALPHA, MAX_ALPHA, ApplyAlpha, function() return panel:GetAlpha() end)

    -- 크기: 손잡이로 바꿔도 같은 값을 보여 준다.
    -- 손잡이, 크기 막대, 숫자 입력이 모두 이 함수로 크기를 바꾼다. 범위를 벗어나면 끝값으로 맞춘다
    local sizeRow
    local function ApplyScale(scale)
        scale = math.min(MAX_SCALE, math.max(MIN_SCALE, scale))
        if math.abs(scale - panel:GetScale()) > 0.0001 then SetPanelScale(panel, scale) end
        DB().scale = scale
        DB().panelPoint = { "TOPLEFT", "BOTTOMLEFT", panel:GetLeft(), panel:GetTop() }
        sizeRow.Show(scale)
    end
    sizeRow = NewValueRow(2, MIN_SCALE, MAX_SCALE, ApplyScale, function() return panel:GetScale() end)

    -- 닫기 버튼: 막대 오른쪽 위
    local closeBar = CreateFrame("Button", nil, bar)
    closeBar:SetSize(BAR_CLOSE_SIZE, BAR_CLOSE_SIZE)
    closeBar:SetPoint("TOPRIGHT", -INSET - 2, -INSET - 2)
    closeBar:SetNormalAtlas("common-icon-redx")
    closeBar:SetHighlightAtlas("common-icon-redx", "ADD")
    closeBar:SetScript("OnClick", function() bar:Hide() end)

    -- 막대 크기: 글자 + 슬라이더 + 숫자 입력칸 + 닫기 버튼
    local valueWidth = (SIZE_BOX_WIDTH + 5) * SLIDER_SCALE + 4
    bar:SetSize(sliderX + SLIDER_WIDTH + valueWidth + GAP_X + BAR_CLOSE_SIZE + INSET + 2,
        (INSET + BAR_PADDING) * 2 + BAR_ROW_HEIGHT * 2 + GAP_X)

    -- 크기 조절 손잡이: 패널 오른쪽 아래 모서리에 걸쳐 놓는다. 패널 투명도를 따르지 않는다
    local grip = CreateFrame("Button", nil, panel)
    grip:SetSize(GRIP_SIZE, GRIP_SIZE)
    grip:SetPoint("BOTTOMRIGHT", GRIP_OFFSET, -GRIP_OFFSET)
    grip:SetFrameLevel(panel:GetFrameLevel() + 50)
    grip:SetIgnoreParentAlpha(true)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:Hide()
    -- 손잡이를 누른 지점과 패널 왼쪽 위 모서리 사이 거리의 변화 비율만큼 크기를 바꾼다 (화면 좌표 기준)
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

    -- 최소화하면 손잡이가 제목 줄 버튼과 겹치므로, 막대가 열려 있고 펼쳐져 있을 때만 보인다
    local appearance = {
        bar = bar, grip = grip, alphaSlider = alphaRow.slider, alphaBox = alphaRow.box,
        sizeSlider = sizeRow.slider, sizeBox = sizeRow.box,
    }
    function appearance.UpdateGrip()
        if not bar:IsShown() then dragStart = nil end
        grip:SetShown(bar:IsShown() and not DB().minimized)
    end
    bar:SetScript("OnShow", function()
        bar:SetScale(UIParent:GetEffectiveScale())  -- 패널 크기와 상관없이 UI 배율을 따른다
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

local function CreatePanel(ov)
    local info = ov.OrderInfo
    local back, start, release = info.BackButton, info.StartOrderButton, info.ReleaseOrderButton
    local create, complete = ov.CreateButton, ov.CompleteOrderButton
    if not (back and start and release and create and complete) then return end

    -- 여러 함수(LayoutPanel, NewLayoutEditor, NewAppearanceBar)가 함께 쓰는 프레임과 함수는 ui 표에 모은다
    local ui = { L = L, el = {} }
    local panel = CreateFrame("Frame", "GatheredOrderButtonsPanel", ov, "BackdropTemplate")
    ui.panel = panel
    -- 블리자드가 '고객 참고 사항' 입력칸을 HIGH strata로 띄워 두었으므로, 그 위에서도 클릭되도록 패널도 HIGH로 올린다.
    -- (이 때문에 가방 등 MEDIUM strata의 다른 창보다도 위에 그려진다)
    panel:SetFrameStrata("HIGH")
    panel:SetFrameLevel(ov:GetFrameLevel() + 100)
    panel:SetClampedToScreen(true)
    panel:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",  -- 단색 (툴팁 배경 그림은 그림 자체가 반투명해서 100%여도 비친다)
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = INSET, right = INSET, top = INSET, bottom = INSET },
    })
    panel:SetBackdropColor(0, 0, 0, 1)  -- 배경은 불투명. 비치는 정도는 패널 투명도로만 정한다

    -- 버튼이 없는 빈 곳(테두리 안쪽 여백)을 끌어서 옮긴다
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    -- 끄는 도중 주문 화면이 닫혀도 마우스를 계속 따라다니지 않게 이동을 끝내고, 설정 중이었다면 취소한다.
    -- 외관 설정 막대도 닫는다 (다음에 열 때는 패널만 보이게)
    panel:SetScript("OnHide", function(self)
        self:StopMovingOrSizing()
        if ui.CancelSettings then ui.CancelSettings() end
        if ui.appearance then ui.appearance.bar:Hide() end
    end)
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

    -- 제목 줄: 반투명 띠, 왼쪽에 애드온 이름(GOB), 오른쪽에 패널 설정/최소화/닫기 버튼.
    -- 띠는 마우스를 받지 않으므로 끌면 패널이 옮겨진다.
    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", INSET, -INSET)
    titleBar:SetPoint("TOPRIGHT", -INSET, -INSET)
    titleBar:SetHeight(TITLE_HEIGHT)
    local titleBg = titleBar:CreateTexture(nil, "BACKGROUND")
    titleBg:SetAllPoints()
    titleBg:SetColorTexture(0.2, 0.2, 0.2, 0.5)
    -- 애드온 이름 줄임말. 아래 버튼들의 왼쪽 끝(PADDING)에 맞춘다
    local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", PADDING - INSET, 0)
    title:SetText("GOB")
    ui.titleBar, ui.title = titleBar, title

    -- 제목 줄 버튼 툴팁. text가 함수면 보여 줄 때마다 글자를 새로 정한다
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
        -- 툴팁이 떠 있는 채로 눌렀으면 바뀐 글자로 다시 보여 준다
        if GameTooltip:IsOwned(minBtn) then minBtn:GetScript("OnEnter")(minBtn) end
    end
    SetTooltip(minBtn, function() return DB().minimized and L.EXPAND or L.MINIMIZE end)

    -- 금테 버튼 안쪽을 빨간색으로 칠하고 아이콘을 얹는다 (아이콘은 atlas 이름 또는 텍스처 경로)
    local function SetIcon(b, icon)
        b.inner:SetColorTexture(FILL_R, FILL_G, FILL_B)
        local tex = NewButtonTexture(b, "OVERLAY", ICON_INSET, 1 - ICON_INSET, ICON_INSET, 1 - ICON_INSET)
        if C_Texture.GetAtlasInfo(icon) then tex:SetAtlas(icon) else tex:SetTexture(icon) end
        return tex
    end

    -- 외관 설정 버튼 (눈): 누를 때마다 패널 위의 외관 설정 막대(투명도, 크기)를 열고 닫는다
    local appearanceBtn = NewCornerButton(titleBar)
    appearanceBtn:SetPoint("RIGHT", minBtn, "LEFT", -CORNER_GAP, 0)
    SetAtlasRegion(appearanceBtn.inner, EYE_BUTTON, EYE_CROP, 1 - EYE_CROP, EYE_CROP, 1 - EYE_CROP)
    SetTooltip(appearanceBtn, L.APPEARANCE)

    -- 설정 버튼: 요소의 자리와 사용 여부 등을 바꾸고 초기화하는 설정 화면을 연다
    local settingsBtn = NewCornerButton(titleBar)
    settingsBtn:SetPoint("RIGHT", appearanceBtn, "LEFT", -CORNER_GAP, 0)
    SetIcon(settingsBtn, SETTINGS_ICON)
    SetTooltip(settingsBtn, L.SETTINGS)

    -- refreshInfo는 아래에서 각 요소를 만든 뒤 채운다
    local refreshInfo

    -- 설정 화면의 제목 줄 글자 버튼 (완료/취소). 평소 제목 줄 버튼 자리에 나타난다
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
    -- 완료 버튼은 초록색: 빨간 버튼 그림을 흑백으로 바꾼 뒤 초록빛을 입힌다.
    -- 누를 때 그림 파일만 바뀌고 이 설정은 남으므로 눌린 모양도 초록색이다.
    -- 색을 곱하는 것만으로는 더 밝아지지 않으므로, 같은 그림을 위에 한 번 더 더해(ADD) 그려 밝힌다 (글자 아래)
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
    -- 눌림/뗌/보임 때 블리자드가 바탕 그림 파일을 바꾸므로 덧그림도 따라 바꾼다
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

    -- 제목 줄에 필요한 폭: 평소는 이름 + 네 버튼, 설정 화면은 이름 + 글자 버튼 셋
    ui.titleWidth = title:GetStringWidth() + GAP_X + (CORNER_BUTTON_SIZE + CORNER_GAP) * 4 + PADDING + INSET
    ui.settingsTitleWidth = title:GetStringWidth() + GAP_X + PADDING + INSET
    for _, b in ipairs(modeButtons) do ui.settingsTitleWidth = ui.settingsTitleWidth + b:GetWidth() + GAP_X end

    -- 버튼 영역. 최소화하면 이 프레임만 숨기고 패널은 제목 줄 높이로 줄인다
    local content = CreateFrame("Frame", nil, panel)
    content:SetAllPoints()
    ui.content = content

    local expandedHeight = MINIMIZED_HEIGHT  -- 펼쳤을 때 높이. 보이는 요소에 맞춰 Layout이 계산한다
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

    -- 패널 요소. 각 요소는 배치 격자의 한 칸에 놓인다 (LayoutPanel)
    local function NewElement(key, height)
        local e = CreateFrame("Frame", nil, content)
        e:SetSize(1, height)
        ui.el[key] = e
        return e
    end
    local backEl = NewElement("back", BUTTON_HEIGHT)          -- ① 뒤로 / 주문 취소 / 완료 안내 문구
    local progressEl = NewElement("progress", BUTTON_HEIGHT)  -- ② 주문 시작 → 제작 → 주문 완료
    -- 진행 버튼에 쓰지 않는 다른 제작 버튼은 숨겨 둔 이 프레임에 넣는다 (일반 '제작' 버튼은 글자를 따라가는 데 계속 쓴다)
    local spareCraft = CreateFrame("Frame", nil, content)
    spareCraft:Hide()

    local backBtn = NewButton(backEl, function() back:Click() end, back)
    local releaseBtn = NewButton(backEl, function() release:Click() end, release)
    local startBtn = NewButton(progressEl, function() start:Click() end, start)
    local completeBtn = NewButton(progressEl, function() complete:Click() end, complete)
    local normalBtn = NewButton(progressEl, function() create:Click() end, create)
    local skipBtn = NewButton(progressEl, function()
        -- 같은 하드웨어 클릭 이벤트 안에서 제작과 팝업 수락을 모두 처리한다
        local before = GetVisiblePopups()
        create:Click()
        AcceptNewPopups(before)
    end, create)
    skipBtn:SetNormalFontObject(orangeFont)
    skipBtn:SetHighlightFontObject(orangeHighlightFont)
    for _, b in ipairs({ backBtn, releaseBtn, startBtn, completeBtn }) do b:SetPoint("LEFT") end

    -- 제작 후에는 ①이 비므로, ②의 '주문 완료' 버튼을 누르라는 안내 문구를 보여준다 (②를 쓰지 않으면 숨긴다)
    local completeHint = backEl:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    -- '주문 완료' 버튼과 왼쪽 끝을 맞추되, 버튼 테두리가 안쪽에 그려지므로 글자를 조금 띄운다
    completeHint:SetPoint("LEFT", HINT_INDENT_X, 0)
    completeHint:SetText(L.COMPLETE_HINT)
    completeHint:Hide()

    -- 배치에 아무 요소도 없을 때의 안내 (LayoutPanel이 보이고 숨긴다)
    ui.emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ui.emptyText:SetJustifyH("LEFT")
    ui.emptyText:SetText(L.EMPTY_LAYOUT)
    ui.emptyText:Hide()
    ui.completeHint = completeHint

    -- 진행 버튼(②)에 쓸 제작 버튼은 설정에 따라 정하고, 나머지 하나는 숨긴다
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
    -- 버튼 요소의 폭은 단계마다 바뀌어도 자리가 흔들리지 않게, 바뀔 수 있는 내용 중 가장 넓은 것으로 잡는다
    backEl.GetContentWidth = function()
        return math.max(backBtn:GetWidth(), releaseBtn:GetWidth(), completeHint:GetStringWidth() + HINT_INDENT_X)
    end
    progressEl.GetContentWidth = function()
        return math.max(startBtn:GetWidth(), completeBtn:GetWidth(), primaryCraft:GetWidth())
    end

    local form = ov.OrderDetails and ov.OrderDetails.SchematicForm

    -- 정보 요소: ④ 보수, ⑤ 재료비, ⑥ 마무리 재료/집중. 제작 완료 화면에서는 모두 숨긴다
    local function NewInfoRow(key, label)
        local row = NewElement(key, INFO_ROW_HEIGHT)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.label:SetPoint("LEFT", HINT_INDENT_X, 0)
        row.label:SetText(label)
        row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.value:SetPoint("LEFT", row.label, "RIGHT", GAP_X, 0)
        return row
    end
    -- 보수: 의뢰인이 주는 돈(수수료 - 무역연합 몫 = '당신의 몫')과 아이템/화폐 보상
    local rewardRow = NewInfoRow("reward", L.REWARD_LABEL)
    local costRow = NewInfoRow("mats", L.COST_LABEL)
    local choiceGroup = NewChoiceGroup(content, form)
    ui.el.choices = choiceGroup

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

    -- 재료비: Auctionator가 없거나 계산 중 오류가 나면 '확인 불가'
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

    -- 요소를 격자에 다시 놓고 패널 크기를 맞춘다 (설정 화면이 열려 있으면 그쪽이 크기를 정한다)
    local function Layout()
        if ui.settings then return end
        local width, height = LayoutPanel(ui)
        expandedHeight = height
        panel:SetWidth(width)
        if not DB().minimized then panel:SetHeight(height) end
    end

    -- 원래 버튼들의 표시 여부/활성 상태/글자를 따라간다 (버튼 영역이 보일 때만 동작)
    local function Mirror(dst, src, shown)
        dst:SetShown(shown)
        if not shown then return false end
        dst:SetEnabled(src:IsEnabled())
        return SetTextFit(dst, src:GetText())
    end

    local shownCompleted  -- 마지막으로 배치할 때 제작 완료 화면이었는지
    local sync = CreateFrame("Frame", nil, content)
    sync:SetScript("OnUpdate", function()
        -- '뒤로'와 '주문 취소'는 같은 칸이므로 겹치지 않게 '주문 취소'를 우선한다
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

        -- 제작 완료 화면으로 넘어가거나 돌아오면 정보 요소를 숨기거나 다시 보여준다
        if choiceGroup.Update() or completeBtn:IsShown() ~= shownCompleted then
            refreshInfo()
        elseif changed then
            Layout()
        end
    end)

    -- 정보 요소(보수, 재료비, 마무리 재료/집중)의 표시 여부와 내용을 맞추고 다시 배치한다.
    -- 제작 완료 화면('주문 완료' 버튼만 남은 상태)에서는 정보 요소를 모두 숨긴다.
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

    -- 외관 설정 막대. 열려 있는 동안 눈 버튼을 눌린 것처럼 밝게 둔다
    local appearance = NewAppearanceBar(ui)
    ui.appearance = appearance
    function ui.OnAppearanceShown(shown)
        if shown then appearanceBtn:LockHighlight() else appearanceBtn:UnlockHighlight() end
    end
    appearanceBtn:SetScript("OnClick", function() appearance.bar:SetShown(not appearance.bar:IsShown()) end)

    -- 설정 화면: 들어가면 평소 버튼을 숨기고, 완료하면 저장, 취소하면 들어오기 전 상태로 되돌린다
    local editor = NewLayoutEditor(ui)
    ui.editor = editor
    ui.settingsBtn, ui.appearanceBtn, ui.minBtn = settingsBtn, appearanceBtn, minBtn
    ui.doneBtn, ui.cancelBtn = doneBtn, cancelBtn
    ui.sync = sync
    ns.ui = ui  -- 애드온 안의 다른 곳(테스트 등)에서 패널 구성 요소를 찾을 수 있게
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
    -- 저장하지 않고 닫으면 편집한 내용은 버려진다 (편집 중에는 실제 패널을 바꾸지 않는다)
    local function CancelSettings()
        if ui.settings then ShowSettings(false) end
    end
    ui.CancelSettings = CancelSettings
    cancelBtn:SetScript("OnClick", CancelSettings)

    -- 저장된 최소화 상태/투명도/크기/위치를 적용한다 (저장값이 없으면 기본값)
    local function ApplySaved()
        ApplyCraftRoles()
        refreshInfo()  -- 표시 항목과 배치도 저장값에 맞춘다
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
    -- SavedVariables는 파일 실행 뒤에 로드되므로 패널이 보일 때마다 적용한다
    panel:SetScript("OnShow", ApplySaved)
    resetPanel = function()
        if ui.settings then ShowSettings(false) end
        appearance.bar:Hide()
        ApplySaved()
        -- 닫아 둔 상태에서 초기화하면 주문 화면이 열려 있을 때 다시 보여준다
        if ov:IsVisible() then panel:Show() end
    end

    -- 주문이 바뀌거나 보수가 나중에 도착하면 보수를, 재료 배정이 바뀌거나 Auctionator 가격이 갱신되면 재료비를 다시 계산한다.
    -- 손님이 제공한 재료 칸은 SchematicPostInit에서 정해지므로 그 뒤에 계산한다.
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
        ResetAllSettings()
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
