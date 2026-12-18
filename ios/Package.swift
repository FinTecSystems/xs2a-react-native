// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .standardizedFileURL
let fileManager = FileManager.default

@MainActor
func containsXcodeProject(at directory: URL) -> Bool {
    guard let contents = try? fileManager.contentsOfDirectory(
        at: directory,
        includingPropertiesForKeys: nil
    ) else {
        return false
    }

    return contents.contains { $0.pathExtension == "xcodeproj" }
}

@MainActor
func appIOSDirectory() -> URL? {
    var ancestor = packageRoot
    for _ in 0..<8 {
        if containsXcodeProject(at: ancestor) {
            return ancestor
        }

        let iosDirectory = ancestor.appendingPathComponent("ios", isDirectory: true)
        if containsXcodeProject(at: iosDirectory) {
            return iosDirectory
        }

        let parent = ancestor.deletingLastPathComponent()
        guard parent != ancestor else {
            break
        }
        ancestor = parent
    }

    var pending: [(directory: URL, depth: Int)] = [
        (packageRoot.deletingLastPathComponent(), 0)
    ]
    while !pending.isEmpty {
        let current = pending.removeFirst()
        guard current.depth < 4,
              let contents = try? fileManager.contentsOfDirectory(
                  at: current.directory,
                  includingPropertiesForKeys: [.isDirectoryKey]
              ) else {
            continue
        }

        for entry in contents {
            guard ![".git", "Pods", "build", "node_modules"].contains(entry.lastPathComponent),
                  (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
                continue
            }

            if containsXcodeProject(at: entry) {
                return entry
            }
            pending.append((entry, current.depth + 1))
        }
    }

    return nil
}

func relativePath(from base: URL, to destination: URL) -> String {
    let baseComponents = base.standardizedFileURL.pathComponents
    let destinationComponents = destination.standardizedFileURL.pathComponents
    var commonCount = 0

    while commonCount < baseComponents.count,
          commonCount < destinationComponents.count,
          baseComponents[commonCount] == destinationComponents[commonCount] {
        commonCount += 1
    }

    let parentComponents = Array(repeating: "..", count: baseComponents.count - commonCount)
    let childComponents = Array(destinationComponents.dropFirst(commonCount))
    return (parentComponents + childComponents).joined(separator: "/")
}

guard let appIOSDirectory = appIOSDirectory() else {
    fatalError("Run `npx react-native spm` from an app with an iOS Xcode project before resolving this package.")
}

let reactNativePackagePath = relativePath(
    from: packageRoot,
    to: appIOSDirectory.appendingPathComponent("build/xcframeworks", isDirectory: true)
)
let codegenPackagePath = relativePath(
    from: packageRoot,
    to: appIOSDirectory.appendingPathComponent("build/generated/ios", isDirectory: true)
)

let reactNativeProducts: [Target.Dependency] = [
    .product(name: "ReactHeaders", package: "ReactNative"),
    .product(name: "ReactNativeHeaders", package: "ReactNative"),
    .product(name: "ReactNativeDependenciesHeaders", package: "ReactNative"),
]

let package = Package(
    name: "Xs2aReactNative",
    platforms: [.iOS("15.1")],
    products: [
        .library(
            name: "Xs2aReactNative",
            type: .static,
            targets: ["Xs2aReactNativeSwift", "Xs2aReactNativeObjC"]
        ),
    ],
    dependencies: [
        .package(name: "ReactNative", path: reactNativePackagePath),
        .package(name: "React-GeneratedCode", path: codegenPackagePath),
        .package(
            url: "https://github.com/FinTecSystems/xs2a-ios.git",
            exact: "2.3.4"
        ),
    ],
    targets: [
        .target(
            name: "Xs2aReactNativeSwift",
            dependencies: reactNativeProducts + [
                .product(name: "ReactAppHeaders", package: "React-GeneratedCode"),
                .product(name: "XS2AiOS", package: "xs2a-ios"),
            ],
            path: ".",
            sources: [
                "Xs2aReactNativeModule.swift",
                "Xs2aReactNativeViewManager.swift",
            ]
        ),
        .target(
            name: "Xs2aReactNativeObjC",
            dependencies: reactNativeProducts,
            path: ".",
            sources: [
                "Xs2aReactNativeModule.mm",
                "Xs2aReactNativeViewManager.m",
            ],
            publicHeadersPath: "include"
        ),
    ],
    cxxLanguageStandard: .cxx20
)
