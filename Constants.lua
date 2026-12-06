-- 여러 파일이 함께 쓰는 상수 (ns.이름)
local _, ns = ...

ns.MAX_POPUPS = STATICPOPUP_NUMDIALOGS or 4
ns.PADDING = 10
ns.ROW_GAP = 6
ns.GAP_X = 4
ns.TEXT_PADDING = 32
ns.MODE_BUTTON_PADDING = 24  -- 설정 화면 완료/취소 버튼의 글자 양옆 여백 합
ns.GREEN_R, ns.GREEN_G, ns.GREEN_B = 0.2, 1, 0.2  -- 완료 버튼 색
ns.DONE_GLOW_ALPHA = 0.35  -- 완료 버튼 밝기 보정 (0이면 끔)
ns.BUTTON_HEIGHT = 22
ns.MIN_BUTTON_WIDTH = 90
ns.HINT_INDENT_X = 4  -- 글자 줄을 버튼 글자와 맞추는 들여쓰기
ns.INSET = 4  -- 패널 테두리 두께
ns.TITLE_HEIGHT = 22
ns.CORNER_BUTTON_SIZE = 20  -- 제목 줄 버튼 크기
ns.CORNER_GAP = 2
ns.FRAME_RATIO = 0.22  -- 제목 줄 버튼에서 금테가 차지하는 비율 (각 변)
ns.EYE_BUTTON = "128-redbutton-visibilityon"
ns.EYE_CROP = 0.25  -- 눈 그림의 원래 테두리를 잘라낼 비율
ns.MIN_ALPHA, ns.MAX_ALPHA = 0.1, 1
ns.DEFAULT_ALPHA = 0.9
ns.SLIDER_SCALE = 0.8  -- 외관 설정 막대 안 슬라이더와 숫자 입력칸 배율
ns.SLIDER_WIDTH = 140
ns.BAR_PADDING = 6
ns.BAR_ROW_HEIGHT = 20
ns.BAR_CLOSE_SIZE = 14
ns.SETTINGS_ICON = "questlog-icon-setting"
ns.FILL_R, ns.FILL_G, ns.FILL_B = 0.36, 0.04, 0.03  -- 제목 줄 버튼 안쪽 빨간색
ns.CONCENTRATION_ICON = "Interface\\ICONS\\UI_Concentration"
ns.ICON_INSET = 0.18  -- 제목 줄 버튼 아이콘 여백 비율
ns.INFO_ROW_HEIGHT = 20
ns.INFO_ICON_SIZE = 20
ns.CHOICE_ICON_SIZE = 24
ns.CHOICE_GROUP_GAP = 6
ns.HOLDER_COLOR, ns.HOLDER_HOVER = 0.12, 0.3  -- 설정 화면 이름표 배경 밝기
ns.REMOVE_BUTTON_SIZE = 14
-- 배치 격자: 4행 2열. ①(back)과 보수(reward)는 늘 행 전체를 차지한다.
-- 버튼 요소가 있는 행은 늘 자리를 지키고, 정보 요소만 있는 행은 보일 것이 없으면 접힌다.
ns.GRID_ROWS, ns.GRID_COLS = 4, 2
ns.COL_GAP = ns.GAP_X
ns.ELEMENTS = { "back", "progress", "reward", "mats", "choices" }
ns.BUTTON_ELEMENT = { back = true, progress = true }
ns.SPAN_ELEMENT = { back = true, reward = true }
ns.DEFAULT_LAYOUT = { back = { 1, 1 }, progress = { 2, 1 } }
ns.EDIT_CELL_MIN_WIDTH = 140
ns.MIN_SCALE, ns.MAX_SCALE = 0.7, 1.5
ns.SIZE_BOX_WIDTH, ns.SIZE_BOX_HEIGHT = 40, 20  -- SLIDER_SCALE 적용 전 크기
ns.GRIP_SIZE = 16
ns.GRIP_OFFSET = 6  -- 크기 손잡이를 모서리 밖으로 내미는 정도 (버튼을 가리지 않게)
ns.AUCTIONATOR_CALLER = "GatheredOrderButtons"
ns.CONTENT_TOP = ns.INSET + ns.TITLE_HEIGHT
ns.MINIMIZED_HEIGHT = ns.CONTENT_TOP + ns.INSET
ns.DEFAULT_X, ns.DEFAULT_Y = 255, -27  -- 처음 위치 (제작 정보 영역 왼쪽 위 기준)
