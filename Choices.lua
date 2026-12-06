-- 마무리 재료 칸과 집중 버튼 묶음 (요소 choices)
local _, ns = ...
local GAP_X, CONCENTRATION_ICON = ns.GAP_X, ns.CONCENTRATION_ICON
local CHOICE_ICON_SIZE, CHOICE_GROUP_GAP, DB = ns.CHOICE_ICON_SIZE, ns.CHOICE_GROUP_GAP, ns.DB
local MirrorTooltip = ns.MirrorTooltip

-- 아이콘 + 블리자드 집중 버튼과 같은 테두리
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

-- 원래 화면의 마무리 재료 칸과 집중 버튼을 따라가는 아이콘 묶음.
-- group.Update(): 원래 상태를 반영하고, 아이콘 구성이 바뀌어 다시 배치해야 하면 true.
-- group.hasIcons: 보여 줄 아이콘이 있는지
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
        self:GetScript("OnEnter")(self)  -- 켜고 끄면 툴팁 내용이 바뀐다
    end)

    -- 마무리 재료: 원래 칸의 클릭 동작을 실행하고, 재료 선택 창만 패널의 칸 옆으로 옮긴다.
    -- 선택 창은 바깥을 누르는 순간 닫히므로, 버튼을 뗄 때 열고 방금 닫힌 창은 다시 열지 않는다.
    local flyoutAnchor, flyoutOpener, flyoutClosedAt
    hooksecurefunc("OpenProfessionsItemFlyout", function(_, _, behavior)
        local flyout, anchor = behavior.flyout, flyoutAnchor
        flyoutOpener, flyoutAnchor = anchor, nil
        if not (flyout and anchor) then return end
        flyout:ClearAllPoints()
        flyout:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 5, 0)
        flyout:SetClampedToScreen(true)
        flyout:SetFrameLevel(group:GetFrameLevel() + 100)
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

    -- 마무리 재료 칸들, 그다음 집중 버튼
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

ns.NewChoiceGroup = NewChoiceGroup
