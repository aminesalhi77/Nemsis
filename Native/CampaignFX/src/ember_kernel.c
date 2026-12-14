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

int nemsis_sample_ring(float *out, int capacity, int count,
                       double width, double height, double phase, double power, int boss) {
    if (!out || capacity < 0 || count <= 0 || count > 256 || capacity / 4 < count ||
        !isfinite(width) || !isfinite(height) || !isfinite(phase) || !isfinite(power) ||
        width < 0.0 || height < 0.0 || power < 0.0 || power > 1.0 || (boss != 0 && boss != 1)) return 0;
    const double tau = 6.28318530717958647692;
    const double radius = (width < height ? width : height) * 0.36;
    for (int i = 0; i < count; ++i) {
        const double angle = (double)i * tau / count + phase * (boss ? 0.27 : 0.18);
        const double offset = radius + 3.0 + sin(phase * 1.3 + i) * 2.0;
        out[4 * i] = (float)(width * 0.5 + cos(angle) * offset);
        out[4 * i + 1] = (float)(height * 0.5 + sin(angle) * offset);
        out[4 * i + 2] = (float)(power * (0.30 + 0.25 * sin(phase * 1.8 + i)));
        out[4 * i + 3] = boss ? 1.2f : 0.9f;
    }
    return count * 4;
}

int nemsis_sample_boss_burst(float *out, int capacity, int count,
                             double radius, double progress, double power) {
    if (!out || capacity < 0 || count <= 0 || count > 256 || capacity / 4 < count ||
        !isfinite(radius) || !isfinite(progress) || !isfinite(power) ||
        radius < 0.0 || radius > 4096.0 || progress < 0.0 || progress > 1.0 ||
        power < 0.0 || power > 1.0) return 0;
    const double tau = 6.28318530717958647692;
    const double fade = sin(progress * 3.14159265358979323846) * power;
    for (int i = 0; i < count; ++i) {
        const double angle = (double)i * tau / count + (double)(i % 3) * 0.11;
        const double travel = radius * (0.20 + 0.80 * progress) * (0.68 + (double)(i % 5) * 0.08);
        out[4 * i] = (float)(cos(angle) * travel);
        out[4 * i + 1] = (float)(sin(angle) * travel * 0.55 - radius * progress * 0.38);
        out[4 * i + 2] = (float)(fade * (0.45 + (double)(i % 4) * 0.12));
        out[4 * i + 3] = (float)(1.2 + (double)(i % 3) * 0.5);
    }
    return count * 4;
}

int nemsis_sample_fire_plumes(float *out, int capacity, int count,
                              double width, double height, double phase, double strength) {
    if (!out || capacity < 0 || count <= 0 || count > 96 || capacity / 5 < count ||
        !isfinite(width) || !isfinite(height) || !isfinite(phase) || !isfinite(strength) ||
        width <= 0.0 || height <= 0.0 || width > 16384.0 || height > 16384.0 ||
        strength < 0.0 || strength > 1.0) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double lane = ((double)i + 0.5) / (double)count;
        double life = fmod((double)i * 0.371 + phase * (0.20 + (double)(i % 5) * 0.017), 1.0);
        if (life < 0.0) life += 1.0;
        const double opacity = sin(life * pi) * strength * (0.45 + (double)(i % 4) * 0.10);
        const double plume_w = width * (0.16 + (double)(i % 4) * 0.018);
        const double plume_h = height * (0.56 + (double)(i % 5) * 0.045);
        out[5 * i] = (float)(width * lane + sin(phase * 0.9 + (double)i * 1.7) * width * 0.014 - plume_w * 0.5);
        out[5 * i + 1] = (float)(height * (0.83 - life * 0.27) - plume_h * 0.5);
        out[5 * i + 2] = (float)plume_w;
        out[5 * i + 3] = (float)plume_h;
        out[5 * i + 4] = (float)opacity;
    }
    return count * 5;
}

int nemsis_sample_impact_fragments(float *out, int capacity, int count,
                                   double radius, double progress, double power) {
    if (!out || capacity < 0 || count <= 0 || count > 128 || capacity / 4 < count ||
        !isfinite(radius) || !isfinite(progress) || !isfinite(power) ||
        radius < 0.0 || radius > 4096.0 || progress < 0.0 || progress > 1.0 ||
        power < 0.0 || power > 1.0) return 0;
    const double tau = 6.28318530717958647692;
    const double travel = 1.0 - (1.0 - progress) * (1.0 - progress);
    const double fade = pow(1.0 - progress, 1.8) * power;
    for (int i = 0; i < count; ++i) {
        const double angle = tau * i / count + 0.18 * sin(i * 9.0);
        const double distance = radius * (20.0 + (85.0 + (i % 4) * 15.0) * travel) / 110.0;
        out[4 * i] = (float)(cos(angle) * distance);
        out[4 * i + 1] = (float)(sin(angle) * distance + radius * (30.0 / 110.0) * progress * progress);
        out[4 * i + 2] = (float)(radius * (7.0 + (i % 3) * 5.0) * (1.0 - progress * 0.6) / 110.0);
        out[4 * i + 3] = (float)fade;
    }
    return count * 4;
}

int nemsis_sample_projectile_trail(float *out, int capacity, int count,
                                   double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    for (int i = 0; i < count; ++i) {
        const double age = (double)i / (double)(count - 1);
        const double u = progress - age * 0.30;
        const double x = u < 0.0 ? 0.0 : u;
        double y;
        if (style == 0) y = sin(x * 15.0) * 0.025 + sin(x * 31.0) * 0.009;
        else if (style == 1) y = sin(x * 13.0) * 0.055;
        else if (style == 2) y = sin(x * 37.0) * sin(x * 91.0) * 0.032;
        else if (style == 3) y = sin(x * 18.0) * 0.014;
        else if (style == 4) y = -sin(x * 3.141592653589793) * 0.050;
        else if (style == 5) y = sin(x * 10.0) * 0.035;
        else if (style == 6) y = sin(x * 17.0) * 0.045;
        else if (style == 7) y = sin(x * 28.0) * 0.006;
        else if (style == 8) y = sin(x * 12.0) * sin(x * 5.0) * 0.025;
        else y = sin(x * 9.0) * 0.035 - sin(x * 3.141592653589793) * 0.025;
        out[4 * i] = (float)x;
        out[4 * i + 1] = (float)y;
        out[4 * i + 2] = (float)(u < 0.0 ? 0.0 : (1.0 - age) * (1.0 - age));
        out[4 * i + 3] = (float)(1.0 - age * 0.75);
    }
    return count * 4;
}

int nemsis_sample_status_motes(float *out, int capacity, int count,
                               double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 8) return 0;
    const double pi = 3.14159265358979323846;
    const double fade = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        double angle = 2.0 * pi * i / count;
        double x, y;
        if (style == 0) {
            double phase = angle + progress * 5.0;
            x = cos(phase) * (0.34 + 0.10 * sin(i * 3.0));
            y = 0.8 - progress * 1.6 + sin(phase) * 0.17;
        } else if (style == 1) {
            angle += progress * 1.4;
            double r = 1.0 - 0.42 * progress;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.75;
        } else if (style == 2) {
            double r = 0.55 + 0.85 * (1.0 - (1.0 - progress) * (1.0 - progress));
            x = cos(angle) * r;
            y = sin(angle) * r * 0.75 + 0.32 * progress * progress;
        } else if (style == 3) {
            x = ((double)(i % 4) - 1.5) * 0.25 + sin(progress * 8.0 + i) * 0.04;
            y = 0.75 - progress * (1.4 + (i % 3) * 0.12);
        } else if (style == 4) {
            angle -= progress * 2.5;
            x = cos(angle) * 0.68;
            y = sin(angle) * 0.48;
        } else if (style == 5) {
            double life = fmod(progress + i * 0.137, 1.0);
            x = sin(angle + progress * 3.0) * (0.3 + (i % 3) * 0.1);
            y = 0.65 - life * 1.3;
        } else if (style == 6) {
            double life = fmod(progress * 1.3 + i * 0.137, 1.0);
            x = sin(angle * 1.7 + progress * 5.0) * (0.25 + (i % 3) * 0.09);
            y = 0.7 - life * 1.4;
        } else if (style == 7) {
            double r = 0.45 + 0.38 * progress;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.85;
        } else {
            angle += progress * 6.0;
            x = cos(angle) * 0.65;
            y = -0.7 + sin(angle) * 0.18;
        }
        out[4 * i] = (float)x;
        out[4 * i + 1] = (float)y;
        const double life_fade = style == 5 ? sin(pi * fmod(progress + i * 0.137, 1.0)) :
                                 style == 6 ? sin(pi * fmod(progress * 1.3 + i * 0.137, 1.0)) : 1.0;
        out[4 * i + 2] = (float)((fade < 0.0 ? 0.0 : fade) * life_fade);
        out[4 * i + 3] = (float)(0.7 + (i % 3) * 0.2);
    }
    return count * 4;
}

/* Secondary combat-state accents; never changes combat state or defeat. */
int nemsis_sample_status_details(float *out, int capacity, int count,
                                 double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 8) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 0.85 + seed * 0.9, 1.0);
        const double angle = seed * 2.0 * pi;
        double x, y;
        switch (style) {
        case 0: x = cos(angle + progress * 2.0) * 0.46; y = 0.65 - life * 1.3; break;
        case 1: x = cos(angle + progress * 1.4) * (1.0 - life * 0.25);
                y = sin(angle + progress * 1.4) * (0.8 - life * 0.2); break;
        case 2: x = cos(angle) * (0.5 + life * 0.8);
                y = sin(angle) * (0.5 + life * 0.8) * 0.75 + life * life * 0.2; break;
        case 3: x = (seed - 0.5) * 0.9; y = 0.6 - life * 1.25; break;
        case 4: x = cos(angle - progress * 2.5) * 0.8;
                y = sin(angle - progress * 2.5) * 0.56; break;
        case 5: x = sin(angle + progress * 2.0) * 0.42;
                y = 0.62 - life * 1.05; break;
        case 6: x = sin(angle * 1.6 + progress * 4.0) * 0.42;
                y = 0.68 - life * 1.25; break;
        case 7: x = cos(angle) * (0.35 + life * 0.45);
                y = sin(angle) * (0.35 + life * 0.45) * 0.85; break;
        default: x = cos(angle + progress * 4.0) * 0.7;
                 y = -0.7 + sin(angle + progress * 4.0) * 0.2; break;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(sin(pi * progress) * sin(pi * life));
        out[4*i+3] = (float)(0.7 + 0.12 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_melee_path(float *out, int capacity, int count,
                             double progress, int style, int stroke) {
    if (!out || capacity < 0 || count < 2 || count > 128 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 ||
        style < 0 || style > 9 || stroke < 0 || stroke > 2) return 0;
    double start = style == 2 ? stroke * 0.13 : 0.0;
    double phase = (progress - start) / (1.0 - start);
    if (phase < 0.0) phase = 0.0;
    if (phase > 1.0) phase = 1.0;
    double tip = phase * 3.2;
    if (tip > 1.0) tip = 1.0;
    double fade = (1.0 - phase) * (1.0 - phase);
    for (int i = 0; i < count; ++i) {
        double u = (double)i / (count - 1);
        double x, y;
        if (style == 0) {
            x = (u - 0.5) * 1.25 + (stroke - 1) * 0.18;
            y = (u - 0.5) * 0.95 + (stroke - 1) * 0.20 - sin(u * 3.141592653589793) * 0.12;
        } else if (style == 1) {
            double angle = -1.45 + u * 2.9;
            x = cos(angle) * 0.75 - 0.25 + stroke * 0.035;
            y = sin(angle) * 0.75;
        } else if (style == 2) {
            x = (u - 0.5) * 1.3;
            y = (u - 0.5) * (stroke == 1 ? -1.1 : 1.1);
        } else if (style == 3) {
            x = (u - 0.5) * 1.6;
            y = (stroke - 1) * 0.12 * (1.0 - u) + sin(u * 3.141592653589793) * 0.04;
        } else if (style == 4) {
            x = (stroke - 1) * 0.13 + sin(u * 3.141592653589793) * 0.16;
            y = (u - 0.5) * 1.3;
        } else if (style == 5) {
            double angle = u * 2.0 * 3.141592653589793;
            double r = 0.32 + 0.12 * stroke + 0.25 * phase;
            x = cos(angle) * r;
            y = 0.40 + sin(angle) * r * 0.28;
        } else if (style == 6) {
            double angle = -1.1 + u * 2.2;
            double r = 0.42 + stroke * 0.09;
            x = cos(angle) * r - 0.2;
            y = sin(angle) * r;
        } else if (style == 7) {
            x = (u - 0.5) * 1.1;
            y = (stroke - 1) * 0.14 + sin(u * 3.141592653589793) * 0.09;
        } else if (style == 8) {
            double angle = u * 2.0 * 3.141592653589793 + phase * 1.4;
            double r = 0.42 + stroke * 0.1;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.6;
        } else {
            x = (stroke - 1) * 0.13 + sin(u * 3.141592653589793) * 0.08;
            y = -0.9 + 1.4 * u;
        }
        double visible = (phase > 0.0 && u <= tip) ? fade : 0.0;
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)visible;
        out[4*i+3] = (float)(0.3 + 0.7 * sin(u * 3.141592653589793));
    }
    return count * 4;
}

int nemsis_sample_reward_motes(float *out, int capacity, int count,
                               double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double offset = (double)i / (double)(count - 1);
        double t = (progress - offset * 0.25) / 0.75;
        if (t < 0.0) t = 0.0;
        if (t > 1.0) t = 1.0;
        double x, y;
        if (style == 0) {
            const double angle = i * 2.399963229728653;
            const double scatter = sin(pi * t) * (0.35 + (i % 4) * 0.06);
            x = cos(angle) * scatter + 0.85 * t * t;
            y = sin(angle) * scatter - 0.75 * t * t;
        } else if (style == 1) {
            const double strand = i % 2 ? -1.0 : 1.0;
            const double phase = offset * 4.0 * pi + progress * 4.0;
            x = strand * 0.27 * sin(phase) * sin(pi * t);
            y = 0.65 - 1.30 * offset - 0.32 * t;
        } else if (style == 2) {
            const double angle = i * 2.399963229728653 + progress * 2.5;
            const double r = (0.12 + 0.55 * sin(pi * t)) * (0.6 + (i % 3) * 0.2);
            x = cos(angle) * r;
            y = sin(angle) * r * 0.65 - 0.50 * t;
        } else if (style == 3) {
            x = (offset - 0.5) * 0.9 + sin(i * 2.0 + t * 4.0) * 0.04;
            y = 0.65 - t * 1.3;
        } else if (style == 4) {
            const double angle = offset * 2.0 * pi;
            x = cos(angle) * (0.12 + 0.65 * t);
            y = sin(angle) * (0.12 + 0.65 * t) * 0.8;
        } else if (style == 5) {
            const double angle = offset * 2.0 * pi + progress * 1.4;
            x = cos(angle) * (0.18 + 0.36 * t);
            y = sin(angle) * (0.18 + 0.36 * t) * 0.8;
        } else if (style == 6) {
            const double angle = offset * 2.0 * pi;
            x = cos(angle) * (0.14 + 0.72 * t);
            y = sin(angle) * (0.14 + 0.72 * t) * 0.65 - 0.15 * t;
        } else if (style == 7) {
            const double angle = offset * 4.0 * pi + progress * 4.0;
            x = cos(angle) * (0.58 - 0.22 * t);
            y = 0.55 - 1.1 * t + sin(angle) * 0.12;
        } else if (style == 8) {
            const double angle = i * 2.399963229728653;
            x = cos(angle) * (0.2 + 0.65 * sin(pi * t));
            y = sin(angle) * (0.2 + 0.65 * sin(pi * t)) * 0.65 + 0.38 * t * t;
        } else {
            const double side = i % 2 ? 1.0 : -1.0;
            x = side * (0.20 + 0.55 * t) + sin(progress * 5.0 + i) * 0.035;
            y = (offset - 0.5) * 0.95 - 0.20 * t;
        }
        out[4*i] = (float)x;
        out[4*i+1] = (float)y;
        out[4*i+2] = (float)sin(pi * t);
        out[4*i+3] = (float)(0.75 + 0.15 * (i % 3));
    }
    return count * 4;
}

/* Secondary reward accents: normalized x, y, opacity, size; visual only. */
int nemsis_sample_reward_details(float *out, int capacity, int count,
                                 double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 0.82 + seed * 0.91, 1.0);
        const double angle = seed * 2.0 * pi;
        const double side = i % 2 ? 1.0 : -1.0;
        double x, y;
        switch (style) {
        case 0: x = cos(angle) * 0.35 * (1.0 - life) + 0.7 * life * life;
                y = sin(angle) * 0.35 * (1.0 - life) - 0.6 * life * life; break;
        case 1: x = side * 0.25 * sin(angle * 2.0 + progress * 4.0);
                y = 0.48 - seed * 0.96 - life * 0.15; break;
        case 2: x = cos(angle + progress * 2.0) * (0.25 + 0.35 * life);
                y = sin(angle + progress * 2.0) * (0.25 + 0.35 * life) * 0.6 - life * 0.25; break;
        case 3: x = (seed - 0.5) * 0.90; y = 0.55 - life * 1.12; break;
        case 4: x = side * (0.25 + life * 0.46); y = (seed - 0.5) * 0.85; break;
        case 5: x = cos(angle + progress) * (0.22 + life * 0.3);
                y = sin(angle + progress) * (0.22 + life * 0.3); break;
        case 6: x = cos(angle) * (0.18 + life * 0.65);
                y = sin(angle) * (0.18 + life * 0.65) * 0.75; break;
        case 7: x = cos(angle * 2.0 + progress * 3.0) * (0.52 - 0.15 * life);
                y = 0.50 - life * 1.0; break;
        case 8: x = (seed - 0.5) * 1.1 + sin(progress * 4.0 + i) * 0.04;
                y = -0.55 + life * 1.05; break;
        default: x = side * (0.4 + 0.28 * life);
                 y = (seed - 0.5) * 0.86 - 0.15 * life; break;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(sin(pi * progress) * sin(pi * life));
        out[4*i+3] = (float)(0.7 + 0.12 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_building_motes(float *out, int capacity, int count,
                                 double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double fade = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (double)(count - 1);
        const double life = fmod(progress * 1.15 + seed * 0.85, 1.0);
        double x, y;
        if (style == 0) {
            x = ((i % 2) ? 0.58 : -0.58) + sin(progress * 5.0 + i) * 0.04;
            y = 0.7 - life * 1.4;
        } else if (style == 1) {
            double angle = seed * 4.0 * pi + progress * 4.0;
            x = cos(angle) * (0.60 - 0.15 * life);
            y = 0.7 - life * 1.4 + sin(angle) * 0.12;
        } else if (style == 2) {
            double angle = i * 2.399963229728653;
            double reach = 0.1 + life * (0.35 + 0.08 * (i % 4));
            x = cos(angle) * reach;
            y = sin(angle) * reach + 0.25 * life * life;
        } else if (style == 3) {
            x = sin(seed * 2.0 * pi + progress * 2.0) * 0.18 * life;
            y = -0.55 - life * 0.55;
        } else if (style == 4) {
            x = (seed - 0.5) * 0.75 + sin(progress * 7.0 + i) * 0.04;
            y = 0.30 - life * 0.8 + 0.25 * life * life;
        } else if (style == 5) {
            double angle = seed * 2.0 * pi + progress * 1.2;
            x = cos(angle) * 0.75 * (1.0 - life);
            y = sin(angle) * 0.55 * (1.0 - life);
        } else if (style == 6) {
            double angle = seed * 2.0 * pi + progress * 1.5;
            x = cos(angle) * (0.62 + 0.06 * sin(progress * 9.0));
            y = sin(angle) * 0.55;
        } else if (style == 7) {
            double angle = seed * 2.0 * pi + progress * 2.6;
            x = cos(angle) * (0.55 + 0.1 * sin(progress * 4.0));
            y = sin(angle) * 0.38 - life * 0.18;
        } else if (style == 8) {
            double angle = seed * 2.0 * pi + progress * 1.5;
            x = cos(angle) * 0.32 * (0.5 + life);
            y = -0.55 - life * 0.35 + sin(angle) * 0.1;
        } else {
            x = -0.45 + life * 1.2;
            y = 0.48 + sin(progress * 6.0 + i) * 0.04 - 0.12 * life;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(fade * sin(pi * life));
        out[4*i+3] = (float)(0.75 + 0.15 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_breeding_motes(float *out, int capacity, int count,
                                 double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double envelope = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (double)(count - 1);
        const double life = fmod(progress * 1.1 + seed * 0.9, 1.0);
        const double side = (i % 2) ? 1.0 : -1.0;
        double x, y;
        if (style == 0) {
            x = side * (1.0 - life) * 0.9;
            y = -0.20 * sin(pi * life) + (seed - 0.5) * 0.18;
        } else if (style == 1) {
            double angle = seed * 4.0 * pi + progress * 4.5 + (i % 2) * pi;
            double r = 0.58 - 0.30 * life;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.6 + 0.45 - life * 0.9;
        } else if (style == 2) {
            double angle = seed * 2.0 * pi + progress * 1.5;
            double r = 0.35 + 0.38 * life;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.8;
        } else if (style == 3) {
            x = ((i % 6) - 2.5) * 0.19 + sin(progress * 4.0 + i) * 0.025;
            y = 0.65 - life * 1.2;
        } else if (style == 4) {
            double angle = seed * 2.0 * pi + progress * 3.0;
            x = cos(angle) * 0.68;
            y = sin(angle) * 0.45;
        } else if (style == 5) {
            double angle = seed * 2.0 * pi + progress * 0.8;
            double r = 0.18 + progress * 0.7;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.65 + progress * progress * 0.18;
        } else if (style == 6) {
            double angle = seed * 2.0 * pi + progress * 2.0;
            double r = 0.7 - 0.4 * life;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.6 + 0.35 - 0.7 * life;
        } else if (style == 7) {
            double angle = seed * 2.0 * pi;
            double r = 0.15 + 0.7 * progress;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.8 + progress * progress * 0.25;
        } else if (style == 8) {
            double angle = seed * 4.0 * pi + progress * 3.0;
            x = cos(angle) * (0.38 + 0.1 * sin(progress * pi));
            y = 0.55 - life * 1.1 + sin(angle) * 0.1;
        } else {
            double angle = seed * 2.0 * pi + progress * 1.1;
            double r = 0.27 + 0.38 * progress;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.55 - progress * 0.28;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(envelope * (style == 4 || style == 5 || style == 7 ? 1.0 : sin(pi * life)));
        out[4*i+3] = (float)(0.75 + 0.15 * (i % 3));
    }
    return count * 4;
}

/* Independent secondary accents for the ten visual-only breeding studies. */
int nemsis_sample_breeding_details(float *out, int capacity, int count,
                                   double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 0.9 + seed * 0.85, 1.0);
        const double side = i % 2 ? 1.0 : -1.0;
        const double angle = seed * 2.0 * pi;
        double x, y;
        switch (style) {
        case 0: /* two converging streams */
            x = side * (0.98 - 0.85 * life);
            y = -0.12 * sin(pi * life) + (seed - 0.5) * 0.24; break;
        case 1: /* counter-rotating helices */
            x = side * 0.32 * sin(angle * 2.0 + progress * 5.0);
            y = 0.48 - 0.96 * seed; break;
        case 2: /* slowly expanding incubation bubbles */
            x = cos(angle + progress) * (0.35 + 0.16 * life);
            y = sin(angle + progress) * (0.45 + 0.12 * life); break;
        case 3: /* activation sparks lift from the base */
            x = (seed - 0.5) * 0.72;
            y = 0.60 - life * 1.12; break;
        case 4: /* progress ticks orbit */
            x = cos(angle + progress * 2.0) * 0.72;
            y = sin(angle + progress * 2.0) * 0.54; break;
        case 5: /* cancellation drifts out and down */
            x = cos(angle) * (0.15 + life * 0.68);
            y = sin(angle) * (0.15 + life * 0.46) + life * life * 0.25; break;
        case 6: /* arrival light gathers from above */
            x = side * (0.56 - 0.38 * life);
            y = -0.75 + life * 0.60; break;
        case 7: /* hatch fragments open to either side */
            x = side * (0.18 + life * 0.58);
            y = (seed - 0.5) * 0.42 + life * life * 0.22; break;
        case 8: /* neutral reveal glints rise in a loose spiral */
            x = cos(angle + progress * 2.5) * (0.30 + 0.20 * life);
            y = 0.38 - life * 0.9; break;
        default: /* completion sweeps up and outward */
            x = side * (0.22 + life * 0.47);
            y = 0.32 - life * 0.8 + 0.05 * sin(angle); break;
        }
        out[4*i] = (float)x;
        out[4*i+1] = (float)y;
        out[4*i+2] = (float)(sin(pi * progress) * sin(pi * life));
        out[4*i+3] = (float)(0.65 + 0.12 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_ui_motes(float *out, int capacity, int count,
                           double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double envelope = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / count;
        const double angle = seed * 2.0 * pi;
        double x, y;
        if (style == 0) {
            double a = angle + progress * 1.8;
            x = cos(a) * 0.9;
            y = sin(a) * 0.32;
        } else if (style == 1) {
            double radius = 1.0 - 0.65 * progress;
            x = cos(angle) * radius;
            y = sin(angle) * radius * 0.48;
        } else if (style == 2) {
            double radius = 0.2 + 0.85 * (1.0 - (1.0 - progress) * (1.0 - progress));
            x = cos(angle) * radius;
            y = sin(angle) * radius * 0.65 - 0.15 * progress * progress;
        } else if (style == 3) {
            x = (seed - 0.5) * 1.5 + (progress - 0.5) * 0.18;
            y = 0.45 + sin(seed * 3.141592653589793) * 0.04;
        } else if (style == 4) {
            double radius = 1.0 - progress * 0.45;
            x = cos(angle) * radius * 0.85;
            y = sin(angle) * radius * 0.65 - (1.0 - progress) * 0.2;
        } else if (style == 5) {
            double radius = 0.55 + progress * 0.45;
            x = cos(angle) * radius * 0.85;
            y = sin(angle) * radius * 0.65 + progress * progress * 0.2;
        } else if (style == 6) {
            x = cos(angle) * 0.55 + sin(progress * 24.0) * 0.08 * (1.0 - progress);
            y = sin(angle) * 0.32;
        } else if (style == 7) {
            x = (seed - 0.5) * 1.2;
            y = 0.35 - progress * 0.4 + sin(angle) * 0.05;
        } else if (style == 8) {
            double r = 0.55 * (1.0 - progress);
            x = cos(angle) * r;
            y = sin(angle) * r * 0.6 - progress * 0.45;
        } else {
            double r = 0.15 + progress * 0.6;
            x = cos(angle) * r;
            y = sin(angle) * r * 0.5 + progress * 0.2;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(envelope < 0.0 ? 0.0 : envelope);
        out[4*i+3] = (float)(0.7 + (i % 3) * 0.2);
    }
    return count * 4;
}

/* Additional, bounded UI interaction accents. Pure visual sampling. */
int nemsis_sample_ui_details(float *out, int capacity, int count,
                             double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 0.85 + seed * 0.88, 1.0);
        const double angle = seed * 2.0 * pi;
        const double side = (i % 2) ? 1.0 : -1.0;
        double x, y;
        switch (style) {
        case 0: x = -0.9 + life * 1.8; y = -0.37 + side * 0.04; break;
        case 1: x = side * (0.95 - life * 0.3); y = (seed - 0.5) * 0.55; break;
        case 2: x = cos(angle) * (0.20 + life * 0.55);
                y = -0.65 + sin(angle) * (0.20 + life * 0.55) * 0.7; break;
        case 3: x = -1.1 + life * 0.8; y = 0.28 + side * 0.035; break;
        case 4: x = side * (1.02 - life * 0.10); y = 0.80 - life * 1.50; break;
        case 5: x = side * (0.92 + life * 0.13); y = -0.65 + life * 1.40; break;
        case 6: x = cos(angle) * 0.65 + sin(progress * 24.0) * 0.08 * (1.0 - progress);
                y = sin(angle) * 0.52; break;
        case 7: x = 0.5 + seed * 0.9; y = -0.60 - life * 0.35; break;
        case 8: x = cos(angle) * (0.50 - life * 0.30);
                y = sin(angle) * (0.50 - life * 0.30) * 0.65 - life * 0.45; break;
        default: x = cos(angle) * (0.16 + life * 0.5);
                 y = sin(angle) * (0.16 + life * 0.5) * 0.5 + life * 0.12; break;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(sin(pi * progress) * sin(pi * life));
        out[4*i+3] = (float)(0.7 + 0.12 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_elemental_impact(float *out, int capacity, int count,
                                   double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double travel = 1.0 - (1.0 - progress) * (1.0 - progress);
    const double fade = pow(1.0 - progress, 1.7);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / count;
        const double angle = seed * 2.0 * pi + (i % 3) * 0.07;
        const double spread = 0.45 + 0.12 * (i % 5);
        double x = 0.0, y = 0.0;
        if (style == 0) {
            x = cos(angle) * spread * travel;
            y = sin(angle) * spread * travel - 0.38 * progress;
        } else if (style == 1) {
            double a = pi + pi * seed;
            x = cos(a) * spread * travel;
            y = sin(a) * spread * travel + 0.65 * progress * progress;
        } else if (style == 2) {
            x = cos(angle) * spread * travel;
            y = sin(angle) * spread * travel * 0.8;
        } else if (style == 3) {
            double jag = sin(i * 17.0 + progress * 26.0) * 0.07 * (1.0 - progress);
            x = cos(angle) * spread * travel + jag;
            y = sin(angle) * spread * travel - jag;
        } else if (style == 4) {
            double a = pi + pi * seed;
            x = cos(a) * spread * travel;
            y = sin(a) * spread * travel + 0.80 * progress * progress;
        } else if (style == 5) {
            double a = angle + progress * 2.8;
            x = cos(a) * spread * travel;
            y = sin(a) * spread * travel - 0.18 * progress;
        } else if (style == 6) {
            double r = spread * (1.0 - travel);
            double a = angle - progress * 3.2;
            x = cos(a) * r;
            y = sin(a) * r * 0.8;
        } else if (style == 7) {
            x = cos(angle) * spread * travel * 1.15;
            y = sin(angle) * spread * travel * 0.7 + 0.30 * progress * progress;
        } else if (style == 8) {
            double a = angle + progress * 0.7;
            x = cos(a) * spread * travel;
            y = sin(a) * spread * travel * 0.85;
        } else {
            x = cos(angle + progress * 2.0) * spread * travel;
            y = sin(angle + progress * 2.0) * spread * travel * 0.55 - 0.48 * progress;
        }
        out[4*i] = (float)x;
        out[4*i+1] = (float)y;
        out[4*i+2] = (float)fade;
        out[4*i+3] = (float)((0.7 + 0.15 * (i % 3)) * (1.0 - 0.4 * progress));
    }
    return count * 4;
}

int nemsis_sample_elemental_area(float *out, int capacity, int count,
                                 double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double envelope = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 1.15 + seed * 0.87, 1.0);
        const double angle = seed * 2.0 * pi;
        double x, y;
        if (style == 0) {
            x = -0.9 + progress * 1.8 - life * 0.3;
            y = 0.5 - life * 0.8 + 0.08 * sin(angle * 3.0 + progress * 8.0);
        } else if (style == 1) {
            x = -0.9 + progress * 1.8 - life * 0.25;
            y = 0.4 - sin(life * pi) * 0.45 + sin(angle * 2.0) * 0.08;
        } else if (style == 2) {
            x = (seed - 0.5) * 1.7;
            y = 0.5 - life * (0.45 + 0.12 * (i % 3));
        } else if (style == 3) {
            x = (seed - 0.5) * 1.6 + sin(progress * 24.0 + i) * 0.03;
            y = -0.7 + life * 1.4;
        } else if (style == 4) {
            x = (seed - 0.5) * 1.7;
            y = 0.45 - sin(pi * life) * (0.25 + (i % 3) * 0.08);
        } else if (style == 5) {
            x = (seed - 0.5) * 1.5 + life * 0.3;
            y = -0.85 + life * 1.5;
        } else if (style == 6) {
            double a = angle + progress * 4.0;
            double r = 0.2 + 0.7 * (1.0 - life);
            x = cos(a) * r;
            y = sin(a) * r * 0.55;
        } else if (style == 7) {
            x = (seed - 0.5) * 1.4 + life * 0.12;
            y = -0.85 + life * 1.55;
        } else if (style == 8) {
            x = -0.85 + progress * 1.7 + sin(angle * 2.0) * 0.08;
            y = (seed - 0.5) * 1.1;
        } else {
            x = (seed - 0.5) * 1.5 + sin(progress * 4.0 + i) * 0.04;
            y = 0.5 - life * 0.95;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(envelope * sin(pi * life));
        out[4*i+3] = (float)(0.70 + 0.15 * (i % 3));
    }
    return count * 4;
}

int nemsis_sample_ambient_motes(float *out, int capacity, int count,
                                double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    const double envelope = sin(pi * progress);
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double angle = seed * 2.0 * pi;
        const double life = fmod(progress * 1.05 + seed * 0.87, 1.0);
        double x, y;
        if (style == 0) {
            x = (seed - 0.5) * 1.7 + sin(progress * 4.0 + i) * 0.06;
            y = 0.65 - life * 1.3;
        } else if (style == 1) {
            x = (seed - 0.5) * 1.7 + sin(progress * 2.0 + i) * 0.04;
            y = sin(i * 2.399963229728653) * 0.55 + cos(progress * 2.0 + i) * 0.04;
        } else if (style == 2) {
            double a = angle + progress * 2.0;
            x = cos(a) * 0.48; y = sin(a) * 0.68;
        } else if (style == 3) {
            double r = 0.12 + 0.6 * life;
            x = cos(angle) * r; y = sin(angle) * r;
        } else if (style == 4) {
            double r = 0.5 + 0.08 * sin(progress * 9.0);
            x = cos(angle) * r; y = sin(angle) * r;
        } else if (style == 5) {
            double side = (i % 2) ? 1.0 : -1.0;
            x = side * (1.0 - life) * 0.9;
            y = (seed - 0.5) * 1.25 + sin(life * pi) * 0.08;
        } else if (style == 6) {
            x = (seed - 0.5) * 1.3 + sin(progress * 5.0 + i) * 0.05;
            y = 0.55 - life * 1.1;
        } else if (style == 7) {
            x = (seed - 0.5) * 1.3 + sin(progress * 2.0 + i) * 0.04;
            y = -0.55 + life * 1.1;
        } else if (style == 8) {
            double a = angle + progress * 4.0;
            x = cos(a) * 0.46; y = sin(a) * 0.46;
        } else {
            double a = angle + progress * 2.0;
            double r = 0.85 - life * 0.65;
            x = cos(a) * r; y = sin(a) * r * 0.75;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(envelope * sin(pi * life));
        out[4*i+3] = (float)(0.7 + 0.15 * (i % 3));
    }
    return count * 4;
}

/* Secondary ambient and transition accents, finite lab playback only. */
int nemsis_sample_ambient_details(float *out, int capacity, int count,
                                  double progress, int style) {
    if (!out || capacity < 0 || count < 2 || count > 64 || capacity / 4 < count ||
        !isfinite(progress) || progress < 0.0 || progress > 1.0 || style < 0 || style > 9) return 0;
    const double pi = 3.14159265358979323846;
    for (int i = 0; i < count; ++i) {
        const double seed = (double)i / (count - 1);
        const double life = fmod(progress * 0.8 + seed * 0.87, 1.0);
        const double angle = seed * 2.0 * pi;
        const double side = i % 2 ? 1.0 : -1.0;
        double x, y;
        switch (style) {
        case 0: x = (seed - 0.5) * 1.7 + sin(progress * 3.0 + i) * 0.06;
                y = 0.7 - life * 1.25; break;
        case 1: x = (seed - 0.5) * 1.5 + sin(progress * 1.5 + i) * 0.03;
                y = sin(i * 2.399963229728653) * 0.55 + cos(progress * 1.5 + i) * 0.03; break;
        case 2: x = cos(angle + progress * 1.4) * 0.52;
                y = sin(angle + progress * 1.4) * 0.72; break;
        case 3: x = cos(angle) * (0.14 + 0.65 * life);
                y = sin(angle) * (0.14 + 0.65 * life); break;
        case 4: x = cos(angle + progress * 0.4) * (0.56 + 0.03 * sin(progress * 9.0));
                y = sin(angle + progress * 0.4) * (0.56 + 0.03 * sin(progress * 9.0)); break;
        case 5: x = side * (0.96 - 0.72 * life); y = (seed - 0.5) * 1.3; break;
        case 6: x = side * (0.45 + 0.12 * sin(angle)); y = 0.55 - 0.95 * life; break;
        case 7: x = (seed - 0.5) * 1.3 + sin(progress * 1.8 + i) * 0.05;
                y = -0.45 + life * 0.9; break;
        case 8: x = cos(angle - progress * 3.0) * 0.38;
                y = sin(angle - progress * 3.0) * 0.38; break;
        default: x = cos(angle + progress * 2.0) * (0.8 - 0.55 * life);
                 y = sin(angle + progress * 2.0) * (0.8 - 0.55 * life) * 0.7; break;
        }
        out[4*i] = (float)x; out[4*i+1] = (float)y;
        out[4*i+2] = (float)(sin(pi * progress) * sin(pi * life));
        out[4*i+3] = (float)(0.7 + 0.12 * (i % 3));
    }
    return count * 4;
}
