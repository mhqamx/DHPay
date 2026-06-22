#
# Be sure to run `pod lib lint DHPaySDK.podspec' to ensure this is a
# valid spec before submitting.
#
# Any lines starting with a # are optional, but their use is encouraged
# To learn more about a Podspec see https://guides.cocoapods.org/syntax/podspec.html
#

Pod::Spec.new do |s|
  s.name             = 'DHPaySDK'
  s.version          = '0.1.0'
  s.summary          = 'iOS aggregate payment SDK for WeChat Pay and Alipay.'

# This description is used to generate tags and improve search results.
#   * Think: What does it do? Why did you write it? What is the focus?
#   * Try to keep it short, snappy and to the point.
#   * Write the description between the DESC delimiters below.
#   * Finally, don't worry about the indent, CocoaPods strips it!

  s.description      = <<-DESC
DHPaySDK wraps WeChat Pay and Alipay native SDKs behind one Objective-C/Swift friendly API.
It provides a cashier UI while keeping order signing on the integrator server.
                       DESC

  s.homepage         = 'https://github.com/mhqamx/DHPay'
  # s.screenshots     = 'www.example.com/screenshots_1', 'www.example.com/screenshots_2'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'maxiao' => 'supermax932016@gmail.com' }
  s.source           = { :git => 'https://github.com/mhqamx/DHPay.git', :tag => s.version.to_s }
  # s.social_media_url = 'https://twitter.com/<TWITTER_USERNAME>'

  s.ios.deployment_target = '15.0'

  s.source_files = 'DHPaySDK/Classes/**/*'
  s.public_header_files = 'DHPaySDK/Classes/DHPaySDK.h', 'DHPaySDK/Classes/Public/**/*.h'
  s.resource_bundles = {
    'DHPaySDK' => ['DHPaySDK/Assets/**/*']
  }

  s.requires_arc = true
  s.static_framework = true
  s.frameworks = 'UIKit', 'Foundation'

  s.dependency 'WechatOpenSDK-XCFramework'
  s.dependency 'AlipaySDK-iOS'
end
