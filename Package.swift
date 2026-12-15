// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "DHPay",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "DHPaySDK", targets: ["DHPaySDK", "DHPayLink"])
    ],
    targets: [
        .binaryTarget(name: "DHPaySDK", path: "DHPaySDK.xcframework"),
        .binaryTarget(name: "AlipaySDK", path: "Vendor/AlipaySDK.xcframework"),
        .binaryTarget(
            name: "WechatOpenSDK",
            url: "https://dldir1.qq.com/WechatWebDev/opensdk/XCFramework/OpenSDK2.0.5.zip",
            checksum: "00e7c16d76de05cae3f96fd051b928147a17e2047169a5a6e10631a293f0dd14"
        ),
        // 静态二进制不包含渠道依赖，通过同一产品传递所需系统库。
        .target(
            name: "DHPayLink",
            dependencies: ["WechatOpenSDK", "AlipaySDK"],
            path: "Support",
            resources: [.copy("PrivacyInfo.xcprivacy")],
            linkerSettings: [
                .linkedFramework("UIKit"), .linkedFramework("Foundation"),
                .linkedFramework("Security"), .linkedFramework("CFNetwork"),
                .linkedFramework("CoreGraphics"), .linkedFramework("CoreMotion"),
                .linkedFramework("CoreTelephony"), .linkedFramework("CoreText"),
                .linkedFramework("QuartzCore"), .linkedFramework("SystemConfiguration"),
                .linkedFramework("WebKit"), .linkedLibrary("z"),
                .linkedLibrary("sqlite3"), .linkedLibrary("c++")
            ]
        )
    ]
)
