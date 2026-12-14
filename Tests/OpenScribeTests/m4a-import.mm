// Run with test-m4a-import.sh on macOS.
#import "../../cpp/src/AudioEngine.mm"
#include <cstdio>

int main(int argc, char** argv) {
    @autoreleasepool {
        if (argc != 3) return 2;
        std::vector<float> pcm;
        int64_t frames = 0;
        if (!DecodeFileToStereoFloat(argv[1], 48000, pcm, frames)) return 1;
        double seconds = frames / 48000.0;
        fprintf(stderr, "Decoded %.3f seconds\n", seconds);
        return std::abs(seconds - std::stod(argv[2])) < 0.08 ? 0 : 1;
    }
}
