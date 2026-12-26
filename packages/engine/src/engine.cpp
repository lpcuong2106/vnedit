#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <vector>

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

// The image is straight RGBA, top left origin. All brush geometry is relative
// to the original image, so a preview and an export can replay the same path.
namespace {
using Byte = uint8_t;
struct Color {
  Byte r, g, b, a;
};
static_assert(sizeof(Color) == 4);
using RGB = std::array<float, 3>;

float unit(float t) { return std::clamp(t, 0.f, 1.f); }
float smooth(float t) {
  t = unit(t);
  return t * t * (3 - 2 * t);
}
Byte channel(float x) { return Byte(std::clamp(x + 0.5f, 0.f, 255.f)); }
float luma(Color c) { return .2126f * c.r + .7152f * c.g + .0722f * c.b; }
float sq(float x) { return x * x; }

struct Raster {
  Color* p;
  int w, h;
  Color at(int x, int y) const {
    return p[std::clamp(y, 0, h - 1) * w + std::clamp(x, 0, w - 1)];
  }
  Color sample(float x, float y) const {
    x = std::clamp(x, 0.f, float(w - 1));
    y = std::clamp(y, 0.f, float(h - 1));
    int i = int(x), j = int(y);
    auto a = at(i, j), b = at(i + 1, j), c = at(i, j + 1), d = at(i + 1, j + 1);
    x -= i;
    y -= j;
    auto lerp = [&](float u, float v, float s, float t) {
      return channel((u + (v - u) * x) * (1 - y) + (s + (t - s) * x) * y);
    };
    return {lerp(a.r, b.r, c.r, d.r), lerp(a.g, b.g, c.g, d.g),
            lerp(a.b, b.b, c.b, d.b), lerp(a.a, b.a, c.a, d.a)};
  }
  // Sparse, range-weighted kernel for smoothing without blurring strong edges.
  RGB average(int x, int y, int step, bool guided) const {
    const auto center = at(x, y);
    float sum = 0;
    RGB rgb{};
    for (int j = -2; j <= 2; j++)
      for (int i = -2; i <= 2; i++) {
        const auto c = at(x + i * step, y + j * step);
        float weight = c.a / (1.f + .25f * (i * i + j * j));
        if (guided) weight /= 1 + sq((luma(c) - luma(center)) / 22.f);
        sum += weight;
        rgb[0] += weight * c.r;
        rgb[1] += weight * c.g;
        rgb[2] += weight * c.b;
      }
    for (auto& v : rgb) v /= std::max(.001f, sum);
    return rgb;
  }
};

// Smoothly blend neighbouring hue bands. Preserve luminance at zero adjustment.
void colorMix(RGB& v, const float* f) {
  float hi = std::max({v[0], v[1], v[2]}), lo = std::min({v[0], v[1], v[2]});
  float chroma = hi - lo;
  if (chroma < .01f) return;
  float hue = hi == v[0]   ? (v[1] - v[2]) / chroma
              : hi == v[1] ? 2 + (v[2] - v[0]) / chroma
                           : 4 + (v[0] - v[1]) / chroma;
  if (hue < 0) hue += 6;
  constexpr float stops[] = {0, .5, 1, 2, 3, 4, 4.5, 5.3, 6};
  int a = 0;
  while (a < 7 && hue > stops[a + 1]) a++;
  float w = smooth((hue - stops[a]) / (stops[a + 1] - stops[a]));
  auto mix = [&](int k) {
    return f[16 + 3 * a + k] * (1 - w) + f[16 + 3 * ((a + 1) % 8) + k] * w;
  };
  hue = std::fmod(hue + 6 + f[15] * 3 + mix(0) * .75f, 6.f);
  float center = (hi + lo) * .5f, scale = unit(chroma / 28);
  center += mix(2) * 80 * scale;
  chroma = std::min(chroma * (1 + mix(1)),
                    2 * std::max(0.f, std::min(center, 255 - center)));
  for (int k = 0; k < 3; k++) {
    float t = std::abs(hue - 2 * k);
    v[k] = center + chroma * (unit(2 - std::min(t, 6 - t)) - .5f);
  }
}

void adjust(Raster dst, const float* f) {
  if (std::all_of(f, f + 40, [](float v) { return v == 0; })) return;
  const bool bands =
      std::any_of(f + 15, f + 40, [](float v) { return v != 0; });
  const bool local = f[5] || f[9] || f[10] || f[14];
  std::vector<Color> src;
  if (local) src.assign(dst.p, dst.p + dst.w * dst.h);
  Raster original{src.data(), dst.w, dst.h};
  float gain = std::exp2(2 * f[0]);
  int step = std::max(1, std::min(dst.w, dst.h) / 600);
  for (int y = 0; y < dst.h; y++)
    for (int x = 0; x < dst.w; x++) {
      auto& c = dst.p[y * dst.w + x];
      if (!c.a) continue;
      RGB v{float(c.r), float(c.g), float(c.b)};
      float l = luma(c), t = l / 255;
      if (local) {
        auto near = (f[5] || f[9]) ? original.average(x, y, step, true) : v;
        auto far =
            (f[10] || f[14]) ? original.average(x, y, step * 4, false) : v;
        for (int k = 0; k < 3; k++) {
          v[k] += (v[k] - near[k]) * (f[5] * 2.5f - f[9]) +
                  (v[k] - far[k]) * f[14] * .65f;
          if (f[10]) v[k] += (far[k] - v[k]) * f[10];
        }
      }
      if (bands) colorMix(v, f);
      float sat = 1 + f[4] * (1 - unit((std::max({c.r, c.g, c.b}) -
                                        std::min({c.r, c.g, c.b})) /
                                       245.f));
      float change =
          80 * (f[1] * smooth((t - .40f) / .60f) +
                f[2] * smooth((.60f - t) / .60f)) +
          90 * (sq(1 - t) * f[11] + 2 * t * (1 - t) * f[12] + sq(t) * f[13]) +
          f[6] * (55 - 75 * t);
      if (f[8])
        change -= 100 * f[8] *
                  smooth((sq((x + .5f) / dst.w - .5f) +
                          sq((y + .5f) / dst.h - .5f) - .04f) *
                         2.5f);
      if (f[7]) {
        uint32_t hash = uint32_t(x) * 0x85ebca6bu + uint32_t(y) * 0x9e3779b9u;
        hash = (hash ^ (hash >> 16)) * 0x7feb352du;
        change += f[7] * (float(hash >> 24) - 127.5f) * .32f;
      }
      for (int k = 0; k < 3; k++)
        v[k] =
            gain * (l + (v[k] - l) * sat) + change + (k == 1 ? -32 : 20) * f[3];
      c = {channel(v[0]), channel(v[1]), channel(v[2]), c.a};
    }
}

// Fill runs inside a painted selection from the first known pixels on either
// side. Blend both axes with inverse span weights. No reads from inside a hole.
void repair(Raster r, int left, int top, int w, int h,
            const std::vector<Byte>& mask, std::vector<Color>& patch) {
  std::vector<uint16_t> spans(w * h);
  for (int axis = 0; axis < 2; axis++) {
    int n = axis ? h : w;
    for (int line = 0; line < (axis ? w : h); line++) {
      auto index = [&](int i) { return axis ? i * w + line : line * w + i; };
      auto inside = [&](int i) { return mask[index(i)] != 0; };
      auto pixel = [&](int i) {
        return axis ? r.at(left + line, top + i) : r.at(left + i, top + line);
      };
      for (int i = 0; i < n;) {
        if (!inside(i)) {
          ++i;
          continue;
        }
        int a = i - 1;
        while (i < n && inside(i)) ++i;
        if (a < 0 && i == n) continue;
        auto start = pixel(a < 0 ? i : a), end = pixel(i == n ? a : i);
        for (int j = a + 1; j < i; j++) {
          const int k = index(j);
          const float t = float(j - a) / (i - a);
          const float mix = spans[k] ? float(spans[k]) / (spans[k] + i - a) : 1;
          auto blend = [&](float u, float v, float old) {
            return channel(old + mix * (u + t * (v - u) - old));
          };
          auto old = patch[k];
          patch[k] = {
              blend(start.r, end.r, old.r), blend(start.g, end.g, old.g),
              blend(start.b, end.b, old.b), blend(start.a, end.a, old.a)};
          spans[k] = i - a;
        }
      }
    }
  }
  // A selection spanning the whole image may have no known neighbour
  // in either direction. In that case leave the original intact.
  for (int i = 0; i < w * h; i++)
    if (mask[i] && !spans[i]) patch[i] = r.at(left + i % w, top + i / w);
}

void stroke(Raster image, const float* d, int count) {
  const bool filled = d[0] >= 32;
  const int mode = int(d[0]) & 31;
  const bool warp = mode <= 4 || mode == 18 || mode == 19;
  // Axis scaling uses the angle between the eyes, encoded in 1/10000 radians.
  const float angle = mode == 18 ? (d[3] - 32768) / 10000.f : 0;
  const float cs = std::cos(angle), sn = std::sin(angle);
  const float amount = unit(d[1]),
              radius = std::max(1.f, d[2] * std::min(image.w, image.h));
  const int color = int(d[3]);
  const RGB ink{float((color >> 16) & 255), float((color >> 8) & 255),
                float(color & 255)};
  auto px = [&](int n) { return d[7 + 2 * n] * image.w - .5f; };
  auto py = [&](int n) { return d[8 + 2 * n] * image.h - .5f; };
  float x0 = px(0), y0 = py(0), x1 = x0, y1 = y0;
  for (int i = 1; i < count; i++) {
    x0 = std::min(x0, px(i));
    y0 = std::min(y0, py(i));
    x1 = std::max(x1, px(i));
    y1 = std::max(y1, py(i));
  }
  int left = std::max(0, int(x0 - radius) - 2),
      top = std::max(0, int(y0 - radius) - 2);
  int w = std::min(image.w, int(x1 + radius) + 3) - left,
      h = std::min(image.h, int(y1 + radius) + 3) - top;
  if (w <= 0 || h <= 0) return;
  std::vector<Color> patch(w * h);
  std::vector<Byte> mask(w * h);
  // Accumulate a union mask. A slow stroke must not have a stronger effect
  // than a fast one. Warp paths keep the displacement from the closest segment.
  if (filled) {
    // Even-odd scan conversion. Each sub-row contributes horizontal pixel
    // coverage, so lips and freehand selections retain smooth diagonal edges.
    std::vector<float> hits;
    hits.reserve(count);
    for (int y = top; y < top + h; y++) {
      for (float offset : {-.375f, -.125f, .125f, .375f}) {
        float line = y + offset;
        hits.clear();
        for (int a = count - 1, b = 0; b < count; a = b++) {
          if ((py(a) > line) == (py(b) > line)) continue;
          hits.push_back(px(a) +
                         (line - py(a)) * (px(b) - px(a)) / (py(b) - py(a)));
        }
        std::sort(hits.begin(), hits.end());
        for (size_t i = 1; i < hits.size(); i += 2) {
          float l = hits[i - 1] + .5f, r = hits[i] + .5f;
          for (int x = std::max(left, int(std::floor(l)));
               x < left + w && x < r; x++) {
            float coverage = std::min(r, x + 1.f) - std::max(l, float(x));
            auto& cell = mask[(y - top) * w + x - left];
            cell = channel(cell + 63.75f * unit(coverage));
          }
        }
      }
    }
  } else
    for (int i = 0; i < count; i++) {
      const int prev = std::max(i - 1, 0);
      float a = px(prev), b = py(prev), dx = px(i) - a, dy = py(i) - b;
      if (mode == 0 && i == 0) continue;
      const float denom = std::max(.001f, dx * dx + dy * dy);
      int firstX = std::max(left, int(std::min(px(i), a) - radius));
      int firstY = std::max(top, int(std::min(py(i), b) - radius));
      int lastX = std::min(left + w - 1, int(std::max(px(i), a) + radius));
      int lastY = std::min(top + h - 1, int(std::max(py(i), b) + radius));
      for (int y = firstY; y <= lastY; y++)
        for (int x = firstX; x <= lastX; x++) {
          float t = unit(((x - a) * dx + (y - b) * dy) / denom);
          float u = x - a - t * dx, v = y - b - t * dy;
          const float dist = (u * u + v * v) / (radius * radius);
          if (dist >= 1) continue;
          int k = (y - top) * w + x - left;
          Byte strength = channel(255 * (1 - dist));
          if (strength <= mask[k]) continue;
          mask[k] = strength;
          if (!warp) continue;
          const float force = sq(1 - dist) * amount;
          float sx = x, sy = y;
          if (mode == 0) {
            const float len = std::max(.01f, std::sqrt(denom));
            const float distance =
                std::min(radius * .68f, len + radius * .24f) * force;
            sx -= dx / len * distance;
            sy -= dy / len * distance;
          } else if (mode == 18) {
            float tx = (u*cs+v*sn) * std::clamp(d[4], -.8f, .8f);
            float ty = (v*cs-u*sn) * std::clamp(d[5], -.8f, .8f);
            sx -= force * (cs*tx-sn*ty);
            sy -= force * (sn*tx+cs*ty);
          } else if (mode == 19) {
            sx -= force * radius * std::clamp(d[4], -.5f, .5f);
            sy -= force * radius * std::clamp(d[5], -.5f, .5f);
          } else if (mode == 3) {
            sx += force * u * .65f;
          } else if (mode == 4) {
            sy -= force * v * .65f;
          } else {
            float scale = force * (mode == 1 ? .7f : -.65f);
            sx += u * scale;
            sy += v * scale;
          }
          patch[k] = image.sample(sx, sy);
        }
    }
  if (mode == 6) repair(image, left, top, w, h, mask, patch);
  if (!warp && mode != 6) {
    const int step = std::max(1, int(std::min(image.w, image.h) * .0028f));
    int block = std::max(2, int(radius * .38f));
    for (int j = 0; j < h; j++)
      for (int i = 0; i < w; i++) {
        int k = j * w + i;
        if (!mask[k]) continue;
        int x = left + i, y = top + j;
        auto c = image.at(x, y);
        RGB v{float(c.r), float(c.g), float(c.b)};
        if (mode == 7) {
          patch[k] = image.sample(x + d[4] * image.w, y + d[5] * image.h);
          continue;
        }
        if (mode == 5 || mode == 11 || mode == 13) {
          auto mean =
              image.average(x, y, mode == 11 ? step * 3 : step, mode == 5);
          for (int q = 0; q < 3; q++)
            v[q] += (mean[q] - v[q]) * (mode == 13 ? -1.1f : 1.f);
        } else if (mode == 20) {
          const auto mean = image.average(x,y,step*3,false);
          float lift = 54*smooth((luma(c)-110)/140);
          for(int q=0;q<3;q++) v[q] = v[q]*.74f+mean[q]*.26f-lift;
        } else if (mode == 21) {
          const float light = luma(c);
          const float weight = .12f+.88f*smooth((220-light)/130);
          for(int q=0;q<3;q++) v[q] += weight * (ink[q]*(.28f+light/300)+light*.38f-v[q]);
        } else if (mode == 22) {
          const float edge = std::abs(luma(image.at(x+step,y))-luma(image.at(x-step,y)))+
                             std::abs(luma(image.at(x,y+step))-luma(image.at(x,y-step)));
          for(auto& u:v) u = std::round(u/32)*32*(1-.72f*smooth((edge-22)/64));
        } else if (mode == 12) {
          Color s = image.at(x / block * block + block / 2,
                             y / block * block + block / 2);
          v = {float(s.r), float(s.g), float(s.b)};
        } else if (mode == 14 || mode == 15) {
          for (int q = 0; q < 3; q++)
            v[q] = mode == 14 ? ink[q]
                              : ink[q] + .75f * (luma(c) - (.2126f * ink[0] +
                                                            .7152f * ink[1] +
                                                            .0722f * ink[2]));
        } else {
          for (auto& u : v) {
            if (mode == 8) u += (255 - u) * .42f;
            if (mode == 9) u *= .54f;
            if (mode == 10) u = .22f * u + .78f * luma(c) + 33;
          }
        }
        patch[k] = {channel(v[0]), channel(v[1]), channel(v[2]), c.a};
      }
  }
  for (int j = 0; j < h; j++)
    for (int i = 0; i < w; i++) {
      int k = j * w + i;
      if (!mask[k]) continue;
      Color &c = image.p[(top + j) * image.w + left + i], s = patch[k];
      if (warp) {
        c = s;
        continue;
      }
      float alpha =
          amount *
          (filled ? mask[k] / 255.f
                  : smooth(mask[k] / (mode == 6 || mode == 12 || mode == 14
                                          ? 32.f
                                          : 210.f)));
      auto mix = [&](float orig, float effect) {
        return channel(orig + alpha * (effect - orig));
      };
      c = {mix(c.r, s.r), mix(c.g, s.g), mix(c.b, s.b), mix(c.a, s.a)};
    }
}
}  // namespace

// 40 global settings, then [tool, amount, radius, rgb, dx, dy, n, n*(x,y)].
// Add 32 to a non-warp brush to fill a closed selection.
extern "C" __attribute__((visibility("default"))) int32_t
vn_process(uint8_t* pixels, int32_t width, int32_t height, const float* data,
           int32_t length) {
  if (!pixels || !data || length < 40 || width <= 0 || height <= 0 ||
      width > 4096 || height > 4096)
    return 1;
  for (int i = 0; i < length; i++)
    if (!std::isfinite(data[i])) return 1;
  Raster r{reinterpret_cast<Color*>(pixels), width, height};
  try {
    for (int i = 40; i < length;) {
      const float* d = data + i;
      if (length - i < 9 || d[0] < 0 || d[0] != std::floor(d[0]) ||
          (d[0] > 15 && !(d[0] >= 18 && d[0] <= 22) &&
           !(d[6] >= 3 && ((d[0] >= 37 && d[0] <= 47) ||
                           (d[0] >= 52 && d[0] <= 54)))) || d[2] <= 0 ||
          d[2] > 4 || d[3] < 0 || d[3] > 16777215 || d[6] < 1 ||
          d[6] > (length - i - 7) / 2)
        return 1;
      int n = int(d[6]);
      for (int j = 0; j < 2 * n; j++)
        if (std::abs(d[7 + j]) > 4) return 1;
      stroke(r, d, n);
      i += 7 + 2 * n;
    }
    adjust(r, data);
    return 0;
  } catch (...) {
    return 2;
  }
}
