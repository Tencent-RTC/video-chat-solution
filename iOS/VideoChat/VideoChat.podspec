Pod::Spec.new do |spec|
  spec.name                  = 'VideoChat'
  spec.version               = '1.0.0'
  spec.platform= :ios
  spec.ios.deployment_target = '15.0'
  spec.license               = { :type => 'MIT', :file => 'LICENSE' }
  spec.homepage              = 'https://trtc.io/'
  spec.documentation_url     = 'https://trtc.io/document'
  spec.authors               = 'trtc.io'
  spec.summary               = 'trtc.io 1v1 social video chat solution.'
  spec.description           = <<-DESC
  VideoChat provides a complete 1v1 social video chat solution, including user discovery,
  1v1 video calling, in-call controls, conversation, user profile and beauty features.
                               DESC

  spec.static_framework = true
  spec.xcconfig         = { 'VALID_ARCHS' => 'armv7 arm64 x86_64' }
  spec.swift_version    = '5.0'
  spec.frameworks       = 'UIKit', 'Foundation'

  spec.source = { :path => './' }

  spec.dependency 'SnapKit'
  spec.dependency 'Kingfisher'
  spec.dependency 'AtomicX'
  spec.dependency 'AtomicXCore'

  spec.dependency 'TUICore'
  spec.dependency 'TIMCommon_Swift'
  spec.dependency 'TUIConversation_Swift'
  spec.dependency 'TUIChat_Swift'

  spec.source_files ='Sources/**/*.{swift,h,m}'

  spec.resource_bundles = {
   'VideoChatBundle' => ['Resources/*.xcassets', 'Resources/Localized/*.xcstrings',]
  }
end
