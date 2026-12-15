import Foundation

public enum OS {
  public static let currentOSVersionString: String = {
    let strSet = ProcessInfo().operatingSystemVersion
    return "\(strSet.majorVersion).\(strSet.minorVersion).\(strSet.patchVersion)"
  }()

  public static func ifAvailable(_ givenOSVersion: Double) -> Bool {
    let rawResult = currentOSVersionString.versionCompare(givenOSVersion.description)
    return [.orderedDescending].contains(rawResult)
  }

  public static func ifUnavailable(_ givenOSVersion: Double) -> Bool {
    let rawResult = currentOSVersionString.versionCompare(givenOSVersion.description)
    return [.orderedSame, .orderedAscending].contains(rawResult)
  }
}
