# 可重複驗收

## 互動、運動與重啟

在專案根目錄執行 `bash tests/run.sh`（Godot 4.8；Linux 工具包含 `tar` 與 `timeout`）。可用 `GODOT=/path/to/godot` 覆寫引擎命令。測試將原始碼放進暫存目錄重新匯入，再用隔離的設定與存檔執行。失敗時印出檢查名稱、位置或速度與引擎診斷；不接觸玩家存檔。

1. 從專案設定載入真正的主場景。用 Enter 啟動、Esc 暫停，再用 Esc 繼續。
2. 由真實玩家角色接收 W、Shift、Space 等按鍵。確認步行、加速、煞停、起跳落地、第三人稱鏡頭、場景地面與實體牆；穩定步行與跑步時，逐幀讀取兩腳實際節點，確認兩側均有接地停留與抬腳的階段。僅在測試墜落時把玩家放到界外，確認回到出生點。
3. 沿街實際走到四個互動位置，用 E 採集。確認站外不能操作、短按不算、持續按放後每站只計一次、一次完成整段航程。
4. 重開一個新的 Godot 處理程序，確認同一個獨立存檔已記住完賽。將兩者與空白新檔分開驗證。

這組自動檢查驗證輸入、物理與遊戲流程，不代表玩家認為動畫自然，也不量測顯示卡幀率。`--fixed-fps 60` 使模擬可重複，**不是**遊戲達到每秒 60 幀的證據。

## 實際畫面的取樣

有圖形桌面時，可用以下指令由同一個遊戲世界擷取四個視點。這些是刻意擺位的材質、街景、人物檢視圖；不是以上步行測試的軌跡。

```bash
godot --headless --editor --path . --import
WUGANG_CAPTURE_DIR="$PWD/artifacts/visual" godot --path . --audio-driver Dummy \
  --resolution 960x540 --fixed-fps 60 --script res://tests/visual_capture.gd -- --wugang-smoke
```

輸出未後製的 PNG 和 JSON（實際顯示驅動、色階分布、繪圖呼叫）。避免誤會：色階檢查能抓到整張全黑等故障，不能判定藝術品質。仍須觀看人物的足部接觸、跑停、轉身與落地，並在實機正常時間模式下記錄幀時間，才能評斷自然度與效能。無圖形顯示時此程式會明確失敗，不會生成替代圖片。

## 一次實測（Godot 4.8，固定 60 Hz 模擬）

完整主場景的 57 個檢查通過：選單 8 個、實體路徑 44 個、另一個處理程序重開存檔 5 個。此為一組可重現樣本，最新版本請重跑上面的指令。

- 步行時速率 2.05 m/s、全速奔跑 5.25 m/s，水平煞停距離約 0.82 m；跳躍高於起點 0.78 m。
- 取樣兩隻實際靴子節點的世界位置；在平路直行時，定義「近接地」為踝部高度低於 0.155 m 且水平漂移少於 0.55 m/s。步行時雙腳分別連續 21、21 個取樣符合，跑步時為 9、10 個取樣。修正前的衝刺是 0、0，會在支撐期沿路滑動。
- 此數值不代表足尖完全靜止、不涵蓋所有地形，也不取代人工評估步態。

測試時的檔案指紋（SHA-256 前 12 碼）：
- `player/courier.gd`：`7f05ac7acf1a`
- `player/player_controller.gd`：`307a6c773805`
- `tests/harbor_walk.gd`：`f58a3c02707c`

## Temporal motion review
On a real display (or the private authenticated local Xvfb runner), point
`WUGANG_REEL_DIR` at an absolute scratch directory, then run:
```sh
godot --path . --audio-driver Dummy --resolution 640x360 --fixed-fps 60 \
  --script res://tests/motion_reel.gd -- --wugang-smoke
```
The script injects actual play controls and captures 66 rendered frames across
walking, sprinting, braking, quarter-turning, a jump and landing. Inspect the
frames (or encode a short review reel with ffmpeg at 15 fps). The accompanying
JSON logs physics steps and ground/velocity state so a still picture alone
cannot be mistaken for a gait acceptance test. This scripted fixed-tick run is
not render performance benchmarking.
