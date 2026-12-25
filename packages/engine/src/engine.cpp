#include <algorithm>
#include <cstdint>

// Input is an RGBA thumbnail. Omit translucent borders from exposure estimates.
// Output matches the adjustment sliders, allowing manual overrides after Auto.
extern "C" __attribute__((visibility("default"))) void vn_auto(
    const uint8_t* rgba, int32_t count, int32_t* tone) {
  int histogram[256] = {};
  int samples = 0;
  for (int i = 0; i < count; ++i, rgba += 4) {
    if (rgba[3] < 128) continue;
    ++histogram[(54 * rgba[0] + 183 * rgba[1] + 19 * rgba[2]) >> 8];
    ++samples;
  }
  if (!samples) {
    tone[0] = tone[1] = 0;
    return;
  }
  const auto quantile = [&](int percent) {
    int target = (samples * percent + 99) / 100;
    for (int i = 0; i < 256; ++i) {
      target -= histogram[i];
      if (target <= 0) return i;
    }
    return 255;
  };
  // Use robust endpoints to limit the impact of isolated highlights.
  const int low = quantile(3), high = quantile(97);
  tone[0] = std::clamp((246 - high - low) / 5, -28, 32);
  tone[1] = std::clamp((205 - (high - low)) / 5, -6, 24);
}
