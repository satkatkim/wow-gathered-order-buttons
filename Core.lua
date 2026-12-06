-- 저장값, 배치 표, 확인 팝업 자동 수락, 초기화
local _, ns = ...
local L = ns.L
local MAX_POPUPS, GRID_ROWS, GRID_COLS = ns.MAX_POPUPS, ns.GRID_ROWS, ns.GRID_COLS
local ELEMENTS, SPAN_ELEMENT, DEFAULT_LAYOUT = ns.ELEMENTS, ns.SPAN_ELEMENT, ns.DEFAULT_LAYOUT

-- StaticPopup 구조가 패치마다 바뀌어 왔으므로 구버전/신버전 모두 대응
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

-- before 이후에 새로 뜬 팝업을 종류와 상관없이 모두 수락한다 ('제작 (확인 생략)' 전용)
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

-- SavedVariables는 파일 실행 뒤에 로드되므로 쓸 때마다 꺼낸다
local function DB()
    GatheredOrderButtonsDB = GatheredOrderButtonsDB or {}
    return GatheredOrderButtonsDB
end

-- 배치 표: 요소마다 { 행, 열 } (행 전체 요소는 열 1), 쓰지 않으면 false
local function CopyLayout(src)
    local t = {}
    for _, key in ipairs(ELEMENTS) do
        local cell = src[key]
        t[key] = cell and { cell[1], SPAN_ELEMENT[key] and 1 or cell[2] } or false
    end
    return t
end

-- 2.1.0의 표시 항목 켜고 끄기(+ 버튼)를 배치로 한 번만 옮긴다. 그때 화면과 같은 자리에 놓는다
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

-- 저장된 배치. 없거나 잘못되었으면(칸 겹침, 범위 밖) 기본 배치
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
            local cell = saved[key]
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

-- (행, 열) 칸을 차지한 요소. 행 전체 요소는 두 칸 모두를 차지한다
local function ElementAt(layout, row, col)
    for key, cell in pairs(layout) do
        if cell and cell[1] == row and (SPAN_ELEMENT[key] or cell[2] == col) then return key end
    end
end

-- '/gob reset'과 설정 화면의 '모든 설정 초기화'
local function ResetAllSettings()
    wipe(DB())
    if ns.resetPanel then ns.resetPanel() end  -- Panel.lua가 채운다
    print(L.RESET_DONE)
end

-- 예/아니요 확인 창. '예'를 누르면 onAccept를 부른다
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

ns.GetVisiblePopups = GetVisiblePopups
ns.AcceptNewPopups = AcceptNewPopups
ns.DB = DB
ns.CopyLayout = CopyLayout
ns.GetLayout = GetLayout
ns.ElementAt = ElementAt
ns.ResetAllSettings = ResetAllSettings
ns.Confirm = Confirm
