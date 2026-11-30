# Hourglass ⏳💰

放在 Dock 的小 App：點一下圖示跳出小彈窗，即時顯示「今天已經賺了多少」。點彈窗外任何地方、切到別的 App 或按 Esc 就會自動關閉。

## 安裝

```sh
./scripts/build_app.sh          # 產生 build/Hourglass.app
cp -R build/Hourglass.app /Applications/
open /Applications/Hourglass.app
```

打開後在 Dock 圖示上按右鍵 →「選項」→「保留在 Dock 中」。第一次開啟會先進設定頁。

需求：macOS 15 以上、Swift 命令列工具（不需要完整 Xcode）。

## 計算方式

- 日薪 = 月薪 ÷ 當月實際工作日數（依設定的工作日，預設週一到週五）
- 今天已賺 = 日薪 × 今天已工作的秒數 ÷ 今天應工作的秒數
- 午休不計薪（可關閉）；下班時間早於上班時間時視為跨夜班
- 本月累計 = 本月已過的工作日 × 日薪 + 今天已賺
- 尚未處理國定假日、加班與請假

## 自訂金句與物品

設定（右上角滑桿圖示）→「金句」或「物品」分頁，可以新增、修改、刪除，也能一鍵恢復預設，按「儲存」後生效。
- 上班中每 7 秒換一句：三次裡有兩次顯示物品換算（例如「已經賺到 3.2 杯珍奶 🧋」），一次顯示金句
- 還買不起任何物品時，會顯示「再賺 NT$12 就有 1 杯珍奶」
- 金句可以放入數字：`{今天}` `{每分鐘}` `{半分鐘}` `{時薪}` `{本月}`

## 隱私

- 設定只存在本機 UserDefaults（`local.hourglass.app`），App 不連網
- 彈窗不會出現在截圖、錄影和螢幕分享畫面中
- Dock 圖示和角標不顯示金額；有「眼睛」按鈕可以把金額模糊掉

## 開發

```sh
swift run HourglassChecks       # 計算邏輯檢查
swift build                     # 編譯
```

測試用的環境變數（只供開發者截圖檢查 UI，平常不要設定）：
- `HOURGLASS_ALLOW_CAPTURE=1` 允許截圖拍到彈窗
- `HOURGLASS_DEBUG_PIN=1` 彈窗不會自動關閉
- `HOURGLASS_SNAPSHOT_TAB=quotes|items` 搭配 `HOURGLASS_SNAPSHOT_OUT=<png>`：把設定頁畫成圖片後結束，不會出現在螢幕上
