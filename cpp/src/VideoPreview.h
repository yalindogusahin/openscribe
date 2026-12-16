#import <Cocoa/Cocoa.h>
class AudioEngine;

@interface VideoPreview : NSView
- (void)showURL:(NSString*)url;
- (void)closePreview;
- (void)syncWithEngine:(AudioEngine*)engine;
@end
