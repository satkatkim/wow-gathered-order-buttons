if GetLocale() ~= "koKR" then return end

local _, ns = ...
local L = ns.L

L.SKIP_FORMAT = "%s (확인 생략)"  -- %s = 원래 버튼 글자 (제작/재제작)
L.CRAFT = "제작"
L.COMPLETE_HINT = "아래 버튼을 눌러 주문을 완료하세요."
L.RESET_DONE = "GatheredOrderButtons: 패널 위치, 최소화 상태, 투명도, 표시 설정을 초기화했습니다."
L.SLASH_USAGE = "GatheredOrderButtons: /gob reset (또는 /gatheredorderbuttons reset) - 패널 위치, 최소화 상태, 투명도, 표시 설정 초기화"
L.REWARD_LABEL = "보수:"
L.COST_LABEL = "순 재료비:"
L.COST_UNAVAILABLE = "불러올 수 없음"
L.COST_PARTIAL = "(일부 가격 없음)"
L.TOGGLE_MENU = "표시할 항목 선택"
L.TOGGLE_CONCENTRATION = "집중 표시 켜기/끄기"
L.TOGGLE_FINISHING = "마무리 재료 표시 켜기/끄기"
L.TOGGLE_REWARDS = "보수 표시 켜기/끄기"
L.TOGGLE_COST = "순 재료비 표시 켜기/끄기\n(Auctionator 가격, 손님이 제공한 재료 제외)"
