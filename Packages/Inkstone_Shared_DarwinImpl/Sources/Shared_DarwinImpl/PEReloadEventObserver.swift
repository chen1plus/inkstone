// `@Observable` 是 Swift macro（`Observation`，macOS 14 起），展開需要 6.2 以上的巨集外掛，
// 本套件只在 6.4+ toolchain 下建置，故無守衛需求。

  import AppKit
  import Combine

  // MARK: - PEReloadEventObserver

  @available(macOS 14, *)
  @MainActor
  @Observable
  public final class PEReloadEventObserver {
    // MARK: Lifecycle

    public init() {
      self.observation = Broadcaster.shared
        .observe(\.eventForReloadingPhraseEditor, options: [.new]) { [weak self] _, _ in
          self?.touch()
        }
    }

    deinit {
      mainSync { observation?.invalidate() }
    }

    // MARK: Public

    public static let shared = PEReloadEventObserver()

    public var id = UUID().uuidString

    public static func == (
      lhs: PEReloadEventObserver,
      rhs: PEReloadEventObserver
    )
      -> Bool { lhs.id == rhs.id }

    nonisolated public func touch() {
      mainSync {
        id = UUID().uuidString
      }
    }

    // MARK: Private

    @ObservationIgnored
    private var observation: NSKeyValueObservation?
  }

