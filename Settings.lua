-- 설정 화면 (톱니바퀴 버튼)
-- 이름표를 격자 칸에 끌어다 놓거나 x로 '사용 안 함'에 보내 배치를 바꾼다. 완료를 눌러야 저장된다.
-- 편집 중에는 실제 버튼을 숨겨 실수로 주문이 진행되지 않게 한다.
local _, ns = ...
local L = ns.L
local PADDING, ROW_GAP, TEXT_PADDING = ns.PADDING, ns.ROW_GAP, ns.TEXT_PADDING
local BUTTON_HEIGHT, HINT_INDENT_X = ns.BUTTON_HEIGHT, ns.HINT_INDENT_X
local HOLDER_COLOR, HOLDER_HOVER = ns.HOLDER_COLOR, ns.HOLDER_HOVER
local REMOVE_BUTTON_SIZE, GRID_ROWS, GRID_COLS = ns.REMOVE_BUTTON_SIZE, ns.GRID_ROWS, ns.GRID_COLS
local COL_GAP, ELEMENTS, SPAN_ELEMENT = ns.COL_GAP, ns.ELEMENTS, ns.SPAN_ELEMENT
local DEFAULT_LAYOUT, EDIT_CELL_MIN_WIDTH = ns.DEFAULT_LAYOUT, ns.EDIT_CELL_MIN_WIDTH
local CONTENT_TOP, DB, CopyLayout, GetLayout = ns.CONTENT_TOP, ns.DB, ns.CopyLayout, ns.GetLayout
local ElementAt, ResetAllSettings, Confirm = ns.ElementAt, ns.ResetAllSettings, ns.Confirm

local function NewLayoutEditor(ui)
    local layer = CreateFrame("Frame", nil, ui.panel)
    layer:SetAllPoints()
    layer:SetIgnoreParentAlpha(true)
    layer:Hide()
    local work, workNormal  -- 편집 중인 배치 사본, ②에 일반 '제작'을 쓰는지
    local workChoice  -- 편집 중인 { noFinishing, noConcentration }
    local cellWidth = EDIT_CELL_MIN_WIDTH

    -- 끄는 동안 놓일 칸은 hover 색으로 밝힌다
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
        -- 두 칸 사이 틈에 놓았는지 알아보는 행 전체 영역
        rowAreas[row] = CreateFrame("Frame", nil, layer)
        rowAreas[row].row = row
    end
    local function CellAt(row, col)
        return cells[(row - 1) * GRID_COLS + col]
    end
    local tray = NewCell({ 0.35, 0.35, 0.35, 0.45 }, { 0.6, 0.6, 0.6, 0.7 })  -- '사용 안 함' 칸
    local trayLabel = layer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    trayLabel:SetText(L.EDIT_UNUSED)
    local radioLabel = layer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    radioLabel:SetText(L.EDIT_PROGRESS_CRAFT)

    -- 구역 제목 + 아래 가로줄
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

    local function KeysInRow(row)
        local keys = {}
        for key, cell in pairs(work) do
            if cell and cell[1] == row then keys[#keys + 1] = key end
        end
        return keys
    end

    -- '사용 안 함'의 요소를 눌렀을 때 들어갈 칸: 가장 위의 빈 칸(왼쪽 먼저). 행 전체 요소는 빈 행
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

    -- 끌어 놓은 요소를 칸 또는 '사용 안 함'으로 옮긴다. 차 있는 칸이면 자리를 바꾸고,
    -- 행 전체 요소가 끼면 두 행을 통째로 바꾼다(열은 유지). 쓰지 않던 요소에 밀려난 요소는 '사용 안 함'으로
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
            work[key] = { row, SPAN_ELEMENT[key] and 1 or (from and from[2] or col) }
            return
        end
        if other then
            work[other] = from and { from[1], from[2] } or false
        end
        work[key] = { row, col }
    end

    -- 마우스 아래의 놓을 곳. 두 열 사이 틈이면 그 행의 빈 칸(왼쪽 먼저, 둘 다 차 있으면 왼쪽)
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

    -- 놓일 칸을 밝힌다. 두 행이 통째로 바뀌게 되면 행 전체를 밝힌다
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
        -- '사용 안 함'에 있는 요소는 눌러서 넣을 수 있으므로 마우스를 올리면 밝힌다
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
        -- 끌어서 옮긴 뒤의 클릭은 무시한다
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
        h.span = SPAN_ELEMENT[key]
        holders[key] = h
    end

    -- 마무리 재료와 집중을 각각 켜고 끈다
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

    -- 편집 중인 값대로 화면을 다시 그리고 패널 크기를 정한다. 줄 단위로 위에서부터 놓는다
    Refresh = function()
        local widest = 0
        for key, h in pairs(holders) do
            h.label:SetText(ElementName(key))
            widest = math.max(widest, h.label:GetStringWidth())
        end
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

        local GRID_TOP = 1  -- 격자 위의 줄 수 (구역 제목)
        PlaceSection(layoutHeader, 1)
        for _, cell in ipairs(cells) do Place(cell, GRID_TOP + cell.row, cell.col) end
        for row, area in ipairs(rowAreas) do Place(area, GRID_TOP + row, 1, spanWidth) end
        local line = GRID_TOP + GRID_ROWS  -- 지금까지 쓴 줄 수

        line = line + 1
        PlaceText(trayLabel, line)
        local unused = {}
        for _, key in ipairs(ELEMENTS) do
            local holder = holders[key]
            holder:SetFrameLevel(layer:GetFrameLevel() + 5)
            local cell = work[key]
            if cell then
                Place(holder, GRID_TOP + cell[1], cell[2], SPAN_ELEMENT[key] and spanWidth or nil)
                holder.remove:Show()
                holder.SetLit(false)
            else
                unused[#unused + 1] = holder
                holder.remove:Hide()
            end
        end
        -- '사용 안 함': 한 칸 요소는 한 줄에 둘, 행 전체 요소는 한 줄에 하나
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
        extraY = (h + ROW_GAP) / 2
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
    function editor.Exit()
        -- 끄는 도중에 닫혀도(주문 화면이 닫히는 등) 이름표가 마우스를 따라다니지 않게 정리한다
        for _, h in pairs(holders) do
            if h:GetScript("OnUpdate") then
                h:SetScript("OnUpdate", nil)
                h:StopMovingOrSizing()
                h:SetUserPlaced(false)
            end
            h.SetLit(false)
        end
        ShowTarget(nil, nil)
        -- 설정 화면 밖에서 배치 초기화를 확인하면 패널에 반영되지 않으므로 함께 닫는다
        StaticPopup_Hide("GATHEREDORDERBUTTONS_RESET_LAYOUT")
        layer:Hide()
    end
    function editor.Save()
        DB().layout = CopyLayout(work)
        DB().progressCraft = workNormal and "normal" or nil
        DB().choiceNoFinishing = workChoice.noFinishing or nil
        DB().choiceNoConcentration = workChoice.noConcentration or nil
    end
    -- 배치 설정 초기화: 확인하면 바로 저장한다 (취소해도 되돌리지 않는다)
    resetLayoutBtn:SetScript("OnClick", function()
        Confirm("GATHEREDORDERBUTTONS_RESET_LAYOUT", L.CONFIRM_RESET_LAYOUT, function()
            work, workNormal = CopyLayout(DEFAULT_LAYOUT), false
            workChoice = { noFinishing = false, noConcentration = false }
            editor.Save()
            Refresh()
        end)
    end)
    resetAllBtn:SetScript("OnClick", function()
        Confirm("GATHEREDORDERBUTTONS_RESET_ALL", L.CONFIRM_RESET_ALL, ResetAllSettings)
    end)
    return editor
end

ns.NewLayoutEditor = NewLayoutEditor
