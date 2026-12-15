// swift-tools-version: 6.0
import PackageDescription

// **本檔是封堵檔（blocker），不是建置設定檔。** 理由同聚合體根部之 `Package@swift-6.0.swift`：
// Swift 6.0／6.1 無 Approachable Concurrency，本套件在該兩版下
// 不存在有意義的產物形態。
#error(
  """
  VanguardSwiftExtension 不支援 Swift 6.0 / 6.1 toolchain（無 Approachable Concurrency）。
  請改用 Swift 6.4 以上（Package.swift）。
  """
)
