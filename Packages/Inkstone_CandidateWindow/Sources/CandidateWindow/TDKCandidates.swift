import Foundation

#if os(macOS)
  import TDK4AppKit

  public typealias CtlCandidateTDKOLD = TDK4AppKit.CtlCandidateTDK4AppKit
  public typealias CtlCandidateTDK = GSI4AppKit.CtlCandidateGSI4AppKit
#endif
