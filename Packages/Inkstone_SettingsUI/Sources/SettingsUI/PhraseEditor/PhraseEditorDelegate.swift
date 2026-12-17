import Foundation

public protocol PhraseEditorDelegate: AnyObject {
  var currentInputMode: Shared.InputMode { get }
  func retrieveData(mode: Shared.InputMode, type: LXAssembly.ReplaceableUserDataType) -> String
  @discardableResult
  func saveData(
    mode: Shared.InputMode,
    type: LXAssembly.ReplaceableUserDataType,
    data: String
  )
    -> String
  func consolidate(text strProcessed: inout String, pragma shouldCheckPragma: Bool)
  func openPhraseFile(
    mode: Shared.InputMode,
    type: LXAssembly.ReplaceableUserDataType,
    using: FileOpenMethod
  )
  func tagOverrides(in strProcessed: inout String, mode: Shared.InputMode)
}
