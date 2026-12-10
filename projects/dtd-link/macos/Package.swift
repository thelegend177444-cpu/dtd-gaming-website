// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DTDLink",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "DTDLink", targets: ["DTDLink"])],
    targets: [.executableTarget(name: "DTDLink")]
)
