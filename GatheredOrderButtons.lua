-- GatheredOrderButtons: 주문 제작 화면 위에 떠 있는 버튼 패널.
-- 버튼은 모두 원래 블리자드 버튼을 대신 눌러 주는 복제본이다.
-- 파일은 .toc 순서로 불러오며, 각 파일은 앞 파일이 ns에 넣어 둔 것을 가져다 쓴다.
local _, ns = ...
local L = ns.L
local ResetAllSettings, CreatePanel = ns.ResetAllSettings, ns.CreatePanel

local function Init()
    local ov = ProfessionsFrame and ProfessionsFrame.OrdersPage and ProfessionsFrame.OrdersPage.OrderView
    -- 패치로 블리자드 프레임 이름이 바뀌면 에러 대신 조용히 비활성화
    if ov and ov.OrderInfo then CreatePanel(ov) end
end

-- '/gob reset': 모든 설정 초기화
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
