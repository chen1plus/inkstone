.PHONY: all

all: release
install: install-release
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

# ── SPM-based build targets ──────────────────────────────────────────

spmDebug:
	swift build -c debug

spmRelease:
	swift build -c release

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
# slice 就會各編一次辭典（實測各 35–49 秒）。改由 `LexiconZone/LexiconBuildTrigger`（host-only）
# 產製、集中到 `$(LEXICON_ASSETS_DIR)` 後，app 側只剩一個純複製的本地 plugin
#（`Packages/Inkstone_MainAssembly4Darwin/Plugins/LexiconAssetRelay`），成本以毫秒計。
# 資產目錄 `$(LEXICON_ASSETS_DIR)` 已被 `.gitignore` 既有的 `[Bb]uild` 通用規則涵蓋。
#
# `MODERN_SWIFT_EXTRA_FLAGS`：自身已受外層沙箱拘束的環境需傳
# `--disable-sandbox`，否則 manifest 編譯即敗（`sandbox-exec: sandbox_apply: Operation not permitted`）。
LEXICON_ASSETS_DIR := LexiconZone/Build
MODERN_SWIFT_EXTRA_FLAGS ?=

.PHONY: lexiconModern

lexiconModern:
	@$(MAKE) --no-print-directory -C LexiconZone/LexiconBuildTrigger build collect \
		COLLECT_DIR="$(CURDIR)/$(LEXICON_ASSETS_DIR)" \
		MODERN_SWIFT_EXTRA_FLAGS="$(MODERN_SWIFT_EXTRA_FLAGS)"

# ── App Bundle Assembly (via SwiftPM CommandPlugin) ──────────────────

UNIVERSAL_DIR := .build/universal-release
ARM64_DIR     := .build/arm64-apple-macosx/release
X86_64_DIR    := .build/x86_64-apple-macosx/release
NEXUS_DIR     := .build/out/Products/release
RERANKER_ARM64_SCRATCH := .build/reranker-arm64
RERANKER_X86_64_SCRATCH := .build/reranker-x86_64
RERANKER_DEBUG_SCRATCH := .build/reranker-debug
DEBUGGABLE_BUILD_DIR := Packages/Inkstone_Debuggable/.build/debug
# Active macOS SDK version, used to re-stamp LC_BUILD_VERSION.sdk on the universal executables.
# SwiftPM otherwise records the deployment target as the sdk, which makes macOS Tahoe treat the
# IME as a legacy app and disables the Liquid Glass appearance; bundle-apps re-signs afterward.
MACOS_SDK_VER := $(shell xcrun --sdk macosx --show-sdk-version 2>/dev/null)

universal-build: lexiconModern
	@# Remove previously-built binary artifacts from ARM64_DIR, X86_64_DIR, and NEXUS_DIR.
	@rm -f $(ARM64_DIR)/Inkstone
	@rm -f $(X86_64_DIR)/Inkstone
	@rm -f $(NEXUS_DIR)/Inkstone
	@rm -f $(UNIVERSAL_DIR)/reranker
	@# Dynamic products (`Product.library(type: .dynamic)`) are architecture-specific, so
	@# stale copies must go as well — a leftover dylib would otherwise be lipo'd and embedded.
	@rm -f $(ARM64_DIR)/*.dylib $(X86_64_DIR)/*.dylib
	@echo "Building arm64 (Release)..."
	@mkdir -p $(NEXUS_DIR)
	@touch $(NEXUS_DIR)/.pre-build-marker
	swift build -c release --arch arm64
	@# Check whether the built binary is at the Nexus path and its modified time is fresh. If these conditions are met, copy it to ARM64_DIR.
	@if [ -f $(NEXUS_DIR)/Inkstone ] && [ $(NEXUS_DIR)/Inkstone -nt $(NEXUS_DIR)/.pre-build-marker ]; then \
		mkdir -p $(ARM64_DIR); \
		cp -f $(NEXUS_DIR)/Inkstone $(ARM64_DIR)/Inkstone; \
	fi
	@# Resource bundles are arch-independent but in Swift 6.4 also land only in the Nexus path; copy them to ARM64_DIR so the later bundle loop finds them.
	@for bundle in $(NEXUS_DIR)/*.bundle; do \
		if [ -d "$$bundle" ]; then \
			mkdir -p $(ARM64_DIR); \
			cp -R "$$bundle" $(ARM64_DIR)/; \
		fi; \
	done
	@# Dynamic products are architecture-specific: keep this arch's copies for the later lipo pass.
	@for dylib in $(NEXUS_DIR)/*.dylib; do \
		if [ -f "$$dylib" ]; then \
			mkdir -p $(ARM64_DIR); \
			cp -f "$$dylib" $(ARM64_DIR)/; \
		fi; \
	done
	@echo "Building x86_64 (Release)..."
	@touch $(NEXUS_DIR)/.pre-build-marker
	swift build -c release --arch x86_64
	@# Check whether the built binary is at the Nexus path and its modified time is fresh. If these conditions are met, copy it to X86_64_DIR.
	@if [ -f $(NEXUS_DIR)/Inkstone ] && [ $(NEXUS_DIR)/Inkstone -nt $(NEXUS_DIR)/.pre-build-marker ]; then \
		mkdir -p $(X86_64_DIR); \
		cp -f $(NEXUS_DIR)/Inkstone $(X86_64_DIR)/Inkstone; \
	fi
	@for dylib in $(NEXUS_DIR)/*.dylib; do \
		if [ -f "$$dylib" ]; then \
			mkdir -p $(X86_64_DIR); \
			cp -f "$$dylib" $(X86_64_DIR)/; \
		fi; \
	done
	@echo "Building reranker (arm64, Release)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_ARM64_SCRATCH) --configuration release --arch arm64 --product reranker
	@echo "Building reranker (x86_64, Release)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_X86_64_SCRATCH) --configuration release --arch x86_64 --product reranker
	@echo "Creating universal binaries..."
	@mkdir -p $(UNIVERSAL_DIR)
	@lipo -create $(ARM64_DIR)/Inkstone $(X86_64_DIR)/Inkstone \
		-output $(UNIVERSAL_DIR)/Inkstone
	@lipo -create $(RERANKER_ARM64_SCRATCH)/out/Products/Release/reranker \
		$(RERANKER_X86_64_SCRATCH)/out/Products/Release/reranker \
		-output $(UNIVERSAL_DIR)/reranker
	@# Dynamic products need their own per-arch lipo: the bundles below are arch-independent,
	@# the executables are handled above, and neither loop would carry a `.dylib` across.
	@for dylib in $(ARM64_DIR)/*.dylib; do \
		if [ -f "$$dylib" ]; then \
			name=$$(basename "$$dylib"); \
			if [ -f "$(X86_64_DIR)/$$name" ]; then \
				lipo -create "$(ARM64_DIR)/$$name" "$(X86_64_DIR)/$$name" \
					-output "$(UNIVERSAL_DIR)/$$name"; \
			else \
				echo "  ⚠️  dylib $$name has no x86_64 slice; copying arm64 only."; \
				cp -f "$(ARM64_DIR)/$$name" "$(UNIVERSAL_DIR)/$$name"; \
			fi; \
		fi; \
	done
	@for bundle in $(ARM64_DIR)/*.bundle; do \
		if [ -d "$$bundle" ]; then \
			rm -rf "$(UNIVERSAL_DIR)/$$(basename $$bundle)"; \
			cp -R "$$bundle" $(UNIVERSAL_DIR)/; \
		fi; \
	done
	@# Re-stamp LC_BUILD_VERSION so the sdk field reflects the real macOS SDK (e.g. 27.0) while
	@# preserving the deployment target as minos. SwiftPM writes the deployment target into sdk,
	@# which disables Liquid Glass on macOS Tahoe; bundle-apps re-signs the assembled app afterward.
	@for bin in Inkstone reranker; do \
		minos=$$(otool -l -arch arm64 $(UNIVERSAL_DIR)/$$bin 2>/dev/null | awk '/LC_BUILD_VERSION/{f=1} f && /minos/{print $$2; exit}'); \
		vtool -set-build-version macos $$minos $(MACOS_SDK_VER) \
			-output $(UNIVERSAL_DIR)/$$bin.tmp $(UNIVERSAL_DIR)/$$bin && \
		mv $(UNIVERSAL_DIR)/$$bin.tmp $(UNIVERSAL_DIR)/$$bin; \
	done
	@echo "  ✓ Universal binaries ready."

release: universal-build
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
	@echo "Building reranker (Release helper for InkstoneDebuggable)..."
	@swift build --package-path Packages/Inkstone_OSNeutral_LibVanguard \
		--scratch-path $(RERANKER_DEBUG_SCRATCH) --configuration release --product reranker
	@echo "Building InkstoneDebuggable (Debug)..."
	@swift build --package-path Packages/Inkstone_Debuggable \
		--cache-path "$(CURDIR)/.build/cache" --configuration debug --product InkstoneDebuggable
	@cp -f $(RERANKER_DEBUG_SCRATCH)/out/Products/Release/reranker $(DEBUGGABLE_BUILD_DIR)/reranker
	@echo "Assembling InkstoneDebuggable.app (Debug)..."
	swift package --allow-writing-to-package-directory bundle-apps -- --debuggable --debug --build-dir $(DEBUGGABLE_BUILD_DIR)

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

.PHONY: install-release

install-release: pkg
	@open "Build/Inkstone-macOS-$(RELEASE_VERSION)-unsigned.pkg"

.PHONY: clean

clean:
	cd ./Packages/ && make clean --file=./Makefile || true
	swift package clean || true
	rm -rf Build/Products || true
	rm -rf .build-universal || true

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
