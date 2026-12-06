# GatheredOrderButtons

A World of Warcraft (Retail) addon that gathers the crafting order buttons into one movable panel, so you can start, craft and complete orders with barely any mouse movement. It works with every order type (patron, personal, guild, public and recraft orders).

![The panel before starting an order](curseforge/desc-001-before-start-order.png)

![Craft buttons after starting an order](curseforge/desc-002-accepting.png)

![Complete Order after crafting](curseforge/desc-003-complete.png)

## Features

- **Back / Cancel Order** and **Start → Create → Complete Order** buttons that stay in a fixed spot as the order progresses.
- **Create (No Confirm):** crafts and accepts the confirmation popup in one click. You can switch to the plain **Create** button in Settings.
- **Reward:** your cut plus any item or currency rewards.
- **Mats** (requires [Auctionator](https://www.curseforge.com/wow/addons/auctionator) by plusmouse and Borjamacare): the cost of the reagents you supply, based on Auctionator's saved prices. Everything else works without Auctionator.
- **Finishing reagents and Concentration** controls, for recipes that have them.

### Title bar

- **⚙ Settings:** drag items to arrange the panel, or click **x** to hide an item. You can also reset the layout or all settings here. Click **Done** to save.
- **Eye (Appearance):** opacity and size. Changes apply right away. While it is open, you can also resize the panel by dragging its bottom-right corner.
- **Minimize** and **Close.** A closed panel comes back the next time you open an order.

## ⚠ Create (No Confirm)

This button accepts **every** confirmation popup that its click opens, including warnings about soulbound or expensive reagents. **Check the order (reagents, quality, commission) before you click.** If you want to read a warning first, use the plain **Create** button.

## Slash commands

- `/gob reset`: reset all settings (position, size, opacity, layout).

## Installation

- **CurseForge app:** search for *GatheredOrderButtons*.
- **Manual:** extract the release zip into `World of Warcraft/_retail_/Interface/AddOns/`.

## License

[MIT](LICENSE) © SatkatKim

---

## 한국어

주문 제작 버튼을 하나의 이동 가능한 패널에 모아, 마우스를 거의 움직이지 않고 주문을 처리할 수 있게 해 주는 애드온입니다. 모든 주문 종류(손님, 개인, 길드, 공개, 재제작)에서 동작합니다.

- **뒤로 / 주문 취소**와 **주문 시작 → 제작 → 주문 완료** 버튼이 단계가 바뀌어도 같은 자리에 나타납니다.
- **제작 (확인 생략):** 제작하고 확인 팝업까지 한 번에 수락합니다. 설정에서 일반 **제작** 버튼으로 바꿀 수 있습니다.
- **보수:** 당신의 몫과 아이템·화폐 보상
- **순 재료비** (요구사항: Auctionator by plusmouse and Borjamacare): 손님이 제공한 재료를 뺀, 내가 부담할 재료비. 나머지 기능은 Auctionator 없이도 동작합니다.
- **마무리 재료, 집중:** 해당 제작법일 때 패널에서 바로 고르거나 켤 수 있습니다.

제목 줄 버튼

- **⚙ 설정:** 요소를 끌어서 배치하거나 **x**로 숨깁니다. 배치 설정 초기화와 모든 설정 초기화도 여기서 합니다. **완료**를 눌러야 저장됩니다.
- **눈 (외관 설정):** 투명도와 크기. 바꾸면 바로 적용됩니다. 열려 있는 동안 패널 오른쪽 아래 모서리를 끌어 크기를 바꿀 수도 있습니다.
- **최소화, 닫기.** 닫아도 다음에 주문을 열면 다시 나타납니다.

**⚠ '제작 (확인 생략)'은 그 클릭으로 뜬 확인 팝업을 종류와 상관없이 모두 수락합니다. 누르기 전에 주문 내용(재료, 품질, 수수료)을 꼭 확인하세요.**

`/gob reset`: 모든 설정(위치, 크기, 투명도, 배치) 초기화
