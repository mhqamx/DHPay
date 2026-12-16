Pod::Spec.new do |s|
  s.name             = 'DHPaySDK'
  s.version          = '0.2.2'
  s.summary          = 'iOS 微信支付、支付宝 App 直调 SDK。'
  s.description      = 'OC / Swift 直接传入服务端签好的单渠道凭据，SDK 负责调起对应 App 和转发支付结果。'
  s.homepage         = 'https://github.com/mhqamx/DHPay'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'maxiao' => 'supermax932016@gmail.com' }
  s.source           = { :git => 'https://github.com/mhqamx/DHPay.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'

  s.static_framework = true
  s.frameworks = 'UIKit', 'Foundation'

  # 默认安装保留两个渠道。Core 只交付本 SDK，渠道库和支付宝资源由宿主提供。
  s.default_subspec = 'Full'
  s.subspec 'Core' do |core|
    core.vendored_frameworks = 'DHPaySDK.xcframework'
    core.resource_bundles = { 'DHPaySDKPrivacy' => ['PrivacyInfo.xcprivacy'] }
  end

  s.subspec 'Full' do |full|
    full.dependency 'DHPaySDK/Core'
    full.dependency 'WechatOpenSDK-XCFramework', '2.0.5'
    full.dependency 'AlipaySDK-iOS', '15.8.30'
  end
end
