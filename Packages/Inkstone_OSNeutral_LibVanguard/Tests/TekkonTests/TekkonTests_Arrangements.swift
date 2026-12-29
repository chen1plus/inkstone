// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Testing

@testable import Tekkon

// MARK: - TekkonTestsKeyboardArrangmentsStatic

@MainActor
@Suite(.serialized)
struct TekkonTestsKeyboardArrangmentsStatic {
  static func checkEq(
    _ counter: inout Int,
    _ composer: inout Tekkon.Composer,
    _ strGivenSeq: some StringProtocol,
    _ strExpected: some StringProtocol
  ) {
    let strResult = composer.receiveSequence(strGivenSeq.description)
    guard strResult != strExpected else { return }
    let strError =
      "MISMATCH (\(composer.parser)): \"\(strGivenSeq)\" -> \"\(strResult)\" != \"\(strExpected)\""
    print(strError)
    counter += 1
  }

  @Test("[Tekkon] StaticKeyLayout_Dachen")
  func testQwertyDachenKeys() async throws {
    // Testing Dachen Traditional Mapping (QWERTY)
    var c = Tekkon.Composer(arrange: .ofDachen)
    var counter = 0
    Self.checkEq(&counter, &c, " ", " ")
    Self.checkEq(&counter, &c, "18 ", "ㄅㄚ ")
    Self.checkEq(&counter, &c, "m,4", "ㄩㄝˋ")
    Self.checkEq(&counter, &c, "5j/ ", "ㄓㄨㄥ ")
    Self.checkEq(&counter, &c, "fu.", "ㄑㄧㄡ")
    Self.checkEq(&counter, &c, "g0 ", "ㄕㄢ ")
    Self.checkEq(&counter, &c, "xup6", "ㄌㄧㄣˊ")
    Self.checkEq(&counter, &c, "xu;6", "ㄌㄧㄤˊ")
    Self.checkEq(&counter, &c, "z/", "ㄈㄥ")
    Self.checkEq(&counter, &c, "tjo ", "ㄔㄨㄟ ")
    Self.checkEq(&counter, &c, "284", "ㄉㄚˋ")
    Self.checkEq(&counter, &c, "2u4", "ㄉㄧˋ")
    Self.checkEq(&counter, &c, "hl3", "ㄘㄠˇ")
    Self.checkEq(&counter, &c, "5 ", "ㄓ ")
    Self.checkEq(&counter, &c, "193", "ㄅㄞˇ")
    #expect(counter == 0)
  }
}
