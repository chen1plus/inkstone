#!/usr/bin/env swift
import Foundation

// Strips pure-kana syllable entries from the compiled factory lexicon.
// Mixed-script entries (type 5/6) and kaomoji (type 9) are left untouched.

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("strip-factory-kana: \(message)\n".utf8))
  exit(1)
}

func isKana(_ scalar: Unicode.Scalar) -> Bool {
  switch scalar.value {
  case 0x3031 ... 0x3035, // Kana iteration marks
       0x3040 ... 0x309F, // Hiragana
       0x30A0 ... 0x30FF, // Katakana
       0x31F0 ... 0x31FF, // Katakana Phonetic Extensions
       0xFF66 ... 0xFF9F, // Half-width Katakana
       0x1AFF0 ... 0x1AFFF, // Kana Extended-B
       0x1B000 ... 0x1B16F: // Kana Supplement / Extended-A
    return true
  default:
    return false
  }
}

func isPureKana(_ value: String) -> Bool {
  !value.isEmpty && value.unicodeScalars.allSatisfy(isKana)
}

/// Splits a grouped cell on unescaped `|`, preserving original escape sequences.
func groupedTokens(_ cell: Substring) -> [Substring] {
  var tokens: [Substring] = []
  var start = cell.startIndex
  var escaped = false
  var index = cell.startIndex
  while index < cell.endIndex {
    let character = cell[index]
    if escaped {
      escaped = false
    } else if character == "\\" {
      escaped = true
    } else if character == "|" {
      tokens.append(cell[start ..< index])
      start = cell.index(after: index)
    }
    index = cell.index(after: index)
  }
  tokens.append(cell[start ..< cell.endIndex])
  return tokens
}

/// Returns the rewritten VALUE line, or nil when the whole line should be dropped.
func strippedValueLine(_ line: String) -> String? {
  let parts = line.split(separator: "\t", omittingEmptySubsequences: false)
  guard let first = parts.first else { return line }

  // Type A grouped line: `>typeID<TAB>value|value...`.
  if first.hasPrefix(">"), parts.count == 2,
     let typeID = Int32(first.dropFirst()), typeID == 8 || typeID == 9 {
    let tokens = groupedTokens(parts[1])
    let kept = tokens.filter { !isPureKana(String($0)) }
    if kept.count == tokens.count { return line }
    if kept.isEmpty { return nil }
    return "\(first)\t\(kept.joined(separator: "|"))"
  }

  // Type D contextual line: `!value<TAB>typeID<TAB>...`.
  if first.hasPrefix("!"), parts.count > 4,
     let typeID = Int32(parts[1]), typeID == 8 || typeID == 9,
     isPureKana(String(first.dropFirst())) {
    return nil
  }

  // Type C line: `value<TAB>probability<TAB>typeID[<TAB>context]`.
  if (parts.count == 3 || parts.count == 4),
     let typeID = Int32(parts[2]), typeID == 8 || typeID == 9,
     isPureKana(String(parts[0])) {
    return nil
  }

  return line
}

guard CommandLine.arguments.count == 2 else {
  fail("usage: strip-factory-kana.swift <path-to-txtMap>")
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let content = try? String(contentsOf: url, encoding: .utf8) else {
  fail("cannot read \(url.path)")
}

let lines = content.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
guard let valuesHeader = lines.firstIndex(of: "#PRAGMA:VANGUARD_HOMA_LEXICON_VALUES"),
      let keyHeader = lines.firstIndex(of: "#PRAGMA:VANGUARD_HOMA_LEXICON_KEY_LINE_MAP"),
      valuesHeader < keyHeader else {
  fail("missing VALUES or KEY_LINE_MAP section in \(url.path)")
}

let oldValues = Array(lines[(valuesHeader + 1) ..< keyHeader])
let oldKeyLines = lines[(keyHeader + 1)...].filter { !$0.isEmpty }

/// Maps an old VALUE line index to its new index after removal.
var oldToNew = [Int]()
oldToNew.reserveCapacity(oldValues.count + 1)
var newValues = [String]()
newValues.reserveCapacity(oldValues.count)
var droppedCount = 0
for oldLine in oldValues {
  oldToNew.append(newValues.count)
  if let rewritten = strippedValueLine(oldLine) {
    newValues.append(rewritten)
  } else {
    droppedCount += 1
  }
}
oldToNew.append(newValues.count)

var newKeyLines = [String]()
newKeyLines.reserveCapacity(oldKeyLines.count)
var removedKeys = 0
var cursor = 0
for keyLine in oldKeyLines {
  let parts = keyLine.split(separator: "\t", omittingEmptySubsequences: false)
  guard parts.count == 3, let start = Int(parts[1]), let count = Int(parts[2]),
        count > 0, start == cursor, start + count <= oldValues.count else {
    fail("malformed or non-contiguous KEY_LINE_MAP line: \(keyLine)")
  }
  cursor += count
  let newStart = oldToNew[start]
  let newCount = oldToNew[start + count] - newStart
  if newCount == 0 {
    removedKeys += 1
  } else {
    newKeyLines.append("\(parts[0])\t\(newStart)\t\(newCount)")
  }
}
guard cursor == oldValues.count else {
  fail("KEY_LINE_MAP covers \(cursor) of \(oldValues.count) VALUE lines")
}

let header = lines[..<valuesHeader].map { line -> String in
  if line.hasPrefix("ENTRY_COUNT\t") { return "ENTRY_COUNT\t\(newValues.count)" }
  if line.hasPrefix("KEY_COUNT\t") { return "KEY_COUNT\t\(newKeyLines.count)" }
  return line
}

var output = header
output.append("#PRAGMA:VANGUARD_HOMA_LEXICON_VALUES")
output.append(contentsOf: newValues)
output.append("#PRAGMA:VANGUARD_HOMA_LEXICON_KEY_LINE_MAP")
output.append(contentsOf: newKeyLines)
output.append("")

do {
  try output.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
} catch {
  fail("cannot write \(url.path): \(error)")
}

print("  → stripped \(droppedCount) kana entries, removed \(removedKeys) keys, \(newValues.count) entries remain")
