// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

@testable import Tekkon
import Testing

// MARK: - TekkonTestsUtilities

@MainActor
@Suite(.serialized)
struct TekkonTestsUtilities {
  @Test("[Tekkon] HasString_EdgeCases")
  func testHasStringEdgeCases() async throws {
    #expect("ㄅㄧㄢˋ".has(string: "ㄧㄢ"))
    #expect(!"ㄅㄧㄢˋ".has(string: "ㄧㄥ"))
    #expect("aaa".has(string: "aa"))
    #expect(!"x".has(string: "xyz"))
    // 空目標的既有語義：僅當自身為空時為 true。
    #expect("".has(string: ""))
    #expect(!"a".has(string: ""))
    #expect(!"".has(string: "a"))
  }

  @Test("[Tekkon] MakeToneInsensitiveVariants_Basic")
  func testMakeToneInsensitiveVariantsBasic() async throws {
    // 無調讀音展開為同音節聲調候選桶：陰平以空字串表示，
    // 順序依 `allowedIntonations`（" ", "ˊ", "ˇ", "ˋ", "˙"）。
    let result = Tekkon.makeToneInsensitiveVariants(of: "ㄕ")
    #expect(result == ["ㄕ", "ㄕˊ", "ㄕˇ", "ㄕˋ", "ㄕ˙"])
    // 去重守衛：回傳內容不得重複。
    #expect(result.count == Tekkon.allowedIntonations.count)
    #expect(Set(result).count == result.count)
  }

  @Test("[Tekkon] MakeToneInsensitiveVariants_EmptyReading")
  func testMakeToneInsensitiveVariantsEmptyReading() async throws {
    let result = Tekkon.makeToneInsensitiveVariants(of: "")
    #expect(result == ["", "ˊ", "ˇ", "ˋ", "˙"])
  }

  @Test("[Tekkon] HasScalar_Basic")
  func testHasScalarBasic() async throws {
    #expect("ㄅㄧㄢˋ".has(scalar: "ˋ"))
    #expect(!"ㄅㄧㄢ".has(scalar: "ˋ"))
  }

  @Test("[Tekkon] Swapping_EdgeCases")
  func testSwappingEdgeCases() async throws {
    #expect("a-b-c".swapping("-", with: "+") == "a+b+c")
    #expect("ㄅㄧㄢ".swapping("ㄧㄢ", with: "ian") == "ㄅian")
    // 空替換內容等同於刪除目標。
    #expect("a-b-c".swapping("-", with: "") == "abc")
    // 空目標的既有語義：原樣回傳自身。
    #expect("abc".swapping("", with: "x") == "abc")
    // 目標自體重疊時採不重疊比對：自左向右、命中即跳過整段目標。
    #expect("aaaa".swapping("aa", with: "b") == "bb")
    #expect("aaa".swapping("aa", with: "b") == "ba")
    // 無命中時原樣回傳。
    #expect("abc".swapping("xyz", with: "b") == "abc")
  }

}
