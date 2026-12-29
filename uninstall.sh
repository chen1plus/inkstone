#!/bin/sh

# Here's how to uninstall this input method:
# 該腳本用來手動卸除該輸入法：

# Suppose that this IME is properly installed, you remove the following possible assets:
# 假設當前輸入法有正確安裝，則您需要移除下述內容：

rm -rf ~/Library/Input\ Methods/Inkstone.app
# 佈局 bundle 僅存在於 v5.0.6 及更早之安裝；自 v5.1.0 起不再隨安裝包提供，列出僅為清理殘檔。
rm -rf ~/Library/Keyboard\ Layouts/InkstoneKeyLayout.bundle
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ MiTAC.keylayout
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ IBM.keylayout
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ FakeSeigyou.keylayout
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ Seigyou.keylayout
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ ETen.keylayout
rm -f ~/Library/Keyboard\ Layouts/Inkstone\ Dachen.keylayout
rm -f ~/Library/Receipts/com.ajarment.inkstone.pkg.bom
rm -f ~/Library/Receipts/com.ajarment.inkstone.pkg.plist
# 舊版安裝器留下的收據。
rm -f ~/Library/Receipts/org.atelierInmu.Inkstone.bom
rm -f ~/Library/Receipts/org.atelierInmu.Inkstone.plist

# Also the user phrase folder (personal dictionary) and all other Inkstone user data:
# 使用者片語辭典（個人辭典）與其餘屬於 Inkstone 的使用者資料一律刪除：
rm -rf ~/Library/Application\ Support/Inkstone/
rm -rf ~/Library/Containers/com.ajarment.inputmethod.inkstone/Data/Library/Application\ Support/Inkstone/
rm -rf ~/Library/Containers/com.ajarment.inkstone/Data/Library/Application\ Support/Inkstone/
rm -rf ~/Library/Application\ Support/InkstoneImportedDOTFData/
rm -rf ~/Library/Application\ Support/Inkstone_override-model-data-*.dat*
rm -f ~/Library/Application\ Support/fileDump/Inkstone_Preferences_*.json

# Sandbox containers and their scaffolding (current, legacy, and diagnostics bundle IDs):
# 沙盒容器與相關檔案（現行、舊版與診斷用 bundle ID）；容器內含個人辭典、覆寫模型資料、日誌與偏好。
rm -rf ~/Library/Containers/com.ajarment.inputmethod.inkstone/
rm -rf ~/Library/Containers/com.ajarment.inkstone/
rm -rf ~/Library/Containers/org.atelierInmu.inputmethod.Inkstone/
rm -rf ~/Library/Containers/com.ajarment.inkstone.debuggable/
rm -rf ~/Library/Application\ Scripts/com.ajarment.inputmethod.inkstone/
rm -rf ~/Library/Application\ Scripts/com.ajarment.inkstone/
rm -rf ~/Library/Application\ Scripts/org.atelierInmu.inputmethod.Inkstone/

# Caches, logs, saved state, and network storage left by non-sandboxed or legacy builds:
# 非沙盒或舊版建置留下的快取、日誌、視窗狀態與網路暫存。
rm -rf ~/Library/Caches/com.ajarment.inputmethod.inkstone/
rm -rf ~/Library/Caches/com.ajarment.inkstone/
rm -rf ~/Library/Caches/org.atelierInmu.inputmethod.Inkstone/
rm -rf ~/Library/Caches/com.ajarment.inkstone.debuggable/
rm -rf ~/Library/HTTPStorages/com.ajarment.inputmethod.inkstone/
rm -rf ~/Library/HTTPStorages/com.ajarment.inkstone/
rm -rf ~/Library/HTTPStorages/com.ajarment.inkstone.debuggable/
rm -rf ~/Library/Logs/Inkstone/
rm -f ~/Library/Logs/InkstoneDebuggable.log
rm -f ~/Library/Logs/InkstoneDebuggable-*.txt
rm -rf ~/Library/Saved\ Application\ State/com.ajarment.inputmethod.inkstone.savedState/
rm -rf ~/Library/Saved\ Application\ State/com.ajarment.inkstone.savedState/
rm -rf ~/Library/Saved\ Application\ State/org.atelierInmu.inputmethod.Inkstone.savedState/
rm -rf ~/Library/Saved\ Application\ State/com.ajarment.inkstone.debuggable.savedState/

# Also the IME configuration files:
# 輸入法偏好設定檔案（含舊 bundle 識別碼、安裝器與診斷工具的殘檔）：
rm -f ~/Library/Preferences/com.ajarment.inputmethod.inkstone.plist
rm -f ~/Library/Preferences/com.ajarment.inkstone.plist
rm -f ~/Library/Preferences/org.atelierInmu.inputmethod.Inkstone.plist
rm -f ~/Library/Preferences/com.ajarment.inkstone.installer.plist
rm -f ~/Library/Preferences/com.ajarment.inkstone.installerlegacy.plist
rm -f ~/Library/Preferences/com.ajarment.inkstone.debuggable.plist
rm -f ~/Library/Preferences/com.ajarment.inkstone.debuggable.Diagnostics.plist
rm -f ~/Library/Preferences/ByHost/com.ajarment.inputmethod.inkstone.*.plist
rm -f ~/Library/Preferences/ByHost/com.ajarment.inkstone.*.plist
rm -f ~/Library/Preferences/ByHost/org.atelierInmu.inputmethod.Inkstone.*.plist

# The iCloud Drive folder reserved for Inkstone user data:
# 供 Inkstone 使用者資料使用的 iCloud Drive 專屬目錄。
rm -rf ~/Library/Mobile\ Documents/com~apple~CloudDocs/Inkstone/

# If you selected a custom user data folder in Preferences, remove that folder
# yourself (or keep it); this script only deletes Inkstone's default locations.
# 若曾在偏好設定自訂使用者資料目錄，請自行移除或保留；本腳本只清理 Inkstone 的預設位置。

# If it is not properly installed, you also check the following possible paths to remove:
# 如果輸入法沒能被正確安裝的話，您還需要清理下述檔案：
sudo rm -rf /Library/Input\ Methods/Inkstone.app
# 同上（系統層殘檔）。
sudo rm -rf /Library/Keyboard\ Layouts/InkstoneKeyLayout.bundle
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ MiTAC.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ IBM.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ FakeSeigyou.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ Seigyou.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ ETen.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ Dachen.keylayout
sudo rm -rf /Library/Receipts/com.ajarment.inkstone.pkg.bom
sudo rm -rf /Library/Receipts/com.ajarment.inkstone.pkg.plist
sudo rm -f /Library/Receipts/org.atelierInmu.Inkstone.bom
sudo rm -f /Library/Receipts/org.atelierInmu.Inkstone.plist
# 現代 macOS 的 pkg 收據位置。
sudo rm -f /var/db/receipts/com.ajarment.inkstone.pkg.bom
sudo rm -f /var/db/receipts/com.ajarment.inkstone.pkg.plist

# P.S. The six `Inkstone *.keylayout` files and `InkstoneKeyLayout.bundle` are legacy artifacts of
# releases that still shipped the on-screen keyboard layouts; they are listed above only for cleanup.

# EOF.
