import Darwin
import Foundation
import SwiftUI

@main
struct InkstoneDebuggableMain {
  @MainActor
  static func main() async {
    let arguments = Array(CommandLine.arguments.dropFirst())
    if arguments.contains("--help") || arguments.contains("-h") {
      DebuggableHeadless.printHelp()
      exit(0)
    }
    if arguments.contains("--mcp") {
      exit(await DebuggableHeadless.runMCP(arguments: arguments))
    }
    if let cliIndex = arguments.firstIndex(of: "--cli") {
      let cliArguments = Array(arguments[(cliIndex + 1)...])
      exit(await DebuggableHeadless.runCLI(arguments: cliArguments))
    }
    InkstoneDebuggableApp.main()
  }
}
