#include "ember_kernel.h"
#include <math.h>

int nemsis_sample_embers(float *out, int capacity, int count,
                         double width, double height, double phase, double power) {
    if (!out || capacity < 0 || count < 0 || count > 256 || capacity / 4 < count ||
        !isfinite(width) || !isfinite(height) || !isfinite(phase) || !isfinite(power) ||
        width < 0.0 || height < 0.0 || power < 0.0 || power > 1.0) return 0;
    const double base = width < height ? width : height;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = fmod((double)(i * 157 + 31), 991.0) / 991.0;
        double progress = fmod((double)i * 0.193 + phase * (0.025 + (double)(i % 5) * 0.006), 1.0);
        if (progress < 0.0) progress += 1.0;
        out[4 * i] = (float)(width * (0.04 + seed * 0.92) + sin(phase * 0.75 + i) * base * 0.009);
        out[4 * i + 1] = (float)(height * (0.97 - progress * 0.9));
        out[4 * i + 2] = (float)(sin(progress * pi) * power * 0.60);
        out[4 * i + 3] = (float)(0.9 + (double)(i % 3) * 0.45);
    }
    return count * 4;
}
