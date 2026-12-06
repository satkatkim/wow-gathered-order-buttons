-- 배치대로 요소 놓기, 창 크기 바꾸기
local _, ns = ...
local PADDING, ROW_GAP, BUTTON_HEIGHT = ns.PADDING, ns.ROW_GAP, ns.BUTTON_HEIGHT
local HINT_INDENT_X, INFO_ROW_HEIGHT, GRID_ROWS = ns.HINT_INDENT_X, ns.INFO_ROW_HEIGHT, ns.GRID_ROWS
local COL_GAP, ELEMENTS, BUTTON_ELEMENT = ns.COL_GAP, ns.ELEMENTS, ns.BUTTON_ELEMENT
local SPAN_ELEMENT, CONTENT_TOP = ns.SPAN_ELEMENT, ns.CONTENT_TOP
local MINIMIZED_HEIGHT, GetLayout = ns.MINIMIZED_HEIGHT, ns.GetLayout

-- 저장된 배치대로 요소를 놓고, 패널의 폭과 펼친 높이를 돌려준다.
-- ui.el[이름]: 요소 프레임. e.GetContentWidth(): 내용 폭, e.active: (정보 요소) 보여 줄 것이 있는지
local function LayoutPanel(ui)
    local layout = GetLayout()
    ui.progressUsed = layout.progress and true or false  -- 주문 완료 안내 문구는 ②를 쓸 때만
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
    -- 보이는 행만 위에서부터 쌓는다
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

-- 창 크기를 바꾸되 왼쪽 위 모서리는 제자리에 둔다 (좌표는 패널 자신의 배율 단위라서 환산한다)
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

ns.LayoutPanel = LayoutPanel
ns.SetPanelScale = SetPanelScale
