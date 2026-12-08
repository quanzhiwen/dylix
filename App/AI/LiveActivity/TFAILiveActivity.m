#import "TFAILiveActivity.h"
#import <objc/message.h>
#import <dlfcn.h>
static NSString *bridgeError;
// The framework binary carries a Mach-O LC_LOAD_DYLIB dependency on ActivityKit
// but only loads it on first message, so probing is safe below iOS 16.2.
static Class ActivityBridge(void){
 static Class cls;static dispatch_once_t once;
 dispatch_once(&once,^{
  NSString *path=[NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:@"TFTaskActivity.framework/TFTaskActivity"];
  if(!dlopen(path.fileSystemRepresentation,RTLD_NOW|RTLD_LOCAL)){const char *error=dlerror();bridgeError=error?@(error):@"实时活动框架未加载";NSLog(@"[AI Live Activity] %@",bridgeError);return;}
  cls=NSClassFromString(@"TFTaskLiveActivity");
  if(!cls)bridgeError=@"实时活动类未链接";
 });
 return cls;
}
static BOOL CanUpdate(void){BOOL yes=NO;if(@available(iOS 16.2,*))yes=ActivityBridge()!=Nil;return yes;}
void TFAILiveUpdate(NSString *stage,NSUInteger count,NSUInteger steps){if(!CanUpdate())return;((void(*)(id,SEL,id,NSInteger,NSInteger))objc_msgSend)((id)ActivityBridge(),NSSelectorFromString(@"update:count:steps:"),stage,(NSInteger)count,(NSInteger)steps);}
void TFAILiveEnd(BOOL success){if(!CanUpdate())return;((void(*)(id,SEL,BOOL))objc_msgSend)((id)ActivityBridge(),NSSelectorFromString(@"finish:"),success);}
BOOL TFAILiveActivityAvailable(void){return CanUpdate()&&((BOOL(*)(id,SEL))objc_msgSend)((id)ActivityBridge(),NSSelectorFromString(@"isAvailable"))!=0;}
NSString *TFAILiveStatus(void){if(!CanUpdate())return bridgeError?:@"当前系统未启用实时活动";return ((id(*)(id,SEL))objc_msgSend)((id)ActivityBridge(),NSSelectorFromString(@"status"));}