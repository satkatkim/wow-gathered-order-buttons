-- 돈 표시와 재료비 계산
local _, ns = ...
local AUCTIONATOR_CALLER = ns.AUCTIONATOR_CALLER

local function MoneyText(amount)
    local text = GetMoneyString(amount, true)
    return text ~= "" and text or "0"
end

-- 손님이 제공한 재료를 뺀, 내가 부담할 재료비 (Auctionator 가격). 계산할 수 없으면 nil.
-- Auctionator의 CalculateCraftCost와 같은 방식: 상점 가격 우선, 고른 재료는 그 품질로,
-- 아직 고르지 않은 필수 재료는 가장 싼 품질로, 가격이 없는 재료는 0으로 친다.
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

ns.MoneyText = MoneyText
ns.CalculateOwnCost = CalculateOwnCost
