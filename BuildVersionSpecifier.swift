#!/usr/bin/env swift

import Cocoa

var verMarket: String = "1.0.0"
var verBuild: String = "1000"
var dirUpdateInfoPlist = "./Update-Info.plist"
var dirUpdateInfoPlist4SPM = "./Release-Version.plist"
var theDictionary: NSDictionary?

if CommandLine.arguments.count == 3 {
  verMarket = CommandLine.arguments[1]
  verBuild = CommandLine.arguments[2]

  // Update notification project file version update.
  theDictionary = NSDictionary(contentsOfFile: dirUpdateInfoPlist)
  theDictionary?.setValue(verBuild, forKeyPath: "CFBundleVersion")
  theDictionary?.setValue(verMarket, forKeyPath: "CFBundleShortVersionString")
  theDictionary?.write(toFile: dirUpdateInfoPlist, atomically: true)
  NSLog(" - 更新用通知 plist 版本資訊更新完成：\(verMarket) \(verBuild)。")

  // Update SPM Compiled Bundles version update.
  theDictionary = NSDictionary(contentsOfFile: dirUpdateInfoPlist4SPM)
  theDictionary?.setValue(verBuild, forKeyPath: "CFBundleVersion")
  theDictionary?.setValue(verMarket, forKeyPath: "CFBundleShortVersionString")
  theDictionary?.write(toFile: dirUpdateInfoPlist4SPM, atomically: true)
  NSLog(" - SPM 專案版本資訊更新完成：\(verMarket) \(verBuild)。")
}
