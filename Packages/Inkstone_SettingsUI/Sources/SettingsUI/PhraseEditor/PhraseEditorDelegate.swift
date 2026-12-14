import Foundation

public protocol PhraseEditorDelegate: AnyObject {
  var currentInputMode: Shared.InputMode { get }
  var isCassetteModeEnabledInLM: Bool { get set }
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
  func performAsyncTaskBypassingCassetteMode<T>(
    _ task: @escaping (@escaping () -> ()) throws -> T
  ) rethrows -> T
  func performSyncTaskBypassingCassetteMode<T>(
    _ task: () throws -> T
  ) rethrows -> T
}
