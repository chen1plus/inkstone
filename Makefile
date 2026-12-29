.PHONY: all

all: release
RELEASE_VERSION := $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Release-Version.plist 2>/dev/null)
update:
	@echo "Running lexicon update script for Inkstone-macOS..."
	@chmod +x ./Scripts/inkstone-update-lexicon.swift || true
	@if [ "$(DRY_RUN)" = "true" ]; then \
		SWIFT_EXTRA_FLAGS="$(MODERN_SWIFT_EXTRA_FLAGS)" ./Scripts/inkstone-update-lexicon.swift --path . --dry-run; \
	else \
		SWIFT_EXTRA_FLAGS="$(MODERN_SWIFT_EXTRA_FLAGS)" ./Scripts/inkstone-update-lexicon.swift --path .; \
	fi

# ── 鍵盤熱鍵使用手冊（`shortcuts.html`）之產製 ──────────────────────
# 四語系一體產製：繁體中文之權威原文住官網倉（`vChewing-HomePage.io/manual/shortcuts.md`），
# 本倉之 `Sources/InkstoneIME_macOS/Resources/shortcuts-src/shortcuts.zh-Hant.md` 為其同步副本；
# 簡體中文版由該副本推得；英日文為該目錄下之手寫原稿。詳見 `Scripts/Markdown2HTML/README.md`。
# 產製器為 Swift 腳本，僅需 `swift` 在 PATH（不參與任何建置）。全程不聯網。
SHORTCUTS_GENERATOR ?= ./Scripts/Markdown2HTML/generate-shortcuts.swift
SHORTCUTS_HOMEPAGE ?= ../../../vChewing-HomePage.io

.PHONY: shortcuts shortcutsCheck shortcutsList
shortcuts:
	@export LC_ALL=C; \
	if [ -d "$(SHORTCUTS_HOMEPAGE)" ]; then \
		"$(SHORTCUTS_GENERATOR)" --homepage "$(SHORTCUTS_HOMEPAGE)"; \
	else \
		echo "注意：官網倉不在 $(SHORTCUTS_HOMEPAGE)，改用本倉之同步副本。"; \
		"$(SHORTCUTS_GENERATOR)"; \
	fi

shortcutsCheck:
	@export LC_ALL=C; \
	if [ -d "$(SHORTCUTS_HOMEPAGE)" ]; then \
		"$(SHORTCUTS_GENERATOR)" --check --homepage "$(SHORTCUTS_HOMEPAGE)"; \
	else \
		"$(SHORTCUTS_GENERATOR)" --check; \
	fi

shortcutsList:
	@export LC_ALL=C; "$(SHORTCUTS_GENERATOR)" --list

# ── SPM-based maintenance targets ────────────────────────────────────
# 建置入口一律是下方的 `make debug`／`make release`；這裡只放套件層級的
# 清理與檢查，不再另設會繞過 lexiconModern 的裸建置別名。

spmLintFormat:
	cd ./Packages/ && make lint --file=./Makefile || true
	cd ./Packages/ && make format --file=./Makefile || true

spmClean:
	swift package clean
	@for currentDir in $$(ls ./Packages/); do \
		if [ -d "./Packages/$$currentDir" ]; then \
			echo "processing folder $$currentDir"; \
			swift package clean --package-path "./Packages/$$currentDir" || true; \
		fi; \
	done;
	@# 聚合體目錄內之巢狀子套件（`<聚合體>/Deps/<子套件>`）：僅在直接對其建置時才會生成
	@# 獨立的 .build，故須一併清掃，否則殘留物件會在下一次建置造成假失敗。
	@for nestedDep in ./Packages/*/Deps/*; do \
		if [ -f "$$nestedDep/Package.swift" ]; then \
			echo "processing nested dep $$nestedDep"; \
			swift package clean --package-path "$$nestedDep" || true; \
		fi; \
	done;

spmLinuxTest-LibVanguard:
	docker run --rm -v '$(shell pwd):/workspace' -w /workspace/Packages/Inkstone_OSNeutral_LibVanguard swift:latest swift test --filter InputHandlerTests

# ── 現代側語料庫資產產製（帶外一次、兩架構共用）────────────────────

# 產出原廠辭典（`.txtMap`）與兩份使用者片語範本。關鍵在於它**只建置一次、且與 `--arch` 無關**：
# 遠端 lexicon 的兩支 buildTool plugin 之 build command 沒有 `inputFiles`，SwiftPM 因而對每個
# destination 各跑一次；只要把它們掛在 app 自己的建置目標上，`make release` 的 arm64／x86_64 兩個
# slice 就會各編一次辭典（實測各 35–49 秒）。改由 `Lexicon/`（host-only）
# 產製、集中到 `$(LEXICON_ASSETS_DIR)` 後，app 側只剩一個純複製的本地 plugin
#（`Packages/Inkstone_MainAssembly4Darwin/Plugins/LexiconAssetRelay`），成本以毫秒計。
# 集中後由 `Scripts/strip-factory-kana.swift` 從原廠辭典移除假名音節條目（混排詞與顏文字保留）。
# 產製與收集以前散在 `Lexicon/makefile`，再從本檔遞迴呼叫；現在整段只住這裡。
# 資產目錄 `$(LEXICON_ASSETS_DIR)` 已被 `.gitignore` 既有的 `[Bb]uild` 通用規則涵蓋。
#
# `MODERN_SWIFT_EXTRA_FLAGS`：自身已受外層沙箱拘束的環境需傳
# `--disable-sandbox`，否則 manifest 編譯即敗（`sandbox-exec: sandbox_apply: Operation not permitted`）。
LEXICON_DIR := Lexicon
LEXICON_ASSETS_DIR := $(LEXICON_DIR)/Build
LEXICON_SCRATCH := $(LEXICON_DIR)/.build/.modern
LEXICON_CONFIG ?= release
LEXICON_PIN := $(shell sed -n 's/.*exact: "\([0-9][0-9.]*\)".*/\1/p' $(LEXICON_DIR)/Package.swift | head -1)
MODERN_SWIFT_EXTRA_FLAGS ?=

.PHONY: lexiconModern

lexiconModern:
	@export LC_ALL=C; \
	set -eu; \
	pin='$(LEXICON_PIN)'; \
	if [ -z "$$pin" ]; then \
		echo "無法自 $(LEXICON_DIR)/Package.swift 取得 lexicon 版本 pin。" >&2; exit 1; \
	fi; \
	echo "Building the lexicon assets with the active Swift toolchain (host-only, $(LEXICON_CONFIG))…"; \
	swift build \
		--package-path "$(CURDIR)/$(LEXICON_DIR)" \
		--scratch-path "$(CURDIR)/$(LEXICON_SCRATCH)" \
		--cache-path "$(CURDIR)/$(LEXICON_DIR)/.build/cache" \
		--configuration '$(LEXICON_CONFIG)' \
		$(MODERN_SWIFT_EXTRA_FLAGS); \
	src="$(CURDIR)/$(LEXICON_SCRATCH)"; \
	dst="$(CURDIR)/$(LEXICON_ASSETS_DIR)"; \
	rm -rf "$$dst"; mkdir -p "$$dst"; \
	copied=0; \
	for pattern in \
			'plugins/outputs/*/*/destination/VanguardTextMapPlugin/VanguardLexiconData/Build/*/vanguard-textmap/*.txtMap' \
			'plugins/outputs/*/*/destination/VanguardTextMapPlugin/VanguardLexiconData/Build/*/vanguard-textmap/*.revlookup' \
			'plugins/outputs/*/*/destination/TextTemplateAssetInjectorPlugin/TextTemplateAssets/template-associatedPhrases-*.txt'; do \
		for hit in $$src/$$pattern; do \
			[ -f "$$hit" ] || continue; \
			cp -f "$$hit" "$$dst/$$(basename "$$hit")"; \
			echo "  → $$(basename "$$hit")"; \
			copied=$$((copied+1)); \
		done; \
	done; \
	if [ "$$copied" -eq 0 ]; then \
		echo "未找到任何 plugin 產物，請確認建置是否成功。" >&2; exit 1; \
	fi; \
	if [ -f "$$dst/VanguardFactoryDict4Typing.txtMap" ]; then \
		swift "$(CURDIR)/Scripts/strip-factory-kana.swift" "$$dst/VanguardFactoryDict4Typing.txtMap"; \
	else \
		echo "未找到原廠核心辭典。" >&2; exit 1; \
	fi; \
	printf '%s\n' "$$pin" > "$$dst/.lexicon-stamp"; \
	echo "已集中 $$copied 個產物至 $$dst/（pin $$pin）。"

# ── App Bundle Assembly (via SwiftPM CommandPlugin) ──────────────────

# SwiftPM 以 `--arch arm64 --arch x86_64` 一次建置即直接產出通用執行檔、通用動態庫與資源包，
# 全部落在同一個產品目錄；無須再逐架構建置、複製、`lipo`。`reranker` 屬於
# `Inkstone_OSNeutral_LibVanguard` 套件，因此另行以同樣的雙架構旗標建置，再放進產品目錄供外掛取用。
#
# `LC_BUILD_VERSION.sdk` 的修正（SwiftPM 會把部署目標寫進 sdk 欄位，使 macOS Tahoe 將輸入法
# 視為舊版 App 而停用 Liquid Glass）已移入 BundleApps 外掛：由外掛在簽名前對主執行檔與 reranker
# 重蓋 SDK 版本，Makefile 不再碰 `vtool`。
UNIVERSAL_DIR := .build/out/Products/Release
RERANKER_UNIVERSAL_SCRATCH := .build/reranker-universal
RERANKER_DEBUG_SCRATCH := .build/reranker-debug
DEBUG_TARGET_BUILD_DIR := Packages/DebugTarget/.build/debug

release: lexiconModern
	@echo "Building universal executables and dynamic products..."
	swift build -c release --arch arm64 --arch x86_64
	@echo "Building reranker (universal, Release)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_UNIVERSAL_SCRATCH) --configuration release \
		--arch arm64 --arch x86_64 --product reranker
	@cp -f $(RERANKER_UNIVERSAL_SCRATCH)/out/Products/Release/reranker $(UNIVERSAL_DIR)/reranker
	@echo "Assembling app bundles..."
	swift package --allow-writing-to-package-directory bundle-apps -- --build-dir $(UNIVERSAL_DIR)

pkg: release
	@echo "Building PKG installer..."
	./BuildPKG.sh

pkg-signed: release
	@echo "Building signed and notarized PKG installer..."
	./BuildPKG.sh --sign

# ── assemblePublish ─────────────────────────────────────────────────
#
# `pkg-signed` 自己就會把 pkg 送審（`BuildPKG.sh --sign` 收尾跑 notarytool 並 staple），
# `assemblePublish` 再把已簽章的 pkg 與 `shasum.txt` 湊進發佈目錄（預設
# `../../Publish/Published-v<版號>`，即 `_Inkstone/Publish/` 底下那一層）。
PUBLISH_ROOT ?= $(CURDIR)/../../Publish

.PHONY: assemblePublish

assemblePublish:
	@set -e; \
	ver=$$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Release-Version.plist); \
	pkg="Build/Inkstone-macOS-$$ver-signed.pkg"; \
	if [ ! -f "$$pkg" ]; then echo "缺少 $$pkg；請先跑 make pkg-signed。" >&2; exit 1; fi; \
	dst="$(PUBLISH_ROOT)/Published-v$$ver"; \
	mkdir -p "$$dst"; \
	cp "$$pkg" "$$dst/"; \
	cd "$$dst"; \
	rm -f .DS_Store; \
	shasum -a 256 "Inkstone-macOS-$$ver-signed.pkg" > shasum.txt; \
	ls -lh; \
	echo; \
	cat shasum.txt

debug: lexiconModern
	@# The helper is always built with release optimization: debug builds are
	@# much slower at model inference and can exceed the host's request timeout.
	@echo "Building reranker (Release helper for Debug)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_DEBUG_SCRATCH) --configuration release --product reranker
	@mkdir -p .build/out/Products/Debug
	@cp -f $(RERANKER_DEBUG_SCRATCH)/out/Products/Release/reranker .build/out/Products/Debug/reranker
	@echo "Building and assembling app bundles (Debug)..."
	swift package --allow-writing-to-package-directory bundle-apps -- --debug

.PHONY: debuggable

debuggable: lexiconModern
	@# The diagnostics host is developer-only and lives in its own package (macOS 15.6 floor),
	@# so the shipping app's macOS 12 build never compiles it. Its reranker helper is still
	@# release-optimized for the same timeout reason as `make debug`.
	@echo "Building reranker (Release helper for DebugTarget)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_DEBUG_SCRATCH) --configuration release --product reranker
	@echo "Building DebugTarget (Debug)..."
	@swift build --package-path Packages/DebugTarget \
		--cache-path "$(CURDIR)/.build/cache" --configuration debug --product DebugTarget
	@cp -f $(RERANKER_DEBUG_SCRATCH)/out/Products/Release/reranker $(DEBUG_TARGET_BUILD_DIR)/reranker
	@echo "Assembling DebugTarget.app (Debug)..."
	swift package --allow-writing-to-package-directory bundle-apps -- --debuggable --debug --build-dir $(DEBUG_TARGET_BUILD_DIR)

DSTROOT = /Library/Input Methods
VC_APP_ROOT = $(DSTROOT)/Inkstone.app

# Pin LC_ALL so CJK collation stays identical regardless of the machine's locale settings.
.PHONY: lint format lintFormat lintFormatUncommitted formatObjC

format:
	@export LC_ALL=C; swiftformat --swiftversion 5.5 --indent 2 ./

lint:
	@export LC_ALL=C; \
	echo "Running SwiftLint on tracked Swift files..."; \
	files="$$(git ls-files -- '*.swift' ':!Build/**' ':!Packages/Build/**' ':!Packages/**/.build/')"; \
	if [ -z "$$files" ]; then \
		echo "No Swift files tracked by git."; \
	else \
		printf '%s\n' "$$files" | tr '\n' '\0' | \
		xargs -0 swiftlint lint --fix --autocorrect --config .swiftlint.yml --; \
	fi

lintFormat: lint format

lintFormatUncommitted:
	@export LC_ALL=C; \
	echo "Running SwiftFormat & SwiftLint on uncommitted tracked Swift files..."; \
	files="$$(git diff --name-only HEAD -- '*.swift' ':!Build/**' ':!Packages/Build/**' ':!Packages/**/.build/' | while IFS= read -r f; do [ -f "$$f" ] && printf '%s\n' "$$f"; done)"; \
	if [ -z "$$files" ]; then \
		echo "No uncommitted Swift files tracked by git."; \
	else \
		printf '%s\n' "$$files" | tr '\n' '\0' | xargs -0 swiftlint lint --fix --autocorrect --config .swiftlint.yml --; \
		printf '%s\n' "$$files" | tr '\n' '\0' | xargs -0 swiftformat --swiftversion 5.5 --indent 2; \
	fi

# C／ObjC 源碼之格式化。倉根 `.clang-format` 只宣告 `BasedOnStyle: Google`，故
# `--style=file` 即 Google preset（2 空格、`ColumnLimit: 80`、會重排 import）。
# `clang-format` 通常不在 PATH（MacPorts 在 /opt/local/bin；Xcode／CLT 之 toolchain
# 內亦有），故於執行期依序探尋。可用 `make formatObjC CLANG_FORMAT=<路徑>` 覆寫。
formatObjC:
	@export LC_ALL=C; \
	cf="$(CLANG_FORMAT)"; \
	if [ -z "$$cf" ]; then \
		cf="$$(command -v clang-format 2>/dev/null || xcrun --find clang-format 2>/dev/null || echo /opt/local/bin/clang-format)"; \
	fi; \
	if [ ! -x "$$cf" ] && ! command -v "$$cf" >/dev/null 2>&1; then \
		echo "找不到 clang-format（$$cf）。請安裝（MacPorts: sudo port install clang-format）、或指定 CLANG_FORMAT=<路徑>。"; \
		exit 1; \
	fi; \
	files="$$(git ls-files -- '*.h' '*.c' '*.m' '*.mm' '*.cc' '*.hh' ':!Build/**' ':!Packages/Build/**' ':!Packages/**/.build/')"; \
	if [ -z "$$files" ]; then \
		echo "No C/ObjC files tracked by git."; \
	else \
		echo "Running clang-format ($$cf) on tracked C/ObjC files..."; \
		printf '%s\n' "$$files" | tr '\n' '\0' | xargs -0 "$$cf" --style=file -i; \
	fi

.PHONY: install

install: pkg
	@open "Build/Inkstone-macOS-$(RELEASE_VERSION)-unsigned.pkg"

.PHONY: clean

clean:
	cd ./Packages/ && make clean --file=./Makefile || true
	swift package clean || true
	rm -rf Build/Products || true
	rm -rf $(LEXICON_DIR)/.build $(LEXICON_DIR)/Build || true

clean-spm:
	find . -name ".build" -exec rm -rf {} \;
	rm -rf ./Packages/Build

gitclean:
	git clean -fdx

.PHONY: gc

gc:
	git reflog expire --expire=now --all && git gc --prune=now --aggressive

.PHONY: test

# 單元測試不再於外層施加 `--no-parallel`：
# 各 suite 自持其辭典、卡匣、偏好容器與會話宿主，故可並行。
# 若某 suite 真需依序，令該 suite 自己掛 `.serialized`。
# 逐包入口（`cd Packages/<pkg> && make test`）同理。
# `--cache-path "$(CURDIR)/.build/cache"`：SwiftPM 之 manifest 快取預設寫 `~/Library/org.swift.swiftpm`，
# 在 CI 或受拘束的 shell 內不可寫（`failed storing manifest … readonly database`），退化成每個 manifest
# 都重編；落倉內後既不碰使用者目錄，也免去為此傳 `--disable-sandbox`。
# 第一行是 `swift build` 而非 `swift test`：根套件只有一個 executable 目標（Inkstone）與 BundleApps
# plugin，沒有任何測試目標可跑；`swift test` 必然以 `no tests found` 收場（與環境無關，
# origin/main 上同樣如此），只會讓本目標永遠失敗。根套件在此僅擔任編譯閘；真正的測試
# 依 CI 之做法逐套件執行（見 `.github/workflows/build_darwin_SPMTestsAndPackage.yml`）。
test: lexiconModern
	swift build --cache-path "$(CURDIR)/.build/cache"
	swift test --package-path ./Packages/Inkstone_OSNeutral_LibVanguard --cache-path "$(CURDIR)/.build/cache"

.PHONY: gitrelease

gitrelease:
	@echo "Running git release script for Inkstone-macOS..."
	@chmod +x ./Scripts/inkstone-update.swift || true
	@if [ "$(DRY_RUN)" = "true" ]; then \
		SWIFT_EXTRA_FLAGS="$(MODERN_SWIFT_EXTRA_FLAGS)" ./Scripts/inkstone-update.swift --path . --dry-run; \
	else \
		SWIFT_EXTRA_FLAGS="$(MODERN_SWIFT_EXTRA_FLAGS)" ./Scripts/inkstone-update.swift --path .; \
	fi
