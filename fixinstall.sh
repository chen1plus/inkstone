#!/bin/sh

# Here's how to fix this input method, removing unnecessary files outside of the user directory:

sudo rm -rf /Library/Input\ Methods/Inkstone.app
# 佈局 bundle 僅存在於 v5.0.6 及更早之安裝；自 v5.1.0 起不再隨安裝包提供，列出僅為清理殘檔。
sudo rm -rf /Library/Keyboard\ Layouts/InkstoneKeyLayout.bundle
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ MiTAC.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ IBM.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ FakeSeigyou.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ Seigyou.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ ETen.keylayout
sudo rm -rf /Library/Keyboard\ Layouts/Inkstone\ Dachen.keylayout
sudo rm -rf /Library/Receipts/com.ajarment.inkstone.pkg.bom
sudo rm -rf /Library/Receipts/com.ajarment.inkstone.pkg.plist
