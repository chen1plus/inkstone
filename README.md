本倉庫為上游專案 vChewing（唯音輸入法，https://github.com/vChewing/vChewing-macOS）的 fork，更名為 Inkstone（墨硯輸入法）後獨立維護；上游各倉與其授權標示維持原名。原始詞庫由上游倉庫 `vChewing-VanguardLexicon` 維護，建置時仍自該處取得。

有關該倉庫及該輸入法的最新資訊，請洽產品主頁：https://vchewing.github.io/

# Inkstone 墨硯輸入法

墨硯輸入法是一款為 macOS 平台開發的副廠**原生簡體中文、原生繁體中文注音/拼音輸入法**：

- 墨硯是業界現階段支援注音排列種類數量與輸入用拼音種類數量最多的注音輸入法。
    - 受墨硯自家的鐵恨注音並擊引擎加持。
- 墨硯的原廠詞庫內不存在任何可以妨礙該輸入法在世界上任何地方傳播的內容。
- 相比中州韻（鼠須管）而言，墨硯能夠做到真正的大千聲韻並擊。
- 擁有拼音並擊模式，不懂注音的人群也可以受益於該輸入法所帶來的穩定的平均輸入速度。
    - 相比小鶴雙拼等雙拼方案而言，墨硯雙手聲韻分工明確、且重碼率只有雙拼的五分之一。
- 也拥有狂拼模式，只要你启用拼音打字模式、就会承袭智能狂拼/搜狗拼音的打字体验。
- 墨硯對陸規審音完全相容：不熟悉台澎金馬審音的大陸用戶不會遇到與漢字讀音有關的不便。
    - 反之亦然。
- 墨硯輸入法是最安全的 macOS 副廠中文輸入法：
    - 有啟用 Sandbox 特性，（相比其他沒有開 Sandbox 而言）墨硯輸入法在原理上不可能拿到系統全局鍵盤權限。
    - 有「強化型組字區安全防護」模式，防止「接收打字的軟體」提前存取您的組字區的內容。

>墨硯有很多特色功能。在此僅列舉部分：
>- 支援 macOS 螢幕模擬鍵盤（僅傳統大千與傳統倚天佈局）。
>- 可以將自己打的繁體中文自動轉成日本 JIS 新字體來輸出（包括基礎的字詞轉換）、也可以轉成康熙繁體來輸出。
>- 簡繁體中文語料庫彼此分離，徹底杜絕任何繁簡轉換過程可能造成的失誤。
>- 支援近年的全字庫漢字輸入。
>- 可以自動整理使用者片語檔案格式、自訂關聯詞語。
>- ……

墨硯分支專案及墨硯詞庫（先鋒語料庫）由孫志貴（Shiki Suen）維護，其內容屬於可公開展示的合法內容。但這些內容在被整理收入先鋒語料庫之前的原始資料的合規性不屬於維護者的負責範圍之內。

> 資安宣告：墨硯輸入法的 Shift 按鍵監測功能僅藉由對 NSEvent 訊號資料流的上下文關係的觀測來實現，僅接觸藉由 macOS 系統內建的 InputMethodKit 當中的 IMKServer 傳來的 NSEvent 訊號資料流、而無須監聽系統全局鍵盤事件，也無須向使用者申請用以達成這類「可能會引發資安疑慮」的行為所需的輔助權限，更不會將您的電腦內的任何資料傳出去（本來就是這樣，且自墨硯 2.3.0 版引入的 Sandbox 特性更杜絕了這種可能性）。請放心使用。Shift 中英模式切換功能要求至少 macOS 10.15 Catalina 才可以用。

## 系統需求

建置用系統需求：要求 Xcode 27+、Swift 6.4 以上。

- **（選用）建置配置助手**：`ValueAdd/WebConfigAssistant/` 是墨硯的配置助手（互動式設定向導）；其外部相依**只有一樣：`tsc`（TypeScript 7 之原生執行檔）**——**不需 node、亦不需 npm**（npm 版之 `tsc` 是 `#!/usr/bin/env node` 之啟動器，`make check-tsc` 會擋下它）。取得管道有三條，逐字步驟見[助手之說明 §三.1](ValueAdd/WebConfigAssistant/README.md)。**未裝 `tsc` 亦不影響輸入法本體之建置**——只是不會把助手收錄進 `Inkstone.app`。

編譯出的成品對應系統需求：

- 至少 macOS 12 Monterey。
  - 本倉庫需 macOS 12 以上；更舊的 macOS 版本不再提供建置或發行。相關資訊見[墨硯輸入法主頁](https://vchewing.github.io/README.html)。

- **推薦最低系統版本**：macOS 14 Sonoma。

  - 同時建議**系統記憶體應至少 4GB**。墨硯輸入法佔用記憶體約 115MB 左右（簡繁雙模式）、75MB左右（單模式），供參考。
    - 請務必使用 SSD 硬碟，否則可能會影響每次開機之後輸入法首次載入的速度。從 10.10 Yosemite 開始，macOS 就已經是針對機械硬碟負優化的作業系統了。

- 關於全字庫支援，因下述事實而在理論上很難做到最完美：

  - 很可惜 GB18030-2005 並沒有官方提供的逐字讀音對照表，所以目前才用了全字庫。然而全字庫並不等於完美。
  - 有條件者可以安裝全字庫字型與花園明朝，否則全字庫等高萬國碼碼位漢字恐無法在輸入法的選字窗內完整顯示。
    - 全字庫漢字顯示支援會受到具體系統版本對萬國碼版本的支援的限制。
    - 有些全字庫漢字一開始會依賴萬國碼的私人造字區，且在之後被新版本萬國碼所支援。

## 建置流程

安裝 Xcode 之後，請先配置 Xcode 允許其直接構建在專案所在的資料夾下的 build 資料夾內。步驟：
```
「Xcode」->「Preferences...」->「Locations」；
「File」->「Project/WorkspaceSettings...」->「Advanced」；
選「Custom」->「Relative to Workspace」即可。不選的話，make 的過程會出錯。
```

在終端機內定位到墨硯的克隆本地專案的本地倉庫的目錄之後，執行下列指令：

- `make update`：取得最新詞庫資源（使用遠端 Swift Package plugin）。
- `make release`：建置通用二進制版本（arm64 + x86_64），輸出至 `Build/Products/Release/`。
- `make debug`：快速偵錯組建（單一架構）。
- `make pkg`：建置通用版本並產生給 macOS 內建 Installer 開啟的 `.pkg` 安裝包（`Build/Inkstone-macOS-<版號>-unsigned.pkg`）。
- `make pkg-signed`：同 `make pkg`，但另行以 Developer ID 簽章、送 Apple 公證並 staple。
- `make install-release`：等於 `make pkg` 後直接開啟該 `.pkg`。

或者直接開啟 Xcode 專案，Product -> Scheme 選「Inkstone」，編譯即可。

第一次安裝完之後，如有修改原廠辭典與程式碼的話，只要重覆上述流程重新安裝輸入法即可。

如果安裝若干次後，發現程式修改的結果並沒有出現、或甚至輸入法已無法再選用的話，請重新登入系統。

### 配置助手（Configuration Assistant）

`ValueAdd/WebConfigAssistant/` 是墨硯的配置助手：以 TypeScript 寫成，編譯後成為**單檔自足**的 `assistant.html`——一份在瀏覽器內運作的互動式設定向導，用來產生可匯入墨硯的「配置包」。該目錄自有[一份說明](ValueAdd/WebConfigAssistant/README.md)，此處只講它與本倉建置流程之關係。

**它不是墨硯本體的建置相依**：不編它，`make debug`／`make release`／`make pkg` 一概照常。兩者之關係是：

- **偵測到 `tsc` 時**：上述各目標（以及 Xcode 專案）會順帶編譯助手，並把它收錄進 `Inkstone.app/Contents/Resources/assistant/assistant.html`。
- **未偵測到 `tsc` 時**：只印一則警告，**不中斷輸入法之建置**，該資源亦不收錄。故若您發現 app 內沒有配置助手，請先確認 `tsc` 是否在 `PATH` 內。
- **單獨建置助手**：`cd ValueAdd/WebConfigAssistant && make bundle` ⇒ `dist/assistant.html`；`make audit` 為提交前之總檢，`make serve` 可本機預覽。

**dev env 只需一樣：`tsc`（TypeScript 7 之原生執行檔）；不需 node、亦不需 npm**——助手之建置鏈自 Phase 246 起改以 macOS 內建之 JXA（`osascript -l JavaScript`）為 JS 宿主。**npm 版之 `tsc` 不可用**：它是 `#!/usr/bin/env node` 之啟動器，一經使用即等於仍依賴 node；`make check-tsc` 以「執行檔是否以 `#!` 起頭」判別並擋下之。原生 `tsc` 之取得有四條管道（Homebrew 之 `typescript` formula、npm registry 之平台套件、GitHub Releases、NuGet），見[助手之說明 §三.1](ValueAdd/WebConfigAssistant/README.md)。
