#import "VideoPreview.h"
#import "MediaDownloader.h"
#import "AudioEngine.h"
#import "PreviewTransport.h"
#import <AVFoundation/AVFoundation.h>

@interface VideoPreview () <MediaDownloaderDelegate>
@end

@implementation VideoPreview {
    MediaDownloader* _download;
    AVPlayer* _player;
    AVPlayerLayer* _video;
    NSTextField* _status;
    BOOL _seeking;
    double _pausedTime;
    int64_t _loopCount;
}

- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.wantsLayer = YES;
        self.layer.backgroundColor = NSColor.blackColor.CGColor;
        self.layer.cornerRadius = 6;
        self.layer.masksToBounds = YES;
        _video = [AVPlayerLayer layer];
        _video.videoGravity = AVLayerVideoGravityResizeAspect;
        [self.layer addSublayer:_video];
        _status = [NSTextField wrappingLabelWithString:@""];
        _status.alignment = NSTextAlignmentCenter;
        _status.textColor = NSColor.whiteColor;
        [self addSubview:_status];
        self.hidden = YES;
        [self setAccessibilityLabel:@"Video preview"];
    }
    return self;
}

- (void)layout {
    [super layout];
    _video.frame = self.bounds;
    _status.preferredMaxLayoutWidth = MAX(1, NSWidth(self.bounds) - 12);
    NSSize size = _status.fittingSize;
    _status.frame = NSMakeRect(6, (NSHeight(self.bounds)-size.height)/2,
                               _status.preferredMaxLayoutWidth, size.height);
}

- (void)showStatus:(NSString*)message {
    _status.stringValue = message;
    _status.hidden = !message.length;
    self.needsLayout = YES;
}

- (void)showURL:(NSString*)url {
    [self closePreview];
    self.hidden = NO;
    [self showStatus:@"Loading video…"];
    _download = [[MediaDownloader alloc] initForVideoPreview];
    _download.delegate = self;
    [_download downloadURL:url];
}

- (void)closePreview {
    _download.delegate = nil;
    [_download cancel];
    _download = nil;
    [_player pause];
    [_player.currentItem cancelPendingSeeks];
    _video.player = nil;
    _player = nil;
    _seeking = NO;
    _pausedTime = -1;
    _loopCount = -1;
    self.hidden = YES;
}

- (void)mediaDownloader:(MediaDownloader*)dl progress:(double)frac {
    if (dl == _download && frac > 0)
        [self showStatus:[NSString stringWithFormat:@"Downloading video… %.0f%%", frac * 100]];
}

- (void)mediaDownloader:(MediaDownloader*)dl stage:(NSString*)message {
    if (dl == _download) [self showStatus:message];
}

- (void)mediaDownloader:(MediaDownloader*)dl didFailWithError:(NSString*)message {
    if (dl == _download) [self showStatus:message];
}

- (void)mediaDownloader:(MediaDownloader*)dl didFinishWithPath:(NSString*)path title:(NSString*)title {
    if (dl != _download) return;
    (void)title;
    _player = [AVPlayer playerWithURL:[NSURL fileURLWithPath:path]];
    _player.muted = YES;
    _player.automaticallyWaitsToMinimizeStalling = NO;
    _video.player = _player;
    [self showStatus:@"Opening video…"];
}

- (void)syncWithEngine:(AudioEngine*)engine {
    if (!_player || !engine) return;
    AVPlayerItem* item = _player.currentItem;
    if (item.status == AVPlayerItemStatusFailed) {
        [self showStatus:item.error.localizedDescription ?: @"Could not open video"];
        _video.player = nil;
        _player = nil;
        return;
    }
    double duration = CMTimeGetSeconds(item.duration);
    if (item.status != AVPlayerItemStatusReadyToPlay || !std::isfinite(duration)) return;
    if (!_status.hidden) [self showStatus:@""];
    if (_seeking) return;
    int64_t wraps = engine->loopWrapCount();
    auto transport = previewTransport(engine->currentTime(), duration,
        CMTimeGetSeconds(_player.currentTime), engine->speed(), engine->isPlaying(),
        wraps != _loopCount, _pausedTime);
    _loopCount = wraps;
    _pausedTime = transport.rate == 0 ? transport.time : -1;
    if (_player.rate != transport.rate) _player.rate = transport.rate;
    if (transport.seek) {
        _seeking = YES;
        __weak VideoPreview* weakSelf = self;
        [_player seekToTime:CMTimeMakeWithSeconds(transport.time, 600)
            toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:^(BOOL finished) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    VideoPreview* view = weakSelf;
                    if (view && view->_player.currentItem == item) {
                        view->_seeking = NO;
                        if (!finished) view->_pausedTime = -1;
                    }
                });
            }];
    }
}

@end
