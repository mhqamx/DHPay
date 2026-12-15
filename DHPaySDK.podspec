Pod::Spec.new do |s|
  s.name             = 'DHPaySDK'
  s.version          = '0.2.1'
  s.summary          = 'iOS 微信支付、支付宝 App 直调 SDK。'
  s.description      = 'OC / Swift 直接传入服务端签好的单渠道凭据，SDK 负责调起对应 App 和转发支付结果。'
  s.homepage         = 'https://github.com/mhqamx/DHPay'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'maxiao' => 'supermax932016@gmail.com' }
  s.source           = { :git => 'https://github.com/mhqamx/DHPay.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'

  s.vendored_frameworks = 'DHPaySDK.xcframework'
  s.resource_bundles = {
    'DHPaySDKPrivacy' => ['PrivacyInfo.xcprivacy']
  }
  s.static_framework = true
  s.frameworks = 'UIKit', 'Foundation'

  s.dependency 'WechatOpenSDK-XCFramework', '2.0.5'
  s.dependency 'AlipaySDK-iOS', '15.8.30'
end
