/* Memory display that defers reading DMA data until waitDMA(). */
#pragma once
#include <cassert>
#include <cstdint>
#include <vector>
namespace lgfx {
class LGFXBase {
public:
    LGFXBase(int w, int h) : pixels(w * h, 0x1234), w_(w), h_(h) {}
    int width() const { return w_; }
    int height() const { return h_; }
    bool getSwapBytes() const { return swap_; }
    void setSwapBytes(bool value) { swap_ = value; }
    void startWrite() { assert(!active); active = true; }
    void endWrite() { assert(active && !pending_); active = false; }
    void pushImage(int x, int y, int w, int h, const uint16_t *data) {
        assert(active && !pending_ && x >= 0 && y >= 0 && x + w <= w_ && y + h <= h_);
        ++writes;
        for (int row = 0; row < h; ++row)
            for (int col = 0; col < w; ++col) {
                const auto color = data[row * w + col];
                pixels[(row+y) * w_ + col+x] = swap_ ? color : (color << 8) | (color >> 8);
            }
    }
    void pushImageDMA(int x, int y, int w, int h, const uint16_t *data) {
        assert(!pending_);
        ++dmaWrites;
        x_ = x; y_ = y; width_ = w; height_ = h;
        pending_ = data;
    }
    void waitDMA() {
        if (!pending_) return;
        const auto data = pending_;
        pending_ = nullptr;
        pushImage(x_, y_, width_, height_, data);
    }
    std::vector<uint16_t> pixels;
    unsigned writes = 0, dmaWrites = 0;
    bool active = false;
private:
    int w_, h_, x_, y_, width_, height_;
    const uint16_t *pending_ = nullptr;
    bool swap_ = true;
};
}
