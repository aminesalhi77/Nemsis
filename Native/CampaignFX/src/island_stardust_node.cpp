#include "island_stardust_node.h"
#include "island_stardust.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/color.hpp>
#include <algorithm>
#include <cmath>

namespace godot {
void NemsisIslandStardust::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_field_size", "size"), &NemsisIslandStardust::set_field_size);
    ClassDB::bind_method(D_METHOD("get_field_size"), &NemsisIslandStardust::get_field_size);
    ADD_PROPERTY(PropertyInfo(Variant::VECTOR2, "field_size"), "set_field_size", "get_field_size");
}
void NemsisIslandStardust::set_field_size(Vector2 size) {
    if (!std::isfinite(size.x) || !std::isfinite(size.y) || size.x <= 0 || size.y <= 0) return;
    field_size = size;
    queue_redraw();
}
Vector2 NemsisIslandStardust::get_field_size() const { return field_size; }
void NemsisIslandStardust::_process(double delta) {
    if (!is_visible_in_tree() || !std::isfinite(delta) || delta <= 0.0) return;
    elapsed += std::min(delta, 0.25);
    redraw_elapsed += delta;
    if (redraw_elapsed >= 1.0 / 30.0) {
        redraw_elapsed = std::fmod(redraw_elapsed, 1.0 / 30.0);
        queue_redraw();
    }
}
void NemsisIslandStardust::_draw() {
    const float scale = std::min(field_size.x / 1920.0f, field_size.y / 1080.0f);
    for (int i = 0; i < 96; ++i) {
        NemsisStardustParticle star;
        if (!nemsis_island_stardust_particle(i, elapsed, &star)) continue;
        const Vector2 p(star.x * field_size.x, star.y * field_size.y);
        const float r = star.radius * scale;
        const Color tint = Color(0.68f + star.warmth * 0.30f, 0.80f + star.warmth * 0.12f, 1.0f - star.warmth * 0.15f);
        // Layered translucent strokes make a soft core and fine four-point glint
        // without requiring a texture, screen-wide bloom, or a shader.
        Color halo = tint; halo.a = star.alpha * 0.10f;
        Color ray = tint; ray.a = star.alpha * 0.40f;
        Color core = Color(0.93f, 0.97f, 1.0f, star.alpha * 0.78f);
        draw_circle(p, r * 1.75f, halo);
        draw_line(p - Vector2(r * 1.65f, 0), p + Vector2(r * 1.65f, 0), ray, std::max(0.6f, r * 0.24f), true);
        draw_line(p - Vector2(0, r * 2.0f), p + Vector2(0, r * 2.0f), ray, std::max(0.6f, r * 0.24f), true);
        draw_circle(p, std::max(0.5f, r * 0.22f), core);
    }
}
}
