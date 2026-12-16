#include "../../cpp/src/PreviewTransport.h"
#include <cassert>

int main() {
    auto play = previewTransport(12, 60, 12.01, 0.5, true, false, -1);
    assert(play.rate == 0.5 && !play.seek);
    auto pause = previewTransport(12, 60, 12.01, 1, false, false, -1);
    assert(pause.rate == 0 && pause.seek);
    assert(!previewTransport(12, 60, 11.99, 1, false, false, 12).seek);
    assert(previewTransport(12.01, 60, 12, 1, false, false, 12).seek);
    assert(previewTransport(30, 60, 12, 2, true, false, -1).seek);
    assert(previewTransport(12, 60, 12.04, 2, true, true, -1).seek);
    auto end = previewTransport(61, 60, 60, 1, true, false, -1);
    assert(end.time < 60 && end.rate == 0);
}
