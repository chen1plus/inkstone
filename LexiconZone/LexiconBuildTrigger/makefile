# 語料庫（原廠辭典＋兩份聯想詞模板）的**帶外產製入口**：一支只為承載遠端 lexicon 兩支 buildTool plugin
# 而存在的空殼套件。
#
#   make build   collect      現代（Swift 6.4+）鏈：以**當前 shell 的 `swift`**、host-only 建置一次，
#                             產物集中到固定目錄，供 `Packages/Inkstone_MainAssembly4Darwin` 的
#                             `LexiconAssetRelayPlugin` 純複製注入。
#
# 為什麼要 host-only：語料庫 plugin 的 build command **無 `inputFiles`**，SwiftPM 因此對每個
# destination 各跑一次。`make release` 的 arm64 與 x86_64 兩個 slice 若各自觸發一次，原廠辭典便被建置
# 兩次（實測各 35–49 秒）。本套件不下 `--arch`／`--triple`，故只建一次。
LEXICON_CONFIG ?= release
MODERN_SCRATCH ?= .build/.modern
# 產物集中處。倉根 `Makefile` 會顯式覆寫成固定路徑（`LexiconZone/Build`）；單獨跑本檔時預設落在本目錄的
# `Build/`（已被 `.gitignore` 的通用 `[Bb]uild` 規則涵蓋）。
COLLECT_DIR ?= Build
# manifest 快取一律落在本目錄內（`--cache-path`）：SwiftPM 預設寫 `~/Library/org.swift.swiftpm`，
# 在 CI 或受拘束的 shell 內不可寫，會退化成每個 manifest 都重編（並刷一整排
# `failed storing manifest … readonly database`）。落本地後既不碰使用者目錄，也不再受該限制牽連。
#
# 額外傳給 SwiftPM 的旗標（預設空）。典型用途是 `--disable-sandbox`：`swift build` 於部分環境
#（自身已受外層沙箱拘束者）會在 manifest 編譯那關失敗——`sandbox-exec: sandbox_apply: Operation not
# permitted`、繼而 `error: 'lexiconbuildtrigger': Invalid manifest`。倉根 `Makefile` 之 `lexiconModern`
# 會把同名變數轉遞進來。預設不動：正常環境不該削弱 SwiftPM 之 manifest 沙箱。
MODERN_SWIFT_EXTRA_FLAGS ?=

# lexicon 之版本 pin（manifest 內 `.package(url: …, exact: "x.y.z")`）。`collect` 會把它寫進產物目錄的
# `.lexicon-stamp`，供 `Scripts/ensure-lexicon-assets.sh` 判斷資產是否仍對得上 pin：對得上即 no-op，
# 對不上（例如 `make update` 剛換版）就重編一次。
LEXICON_PIN := $(shell sed -n 's/.*exact: "\([0-9][0-9.]*\)".*/\1/p' Package.swift | head -1)

.PHONY: build collect clean

build:
	@export LC_ALL=C; \
	echo "Building the lexicon assets with the active Swift toolchain (host-only, $(LEXICON_CONFIG))…"; \
	swift build \
		--package-path . \
		--scratch-path "$(MODERN_SCRATCH)" \
		--cache-path "$(CURDIR)/.build/cache" \
		--configuration "$(LEXICON_CONFIG)" \
		$(MODERN_SWIFT_EXTRA_FLAGS)

clean:
	@rm -rf "$(MODERN_SCRATCH)" "$(COLLECT_DIR)"

# 集中產物。檔名逐一列出（而非整目錄複製），以免把 plugin 的中間垃圾一併帶進固定產物目錄。
#
# 6.4 側（實測）：<scratch>/plugins/outputs/<套件名小寫>/<建置目標名>/destination/<plugin 名>/…
#        建置目標與 plugin 名之間多一層 `destination/`。
# 產物：
#   VanguardTextMapPlugin/VanguardLexiconData/Build/Release/vanguard-textmap/VanguardFactoryDict4Typing.txtMap
#   TextTemplateAssetInjectorPlugin/TextTemplateAssets/template-associatedPhrases-cht.txt
#   TextTemplateAssetInjectorPlugin/TextTemplateAssets/template-associatedPhrases-chs.txt
# 4.8.0 起不產 `.revlookup`（該 builder 的 `shouldPrepareRevLookupTrie` 為 false，且會主動刪掉殘檔）；
# 該 glob 僅為日後 lexicon 版本恢復產出時預留。
collect: build
	@export LC_ALL=C; \
	set -e; \
	src="$(MODERN_SCRATCH)"; \
	rm -rf "$(COLLECT_DIR)"; mkdir -p "$(COLLECT_DIR)"; \
	copied=0; \
	for pattern in \
			'plugins/outputs/*/*/destination/VanguardTextMapPlugin/VanguardLexiconData/Build/*/vanguard-textmap/*.txtMap' \
			'plugins/outputs/*/*/destination/VanguardTextMapPlugin/VanguardLexiconData/Build/*/vanguard-textmap/*.revlookup' \
			'plugins/outputs/*/*/destination/TextTemplateAssetInjectorPlugin/TextTemplateAssets/template-associatedPhrases-*.txt'; do \
		for hit in $$src/$$pattern; do \
			[ -f "$$hit" ] || continue; \
			cp -f "$$hit" "$(COLLECT_DIR)/$$(basename "$$hit")"; \
			echo "  → $$(basename "$$hit")"; \
			copied=$$((copied+1)); \
		done; \
	done; \
	if [ "$$copied" -eq 0 ]; then \
		echo "未找到任何 plugin 產物，請確認建置是否成功。"; exit 1; \
	fi; \
	printf '%s\n' "$(LEXICON_PIN)" > "$(COLLECT_DIR)/.lexicon-stamp"; \
	echo "已集中 $$copied 個產物至 $(COLLECT_DIR)/（pin $(LEXICON_PIN)）。"

