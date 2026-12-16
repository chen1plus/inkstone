// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

extension Tekkon {
  /// 將無調讀音展開為同音節的聲調候選桶（含聲調變體）。
  ///
  /// 陰平（無聲調）以空字串表示；依 `allowedIntonations` 的順序逐個附加聲調記號。
  /// 以去重守衛防禦「多個聲調記號展開出相同候選」的極端情況，確保回傳內容無重複。
  /// - Parameter reading: 不帶顯式聲調的注音讀音索引鍵。
  /// - Returns: 該讀音的所有聲調變體陣列（含陰平原形）。
  public static func makeToneInsensitiveVariants(of reading: String) -> [String] {
    var variants = [String]()
    allowedIntonations.forEach { tone in
      let intonationNow = (tone != " ") ? String(tone) : ""
      let candidate = "\(reading)\(intonationNow)"
      if !variants.contains(candidate) {
        variants.append(candidate)
      }
    }
    return variants
  }

  /// 該函式負責將注音轉為教科書印刷的方式（先寫輕聲）。
  /// - Parameters:
  ///   - target: 要拿來做轉換處理的讀音。
  /// - Returns: 經過轉換處理的讀音。
  public static func cnvPhonaToTextbookStyle(target: String) -> String {
    var newString = target
    if target.last == "˙" {
      newString = String(target.dropLast())
      newString.insert("˙", at: newString.startIndex)
    }
    return newString
  }


}

// This package is trying to deprecate its dependency of Foundation, hence the following contents.

extension StringProtocol {
  /// 檢查字串中是否包含指定子字串（純 Swift 實作，無 Foundation 相依）。
  ///
  /// - Parameters:
  ///   - target: 要查找的子字串。
  /// - Returns: 如果包含則回傳 true，否則回傳 false。
  ///
  /// 注意：此方法以 Unicode Scalar 為單位進行比對，對一些複雜合字或合成字情況可能與 Foundation 的 `contains` 行為略有不同。
  func has(string target: any StringProtocol) -> Bool {
    let scalars = unicodeScalars
    let targetScalars = target.description.unicodeScalars
    guard !target.isEmpty else { return scalars.isEmpty }
    let targetCount = targetScalars.count
    guard scalars.count >= targetCount else { return false }
    // 純檢視（view）滑窗掃描：不建立任何一次性陣列，每個滑窗以 elementsEqual 逐個比對。
    var offset = 0
    let lastOffset = scalars.count - targetCount
    while offset <= lastOffset {
      if scalars.dropFirst(offset).prefix(targetCount).elementsEqual(targetScalars) {
        return true
      }
      offset += 1
    }
    return false
  }

  /// 檢查字串中是否包含指定 Unicode scalar。
  /// - Parameter target: 要查找的 Unicode scalar。
  /// - Returns: 如果包含則回傳 true，否則回傳 false。
  func has(scalar target: Unicode.Scalar) -> Bool {
    unicodeScalars.contains(target)
  }

  /// 以純 Swift 方法將字串中的指定子字串替換為另一字串（無 Foundation 相依）。
  ///
  /// - Parameters:
  ///   - target: 要被替換的子字串。
  ///   - newString: 替換之後的新字串。
  /// - Returns: 替換完成的字串。
  ///
  /// 注意：此方法以 Unicode Scalar 為單位進行比對，且比對不重疊（自左向右、命中即跳過整段目標）。
  /// 對一些複雜合字或合成字情況可能與 Foundation 的替換行為略有不同。
  func swapping(_ target: some StringProtocol, with newString: some StringProtocol) -> String {
    let scalars = unicodeScalars
    let targetScalars = target.description.unicodeScalars
    let targetCount = targetScalars.count
    // 空目標的既有語義：原樣回傳自身。
    guard targetCount > 0 else { return description }
    var result = ""
    result.reserveCapacity(count)
    var i = scalars.startIndex
    let endIndex = scalars.endIndex
    // 單趟索引走訪：命中窗口即附加替換內容並整段跳過，否則逐 scalar 附加。
    // 全程純檢視比對，不建立任何一次性陣列。
    while i < endIndex {
      if let j = scalars.index(i, offsetBy: targetCount, limitedBy: endIndex),
         scalars[i ..< j].elementsEqual(targetScalars) {
        result.append(newString.description)
        i = j
      } else {
        result.unicodeScalars.append(scalars[i])
        i = scalars.index(after: i)
      }
    }
    return result
  }
}
