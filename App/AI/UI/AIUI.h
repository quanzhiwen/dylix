#import "../AIContracts.h"
FOUNDATION_EXPORT void TFAIAddContext(UIViewController * _Nonnull controller,NSString * _Nonnull text,NSString * _Nonnull title);
// "availability" checks menu sources: {build_log: BOOL, diagnostics: BOOL}.
// User-selected "build_log" / "diagnostics" returns {text, title, available}.
// Empty sources must not return placeholder text or a whole build-result report.
FOUNDATION_EXPORT void TFAISetContextProvider(UIViewController * _Nonnull controller,void (^ _Nonnull provider)(NSString * _Nonnull kind,TFAIResult _Nonnull completion));
