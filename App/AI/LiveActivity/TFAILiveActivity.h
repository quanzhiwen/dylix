#import <Foundation/Foundation.h>
// Class contract shared with TFTaskActivity.swift (@objc(TFTaskLiveActivity)).
// A fixed ObjC name keeps the bridge independent of Swift module mangling.
@interface TFTaskLiveActivity : NSObject
+ (void)update:(NSString *)stage count:(NSInteger)count steps:(NSInteger)steps;
+ (void)finish:(BOOL)success;
@end

void TFAILiveUpdate(NSString *stage,NSUInteger count,NSUInteger steps);
void TFAILiveEnd(BOOL success);

BOOL TFAILiveActivityAvailable(void);
NSString *TFAILiveStatus(void);
