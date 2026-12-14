#include "../src/ember_kernel.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

int main(void) {
    float a[28 * 4], b[28 * 4];
    assert(nemsis_sample_embers(a, 112, 28, 1280.0, 720.0, 2.0, 0.45) == 112);
    assert(nemsis_sample_embers(b, 112, 28, 1280.0, 720.0, 2.0, 0.45) == 112);
    for (int i = 0; i < 112; ++i) assert(isfinite(a[i]) && a[i] == b[i]);
    for (int i = 0; i < 28; ++i) {
        assert(a[i * 4 + 2] >= 0.0f && a[i * 4 + 2] <= 0.271f);
        assert(a[i * 4 + 3] >= 0.899f && a[i * 4 + 3] <= 1.801f);
    }
    assert(nemsis_sample_embers(NULL, 112, 28, 1, 1, 0, 1) == 0);
    assert(nemsis_sample_embers(a, 111, 28, 1, 1, 0, 1) == 0);
    assert(nemsis_sample_embers(a, 112, 257, 1, 1, 0, 1) == 0);
    assert(nemsis_sample_embers(a, 112, 28, NAN, 1, 0, 1) == 0);
    puts("Campaign ember C kernel checks passed.");
    return 0;
}
