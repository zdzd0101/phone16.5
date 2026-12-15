#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

// 如需 16.5.1，把下面两处 16_5 / 16.5 改成 16_5_1 / 16.5.1 即可
static NSString * const kSafari165UA =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1";

static NSString *Patched165UA(NSString *ua) {
    if (!ua || ua.length == 0) {
        return kSafari165UA;
    }
    if ([ua containsString:@"Macintosh"]) {
        return ua;
    }
    if ([ua containsString:@"iPhone OS 16_2"] || [ua containsString:@"Version/16.2"]) {
        return kSafari165UA;
    }
    return ua;
}

%hook WKWebView

- (instancetype)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration {
    WKWebView *wv = %orig;
    if (wv) {
        [wv setCustomUserAgent:kSafari165UA];
    }
    return wv;
}

- (void)setCustomUserAgent:(NSString *)ua {
    %orig(Patched165UA(ua));
}

- (void)_setCustomUserAgent:(NSString *)ua {
    %orig(Patched165UA(ua));
}

%end

%hook WKWebpagePreferences

- (void)_setCustomUserAgent:(NSString *)ua {
    if (self.preferredContentMode == WKContentModeDesktop) {
        %orig;
        return;
    }
    %orig(Patched165UA(ua));
}

%end
