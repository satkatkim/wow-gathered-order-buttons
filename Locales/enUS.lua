-- 기본(영어) 글자. 다른 언어 파일에 없는 키는 이 값이 그대로 쓰인다.
-- 직접 정의하는 글자만 번역한다 (일반 '제작'/'주문 완료'는 블리자드 버튼 글자를 복사하므로 자동 번역됨)
local _, ns = ...

ns.L = {
    SKIP_FORMAT = "%s (No Confirm)",  -- %s = 원래 버튼 글자 (Create/Recraft)
    CRAFT = "Create",
    COMPLETE_HINT = "Click below to complete the order.",
    RESET_DONE = "GatheredOrderButtons: panel position, minimize state, opacity and display settings have been reset.",
    SLASH_USAGE = "GatheredOrderButtons: /gob reset (or /gatheredorderbuttons reset) - reset panel position, minimize state, opacity and display settings",
    REWARD_LABEL = "Reward:",
    COST_LABEL = "Mats:",
    COST_UNAVAILABLE = "Price unavailable",
    COST_PARTIAL = "(some prices missing)",
    TOGGLE_MENU = "Choose what to show",
    TOGGLE_CONCENTRATION = "Show/hide Concentration",
    TOGGLE_FINISHING = "Show/hide finishing reagents",
    TOGGLE_REWARDS = "Show/hide rewards",
    TOGGLE_COST = "Show/hide mats cost\n(reagents you supply, at Auctionator prices; customer-provided reagents excluded)",
}
