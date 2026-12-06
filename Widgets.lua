-- 버튼 부품
local _, ns = ...
local TEXT_PADDING, BUTTON_HEIGHT = ns.TEXT_PADDING, ns.BUTTON_HEIGHT
local MIN_BUTTON_WIDTH, CORNER_BUTTON_SIZE = ns.MIN_BUTTON_WIDTH, ns.CORNER_BUTTON_SIZE
local FRAME_RATIO = ns.FRAME_RATIO

-- 원래 버튼(dst.src)의 툴팁을 띄우되, 패널을 어디로 옮겨도 보이도록 복제 버튼 오른쪽 위로 옮긴다.
-- 원래 버튼이 바뀌는 경우(마무리 재료 칸)에는 dst.src만 갈아 끼우면 된다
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

-- '제작 (확인 생략)' 버튼 글자색
local orangeFont = CreateFont("GatheredOrderButtonsOrangeFont")
orangeFont:CopyFontObject(GameFontNormal)
orangeFont:SetTextColor(1, 0.35, 0.1)
local orangeHighlightFont = CreateFont("GatheredOrderButtonsOrangeHighlightFont")
orangeHighlightFont:CopyFontObject(GameFontHighlight)
orangeHighlightFont:SetTextColor(1, 0.62, 0.45)

-- atlas 그림의 일부(비율 0~1)만 텍스처에 입힌다
local function SetAtlasRegion(tex, atlas, left, right, top, bottom)
    local info = C_Texture.GetAtlasInfo(atlas)
    if not info then return end
    local l, t = info.leftTexCoord, info.topTexCoord
    local w, h = info.rightTexCoord - l, info.bottomTexCoord - t
    tex:SetTexture(info.file or info.filename)
    tex:SetTexCoord(l + w * left, l + w * right, t + h * top, t + h * bottom)
end

-- 제목 줄 버튼 안의 영역(비율)에 놓이는 텍스처. 조각 사이에 틈이 생기지 않도록 픽셀 맞춤을 끈다
local function NewButtonTexture(b, layer, left, right, top, bottom)
    local tex = b:CreateTexture(nil, layer)
    tex:SetSnapToPixelGrid(false)
    tex:SetTexelSnappingBias(0)
    tex:SetPoint("TOPLEFT", CORNER_BUTTON_SIZE * left, -CORNER_BUTTON_SIZE * top)
    tex:SetPoint("BOTTOMRIGHT", b, "TOPLEFT", CORNER_BUTTON_SIZE * right, -CORNER_BUTTON_SIZE * bottom)
    return tex
end

-- 최소화 버튼과 같은 금테 버튼. 그림 전체를 깔면 투명도를 낮췄을 때 가운데 화살표가 비치므로
-- 금테만 네 조각으로 잘라 그린다. 안쪽은 b.inner에 채운다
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

-- 원래 버튼을 대신 누르는 복제 버튼
local function NewButton(parent, onClick, src)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetHeight(BUTTON_HEIGHT)
    b:SetMotionScriptsWhileDisabled(true)  -- 비활성일 때도 툴팁(제작 불가 사유 등)을 띄운다
    b:Hide()
    b:SetScript("OnClick", onClick)
    MirrorTooltip(b, src)
    return b
end

-- 글자가 바뀌었을 때만 글자와 폭을 맞추고, 바뀌었는지 돌려준다
local function SetTextFit(b, text)
    if not text or text == b:GetText() then return false end
    b:SetText(text)
    b:SetWidth(math.max(MIN_BUTTON_WIDTH, b:GetTextWidth() + TEXT_PADDING))
    return true
end

ns.MirrorTooltip = MirrorTooltip
ns.orangeFont = orangeFont
ns.orangeHighlightFont = orangeHighlightFont
ns.SetAtlasRegion = SetAtlasRegion
ns.NewButtonTexture = NewButtonTexture
ns.NewCornerButton = NewCornerButton
ns.NewButton = NewButton
ns.SetTextFit = SetTextFit
