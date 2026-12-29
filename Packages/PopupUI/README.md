# PopupUI

墨硯的浮動視窗介面聚合套件，收納五個公開 target（由單一 `PopupUI` library product 出貨）與一個內部共用支援 target：

- `NotifierUI`：通知提示，以 macOS 內建通知中心（UserNotifications）發出橫幅，數秒後自動撤下。
- `TooltipUI`：工具提示視窗（含打字模式提示用的 `StatusUI`）。
- `PopupCompositionBuffer`：浮動組字窗。
- `CandidateWindow`：選字窗的公開入口模組（`CtlCandidateTDK` 等型別別名）。
- `TDK4AppKit`：選字窗實作，包含墨硯自家的次世代選字窗「田所(TDK)」。
- `PopupUICommon`（內部）：跨模組共用的浮動窗支援程式碼（面板建立、視覺效果視圖、文字排版與直書繪製、locale 主題回退色、「收合所有面板」觀察者）；以 `package` 存取層級提供，不對外公開 API。

## CandidateWindow／TDK4AppKit

用以定義與墨硯的選字窗有關的基礎內容。此外，還包含了墨硯自家的次世代選字窗「田所(TDK)」。

> 命名緣由：野獸先輩「田所」的姓氏。

TDK 選字窗同時支援橫排矩陣佈局與縱排矩陣佈局。

TDK 選字窗會在 macOS 10.15 與 macOS 11 系統下有下述特性折扣：

- 無法支援「根據不同的選字窗內容文本語言區域，使用對應區域的系統介面字型來顯示」的特性。

`CandidateWindow` 與 `TDK4AppKit` 兩個 target 之授權：

```
// (c) 2022 and onwards The vChewing Project (MulanPSL-2.0 License).
// ====================
// This code is released under the SPDX-License-Identifier: `MulanPSL-2.0`.
```
