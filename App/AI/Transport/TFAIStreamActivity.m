#import "TFAIStreamActivity.h"
#import <math.h>

@interface TFAIStreamActivity ()
@property NSTimeInterval startedAt, lastPacketAt, lastContentAt, contentIdleOffset;
@property BOOL receivedPacket, receivedContent;
@property NSString *phase;
@end

@implementation TFAIStreamActivity
- (instancetype)initAt:(NSTimeInterval)now {
 if((self=[super init])){_startedAt=now;_phase=@"waiting";}
 return self;
}
- (void)packetAt:(NSTimeInterval)now bytes:(NSUInteger)bytes {
 if(!bytes)return;
 self.receivedPacket=YES;
 if(!self.localOperation)self.lastPacketAt=now;
}
- (void)contentAt:(NSTimeInterval)now phase:(NSString *)phase {
 if(![@[@"reasoning",@"replying",@"tool_request"] containsObject:phase])return;
 self.receivedContent=YES;self.phase=phase;
 if(!self.localOperation)self.lastContentAt=now;
}
// Local approval, tool and build time is not provider latency: fold it into the
// offset once instead of reporting it as "no data for N seconds".
- (void)setLocalOperation:(BOOL)value {
 if(value==_localOperation)return;
 NSTimeInterval now=NSProcessInfo.processInfo.systemUptime;
 if(value){self.contentIdleOffset+=[self contentIdleAt:now];self.receivedContent=YES;}
 else self.lastContentAt=now;
 _localOperation=value;
}
- (NSTimeInterval)contentIdleAt:(NSTimeInterval)now {
 if(self.localOperation)return self.contentIdleOffset;
 NSTimeInterval base=self.receivedContent?self.lastContentAt:self.startedAt;
 return self.contentIdleOffset+MAX(0,now-base);
}
- (void)setPaused:(BOOL)value {
 if(value==_paused)return;
 if(value)[self setLocalOperation:YES];
 else if(self.localOperation)[self setLocalOperation:NO];
 _paused=value;
}
- (BOOL)isPaused{return _paused;}
- (NSDictionary *)statusAt:(NSTimeInterval)now {
 // Per-request packet clock. Local operations already own the packet idle time.
 NSTimeInterval packetIdle=self.localOperation?self.contentIdleOffset:MAX(0,now-(self.receivedPacket?self.lastPacketAt:self.startedAt));
 NSTimeInterval contentIdle=[self contentIdleAt:now];
 BOOL waiting=!self.receivedContent||contentIdle>=15;
 NSString *message;
 if(packetIdle>=15){message=[NSString stringWithFormat:@"等待服务端数据 · %.0f 秒无新数据",floor(packetIdle)];}
 else if(waiting&&self.receivedPacket){message=self.receivedContent?[NSString stringWithFormat:@"连接有数据，等待模型内容 · %.0f 秒无新内容",floor(contentIdle)]:@"正在接收响应数据 · 尚未返回可显示内容";}
 else if(!self.receivedPacket&&!self.receivedContent){message=@"请求已发出 · 等待服务端响应";}
 else {NSString *label=[self.phase isEqual:@"reasoning"]?@"正在接收思考内容":[self.phase isEqual:@"tool_request"]?@"正在接收工具请求":@"正在接收回复";message=[NSString stringWithFormat:@"%@ · 最近内容 %.0f 秒前",label,floor(contentIdle)];}
 return @{@"phase":self.phase?:@"waiting",@"waiting":@(waiting),@"hasPacket":@(self.receivedPacket),@"hasContent":@(self.receivedContent),@"packetIdleSeconds":@(packetIdle),@"contentIdleSeconds":@(contentIdle),@"elapsedSeconds":@(MAX(0,now-self.startedAt)),@"message":message};
}
@end
