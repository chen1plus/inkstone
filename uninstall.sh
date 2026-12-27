#!/bin/sh

# Here's how to uninstall this input method:
# 該腳本用來手動卸除該輸入法：

# Suppose that this IME is properly installed, you remove the following possible assets:
# 假設當前輸入法有正確安裝，則您需要移除下述內容：

rm -rf ~/Library/Input\ Methods/Inkstone.app
# 佈局 bundle 僅存在於 v5.0.6 及更早之安裝；自 v5.1.0 起不再隨安裝包提供，列出僅為清理殘檔。
rm -rf ~/Library/Keyboard\ Layouts/InkstoneKeyLayout.bundle
rm ~/Library/Keyboard\ Layouts/Inkstone\ MiTAC.keylayout
rm ~/Library/Keyboard\ Layouts/Inkstone\ IBM.keylayout
rm ~/Library/Keyboard\ Layouts/Inkstone\ FakeSeigyou.keylayout
rm ~/Library/Keyboard\ Layouts/Inkstone\ Seigyou.keylayout
rm ~/Library/Keyboard\ Layouts/Inkstone\ ETen.keylayout
rm ~/Library/Keyboard\ Layouts/Inkstone\ Dachen.keylayout
rm ~/Library/Receipts/com.ajarment.inkstone.pkg.bom
rm ~/Library/Receipts/com.ajarment.inkstone.pkg.plist

# Also user phrase folder:
# 原廠預設的使用者片語辭典目錄不自動刪除了，讓使用者自己刪：
# rm -rf ~/Library/Application\ Support/Inkstone/
# rm -rf ~/Library/Containers/com.ajarment.inputmethod.inkstone/Data/Library/Application\ Support/Inkstone/
# rm -rf ~/Library/Containers/com.ajarment.inkstone/Data/Library/Application\ Support/Inkstone/

# Also the IME configuration file:
# 輸入法偏好設定檔案：
rm -rf ~/Library/Preferences/com.ajarment.inputmethod.inkstone.plist
# 舊 bundle 識別碼留下的偏好設定檔。
rm -rf ~/Library/Preferences/com.ajarment.inkstone.plist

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

# P.S. The six `Inkstone *.keylayout` files and `InkstoneKeyLayout.bundle` are legacy artifacts of
# releases that still shipped the on-screen keyboard layouts; they are listed above only for cleanup.

# EOF.
