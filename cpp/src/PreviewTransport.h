#pragma once
#include <algorithm>
#include <cmath>

struct PreviewTransport {
    double time;
    double rate;
    bool seek;
};

// The editor owns the playhead. Clamp to the last video frame when the
// independently encoded streams have slightly different end times.
inline PreviewTransport previewTransport(double audioTime, double duration, double videoTime,
                                       double speed, bool playing, bool wrapped,
                                       double previousPausedTime) {
    double last = std::max(0.0, duration - 1.0 / 600);
    double target = std::clamp(audioTime, 0.0, last);
    double rate = playing && audioTime < last ? speed : 0.0;
    bool moved = rate == 0 ? std::abs(target - previousPausedTime) > 0.0005
                           : std::abs(target - videoTime) > 0.080;
    return {target, rate, wrapped || moved || !std::isfinite(videoTime)};
}
