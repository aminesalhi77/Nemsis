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
    assert(nemsis_sample_ring(a, 112, 12, 100, 80, 1.0, 0.8, 1) == 48);
    for (int i = 0; i < 12; ++i) {
        assert(isfinite(a[i * 4]) && isfinite(a[i * 4 + 1]));
        assert(a[i * 4 + 2] >= 0.0f && a[i * 4 + 2] <= 0.441f);
        assert(fabsf(a[i * 4 + 3] - 1.2f) < 0.0001f);
    }
    assert(nemsis_sample_ring(a, 112, 0, 100, 80, 0, 1, 0) == 0);
    assert(nemsis_sample_ring(a, 112, 12, 100, 80, 0, 1, 2) == 0);
    assert(nemsis_sample_boss_burst(a, 112, 28, 115, 0.5, 0.85) == 112);
    assert(nemsis_sample_boss_burst(b, 112, 28, 115, 0.5, 0.85) == 112);
    for (int i = 0; i < 28; ++i) {
        for (int k = 0; k < 4; ++k) assert(isfinite(a[4 * i + k]) && a[4 * i + k] == b[4 * i + k]);
        assert(a[4 * i + 2] >= 0.0f && a[4 * i + 2] <= 0.85f);
        assert(a[4 * i + 3] >= 1.19f && a[4 * i + 3] <= 2.21f);
    }
    assert(nemsis_sample_boss_burst(a, 111, 28, 115, 0.5, 0.85) == 0);
    assert(nemsis_sample_boss_burst(a, 112, 28, 115, -0.1, 0.85) == 0);
    assert(nemsis_sample_boss_burst(a, 112, 28, 4097, 0.5, 0.85) == 0);
    assert(nemsis_sample_boss_burst(a, 112, 28, 115, NAN, 0.85) == 0);
    float plume_a[15 * 5], plume_b[15 * 5];
    assert(nemsis_sample_fire_plumes(plume_a, 75, 15, 1200, 700, 2.5, 0.85) == 75);
    assert(nemsis_sample_fire_plumes(plume_b, 75, 15, 1200, 700, 2.5, 0.85) == 75);
    for (int i = 0; i < 15; ++i) {
        for (int j = 0; j < 5; ++j) assert(isfinite(plume_a[i * 5 + j]) && plume_a[i * 5 + j] == plume_b[i * 5 + j]);
        assert(plume_a[i * 5 + 2] > 0.0f && plume_a[i * 5 + 3] > 0.0f);
        assert(plume_a[i * 5 + 4] >= 0.0f && plume_a[i * 5 + 4] <= 0.85f);
    }
    assert(nemsis_sample_fire_plumes(plume_a, 74, 15, 1200, 700, 2.5, 0.85) == 0);
    assert(nemsis_sample_fire_plumes(plume_a, 75, 15, NAN, 700, 2.5, 0.85) == 0);
    assert(nemsis_sample_fire_plumes(plume_a, 75, 15, 0, 700, 2.5, 0.85) == 0);
    assert(nemsis_sample_fire_plumes(plume_a, 75, 97, 1200, 700, 2.5, 0.85) == 0);
    for (int step = 0; step <= 100; ++step) {
        double t = step / 100.0;
        assert(nemsis_sample_impact_fragments(a, 112, 12, 110, t, 0.8) == 48);
        assert(nemsis_sample_impact_fragments(b, 112, 12, 110, t, 0.8) == 48);
        for (int i = 0; i < 12; ++i) {
            for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
            assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 18.0f);
            assert(a[4*i+3] >= 0.0f && a[4*i+3] <= 0.80001f);
            assert(fabsf(a[4*i]) < 200.0f && fabsf(a[4*i+1]) < 230.0f);
        }
    }
    assert(nemsis_sample_impact_fragments(NULL, 48, 12, 110, 0.5, 1) == 0);
    assert(nemsis_sample_impact_fragments(a, 47, 12, 110, 0.5, 1) == 0);
    assert(nemsis_sample_impact_fragments(a, 112, 129, 110, 0.5, 1) == 0);
    assert(nemsis_sample_impact_fragments(a, 112, 12, NAN, 0.5, 1) == 0);
    assert(nemsis_sample_impact_fragments(a, 112, 12, 110, -0.1, 1) == 0);
    assert(nemsis_sample_impact_fragments(a, 112, 12, 110, 0.5, 1.1) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_projectile_trail(a, 112, 22, step / 100.0, style) == 88);
            assert(nemsis_sample_projectile_trail(b, 112, 22, step / 100.0, style) == 88);
            for (int i = 0; i < 22; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(a[4*i] >= 0.0f && a[4*i] <= 1.0f);
                assert(fabsf(a[4*i+1]) <= 0.06f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.25f && a[4*i+3] <= 1.0f);
            }
        }
    }
    assert(nemsis_sample_projectile_trail(NULL, 88, 22, 0.5, 0) == 0);
    assert(nemsis_sample_projectile_trail(a, 87, 22, 0.5, 0) == 0);
    assert(nemsis_sample_projectile_trail(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_projectile_trail(a, 112, 22, NAN, 0) == 0);
    assert(nemsis_sample_projectile_trail(a, 112, 22, 0.5, 10) == 0);
    for (int style = 0; style < 9; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_status_motes(a, 112, 16, step / 100.0, style) == 64);
            assert(nemsis_sample_status_motes(b, 112, 16, step / 100.0, style) == 64);
            for (int i = 0; i < 16; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.41f && fabsf(a[4*i+1]) <= 1.41f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 1.11f);
            }
        }
    }
    assert(nemsis_sample_status_motes(NULL, 64, 16, 0.5, 0) == 0);
    assert(nemsis_sample_status_motes(a, 63, 16, 0.5, 0) == 0);
    assert(nemsis_sample_status_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_status_motes(a, 112, 16, NAN, 0) == 0);
    assert(nemsis_sample_status_motes(a, 112, 16, 0.5, 9) == 0);
    for (int style = 0; style < 9; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_status_details(a, 112, 10, step / 100.0, style) == 40);
            assert(nemsis_sample_status_details(b, 112, 10, step / 100.0, style) == 40);
            for (int i = 0; i < 10; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.31f && fabsf(a[4*i+1]) <= 1.21f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 0.95f);
            }
        }
    }
    assert(nemsis_sample_status_details(NULL, 40, 10, 0.5, 0) == 0);
    assert(nemsis_sample_status_details(a, 39, 10, 0.5, 0) == 0);
    assert(nemsis_sample_status_details(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_status_details(a, 112, 65, 0.5, 0) == 0);
    assert(nemsis_sample_status_details(a, 112, 10, NAN, 0) == 0);
    assert(nemsis_sample_status_details(a, 112, 10, -0.1, 0) == 0);
    assert(nemsis_sample_status_details(a, 112, 10, 0.5, 9) == 0);

    for (int style = 0; style < 10; ++style) {
        for (int stroke = 0; stroke < 3; ++stroke) {
            for (int step = 0; step <= 100; ++step) {
                assert(nemsis_sample_melee_path(a, 112, 28, step / 100.0, style, stroke) == 112);
                assert(nemsis_sample_melee_path(b, 112, 28, step / 100.0, style, stroke) == 112);
                for (int i = 0; i < 28; ++i) {
                    for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                    assert(fabsf(a[4*i]) < 2.0f && fabsf(a[4*i+1]) < 2.0f);
                    assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                    assert(a[4*i+3] >= 0.29f && a[4*i+3] <= 1.01f);
                }
            }
        }
    }
    assert(nemsis_sample_melee_path(NULL, 112, 28, 0.5, 0, 0) == 0);
    assert(nemsis_sample_melee_path(a, 111, 28, 0.5, 0, 0) == 0);
    assert(nemsis_sample_melee_path(a, 112, 28, NAN, 0, 0) == 0);
    assert(nemsis_sample_melee_path(a, 112, 28, 0.5, 10, 0) == 0);
    assert(nemsis_sample_melee_path(a, 112, 28, 0.5, 0, 3) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_reward_motes(a, 112, 20, step / 100.0, style) == 80);
            assert(nemsis_sample_reward_motes(b, 112, 20, step / 100.0, style) == 80);
            for (int i = 0; i < 20; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 2.0f && fabsf(a[4*i+1]) < 2.0f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.74f && a[4*i+3] <= 1.06f);
            }
        }
    }
    assert(nemsis_sample_reward_motes(NULL, 80, 20, 0.5, 0) == 0);
    assert(nemsis_sample_reward_motes(a, 79, 20, 0.5, 0) == 0);
    assert(nemsis_sample_reward_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_reward_motes(a, 112, 20, NAN, 0) == 0);
    assert(nemsis_sample_reward_motes(a, 112, 20, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_reward_details(a, 112, 12, step / 100.0, style) == 48);
            assert(nemsis_sample_reward_details(b, 112, 12, step / 100.0, style) == 48);
            for (int i = 0; i < 12; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.01f && fabsf(a[4*i+1]) <= 1.01f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 0.95f);
            }
        }
    }
    assert(nemsis_sample_reward_details(NULL, 48, 12, 0.5, 0) == 0);
    assert(nemsis_sample_reward_details(a, 47, 12, 0.5, 0) == 0);
    assert(nemsis_sample_reward_details(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_reward_details(a, 112, 65, 0.5, 0) == 0);
    assert(nemsis_sample_reward_details(a, 112, 12, NAN, 0) == 0);
    assert(nemsis_sample_reward_details(a, 112, 12, 1.1, 0) == 0);
    assert(nemsis_sample_reward_details(a, 112, 12, 0.5, 10) == 0);

    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_building_motes(a, 112, 24, step / 100.0, style) == 96);
            assert(nemsis_sample_building_motes(b, 112, 24, step / 100.0, style) == 96);
            for (int i = 0; i < 24; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.0f && fabsf(a[4*i+1]) < 1.2f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.74f && a[4*i+3] <= 1.06f);
            }
        }
    }
    assert(nemsis_sample_building_motes(NULL, 96, 24, 0.5, 0) == 0);
    assert(nemsis_sample_building_motes(a, 95, 24, 0.5, 0) == 0);
    assert(nemsis_sample_building_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_building_motes(a, 112, 24, NAN, 0) == 0);
    assert(nemsis_sample_building_motes(a, 112, 24, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_breeding_motes(a, 112, 24, step / 100.0, style) == 96);
            assert(nemsis_sample_breeding_motes(b, 112, 24, step / 100.0, style) == 96);
            for (int i = 0; i < 24; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.0f && fabsf(a[4*i+1]) < 1.0f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.74f && a[4*i+3] <= 1.06f);
            }
        }
    }
    assert(nemsis_sample_breeding_motes(NULL, 96, 24, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_motes(a, 95, 24, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_motes(a, 112, 24, NAN, 0) == 0);
    assert(nemsis_sample_breeding_motes(a, 112, 24, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_breeding_details(a, 112, 12, step / 100.0, style) == 48);
            assert(nemsis_sample_breeding_details(b, 112, 12, step / 100.0, style) == 48);
            for (int i = 0; i < 12; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.01f && fabsf(a[4*i+1]) <= 1.01f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.64f && a[4*i+3] <= 0.90f);
            }
        }
    }
    assert(nemsis_sample_breeding_details(NULL, 48, 12, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 47, 12, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 112, 65, 0.5, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 112, 12, NAN, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 112, 12, -0.1, 0) == 0);
    assert(nemsis_sample_breeding_details(a, 112, 12, 0.5, 10) == 0);

    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_ui_motes(a, 112, 12, step / 100.0, style) == 48);
            assert(nemsis_sample_ui_motes(b, 112, 12, step / 100.0, style) == 48);
            for (int i = 0; i < 12; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.1f && fabsf(a[4*i+1]) < 1.0f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 1.11f);
            }
        }
    }
    assert(nemsis_sample_ui_motes(NULL, 48, 12, 0.5, 0) == 0);
    assert(nemsis_sample_ui_motes(a, 47, 12, 0.5, 0) == 0);
    assert(nemsis_sample_ui_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_ui_motes(a, 112, 12, NAN, 0) == 0);
    assert(nemsis_sample_ui_motes(a, 112, 12, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_ui_details(a, 112, 10, step / 100.0, style) == 40);
            assert(nemsis_sample_ui_details(b, 112, 10, step / 100.0, style) == 40);
            for (int i = 0; i < 10; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.41f && fabsf(a[4*i+1]) <= 1.21f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 0.95f);
            }
        }
    }
    assert(nemsis_sample_ui_details(NULL, 40, 10, 0.5, 0) == 0);
    assert(nemsis_sample_ui_details(a, 39, 10, 0.5, 0) == 0);
    assert(nemsis_sample_ui_details(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_ui_details(a, 112, 65, 0.5, 0) == 0);
    assert(nemsis_sample_ui_details(a, 112, 10, NAN, 0) == 0);
    assert(nemsis_sample_ui_details(a, 112, 10, -0.1, 0) == 0);
    assert(nemsis_sample_ui_details(a, 112, 10, 0.5, 10) == 0);

    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_elemental_impact(a, 112, 24, step / 100.0, style) == 96);
            assert(nemsis_sample_elemental_impact(b, 112, 24, step / 100.0, style) == 96);
            for (int i = 0; i < 24; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.5f && fabsf(a[4*i+1]) < 1.8f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.41f && a[4*i+3] <= 1.01f);
            }
        }
    }
    assert(nemsis_sample_elemental_impact(NULL, 96, 24, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_impact(a, 95, 24, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_impact(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_impact(a, 112, 24, NAN, 0) == 0);
    assert(nemsis_sample_elemental_impact(a, 112, 24, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_elemental_area(a, 112, 24, step / 100.0, style) == 96);
            assert(nemsis_sample_elemental_area(b, 112, 24, step / 100.0, style) == 96);
            for (int i = 0; i < 24; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.3f && fabsf(a[4*i+1]) < 1.0f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 1.01f);
            }
        }
    }
    assert(nemsis_sample_elemental_area(NULL, 96, 24, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_area(a, 95, 24, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_area(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_elemental_area(a, 112, 24, NAN, 0) == 0);
    assert(nemsis_sample_elemental_area(a, 112, 24, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_ambient_motes(a, 112, 24, step / 100.0, style) == 96);
            assert(nemsis_sample_ambient_motes(b, 112, 24, step / 100.0, style) == 96);
            for (int i = 0; i < 24; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) < 1.0f && fabsf(a[4*i+1]) < 1.0f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 1.01f);
            }
        }
    }
    assert(nemsis_sample_ambient_motes(NULL, 96, 24, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_motes(a, 95, 24, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_motes(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_motes(a, 112, 24, NAN, 0) == 0);
    assert(nemsis_sample_ambient_motes(a, 112, 24, 0.5, 10) == 0);
    for (int style = 0; style < 10; ++style) {
        for (int step = 0; step <= 100; ++step) {
            assert(nemsis_sample_ambient_details(a, 112, 12, step / 100.0, style) == 48);
            assert(nemsis_sample_ambient_details(b, 112, 12, step / 100.0, style) == 48);
            for (int i = 0; i < 12; ++i) {
                for (int k = 0; k < 4; ++k) assert(isfinite(a[4*i+k]) && a[4*i+k] == b[4*i+k]);
                assert(fabsf(a[4*i]) <= 1.01f && fabsf(a[4*i+1]) <= 1.01f);
                assert(a[4*i+2] >= 0.0f && a[4*i+2] <= 1.0f);
                assert(a[4*i+3] >= 0.69f && a[4*i+3] <= 0.95f);
            }
        }
    }
    assert(nemsis_sample_ambient_details(NULL, 48, 12, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 47, 12, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 112, 1, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 112, 65, 0.5, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 112, 12, NAN, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 112, 12, 1.1, 0) == 0);
    assert(nemsis_sample_ambient_details(a, 112, 12, 0.5, 10) == 0);
    puts("Campaign, combat, reward, building, breeding, UI and ambient C checks passed.");
    return 0;
}
