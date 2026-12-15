#ifdef __OBJC__
#import <UIKit/UIKit.h>
#else
#ifndef FOUNDATION_EXPORT
#if defined(__cplusplus)
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
#endif
#endif

#import <DHPaySDK/DHPaySDK.h>
#import <DHPaySDK/DHAlipayCredential.h>
#import <DHPaySDK/DHPay.h>
#import <DHPaySDK/DHPayResult.h>
#import <DHPaySDK/DHPayTypes.h>
#import <DHPaySDK/DHWeChatCredential.h>

FOUNDATION_EXPORT double DHPaySDKVersionNumber;
FOUNDATION_EXPORT const unsigned char DHPaySDKVersionString[];
