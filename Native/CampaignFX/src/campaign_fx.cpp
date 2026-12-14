#include "campaign_fx.h"
#include "ember_kernel.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

namespace godot {
void NemsisCampaignFX::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_embers", "width", "height", "phase", "power", "count"),
                         &NemsisCampaignFX::sample_embers);
    ClassDB::bind_method(D_METHOD("sample_ring", "width", "height", "phase", "power", "count", "boss"),
                         &NemsisCampaignFX::sample_ring);
    ClassDB::bind_method(D_METHOD("sample_boss_burst", "radius", "progress", "power", "count"),
                         &NemsisCampaignFX::sample_boss_burst);
    ClassDB::bind_method(D_METHOD("sample_fire_plumes", "width", "height", "phase", "strength", "count"),
                         &NemsisCampaignFX::sample_fire_plumes);
    ClassDB::bind_method(D_METHOD("sample_impact_fragments", "radius", "progress", "power", "count"),
                         &NemsisCampaignFX::sample_impact_fragments);
    ClassDB::bind_method(D_METHOD("sample_projectile_trail", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_projectile_trail);
    ClassDB::bind_method(D_METHOD("sample_status_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_status_motes);
    ClassDB::bind_method(D_METHOD("sample_status_details", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_status_details);
    ClassDB::bind_method(D_METHOD("sample_melee_path", "progress", "style", "stroke", "count"),
                         &NemsisCampaignFX::sample_melee_path);
    ClassDB::bind_method(D_METHOD("sample_reward_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_reward_motes);
    ClassDB::bind_method(D_METHOD("sample_reward_details", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_reward_details);
    ClassDB::bind_method(D_METHOD("sample_building_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_building_motes);
    ClassDB::bind_method(D_METHOD("sample_breeding_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_breeding_motes);
    ClassDB::bind_method(D_METHOD("sample_breeding_details", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_breeding_details);
    ClassDB::bind_method(D_METHOD("sample_ui_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_ui_motes);
    ClassDB::bind_method(D_METHOD("sample_ui_details", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_ui_details);
    ClassDB::bind_method(D_METHOD("sample_elemental_impact", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_elemental_impact);
    ClassDB::bind_method(D_METHOD("sample_elemental_area", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_elemental_area);
    ClassDB::bind_method(D_METHOD("sample_ambient_details", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_ambient_details);
    ClassDB::bind_method(D_METHOD("sample_ambient_motes", "progress", "style", "count"),
                         &NemsisCampaignFX::sample_ambient_motes);
}

PackedFloat32Array NemsisCampaignFX::sample_embers(double width, double height,
                                                    double phase, double power, int count) const {
    PackedFloat32Array result;
    if (count < 0 || count > 256 || !std::isfinite(width) || !std::isfinite(height) ||
        !std::isfinite(phase) || !std::isfinite(power) || width < 0.0 || height < 0.0 ||
        power < 0.0 || power > 1.0) return result;
    if (count == 0) return result;
    result.resize(count * 4);
    if (nemsis_sample_embers(result.ptrw(), count * 4, count, width, height, phase, power) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_ring(double width, double height,
                                                  double phase, double power, int count, bool boss) const {
    PackedFloat32Array result;
    if (count <= 0 || count > 256 || !std::isfinite(width) || !std::isfinite(height) ||
        !std::isfinite(phase) || !std::isfinite(power) || width < 0.0 || height < 0.0 ||
        power < 0.0 || power > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_ring(result.ptrw(), count * 4, count, width, height, phase, power, boss ? 1 : 0) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_boss_burst(double radius, double progress,
                                                         double power, int count) const {
    PackedFloat32Array result;
    if (count <= 0 || count > 256 || !std::isfinite(radius) || !std::isfinite(progress) ||
        !std::isfinite(power) || radius < 0.0 || radius > 4096.0 ||
        progress < 0.0 || progress > 1.0 || power < 0.0 || power > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_boss_burst(result.ptrw(), count * 4, count, radius, progress, power) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_fire_plumes(double width, double height,
                                                        double phase, double strength, int count) const {
    PackedFloat32Array result;
    if (count <= 0 || count > 96 || !std::isfinite(width) || !std::isfinite(height) ||
        !std::isfinite(phase) || !std::isfinite(strength) || width <= 0.0 || height <= 0.0 ||
        width > 16384.0 || height > 16384.0 || strength < 0.0 || strength > 1.0) return result;
    result.resize(count * 5);
    if (nemsis_sample_fire_plumes(result.ptrw(), count * 5, count, width, height, phase, strength) != count * 5)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_impact_fragments(double radius, double progress,
                                                              double power, int count) const {
    PackedFloat32Array result;
    if (count <= 0 || count > 128 || !std::isfinite(radius) || !std::isfinite(progress) ||
        !std::isfinite(power) || radius < 0.0 || radius > 4096.0 ||
        progress < 0.0 || progress > 1.0 || power < 0.0 || power > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_impact_fragments(result.ptrw(), count * 4, count, radius, progress, power) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_projectile_trail(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_projectile_trail(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_status_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 8 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_status_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_status_details(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 8 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_status_details(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_melee_path(double progress, int style, int stroke, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 128 || style < 0 || style > 9 || stroke < 0 || stroke > 2 ||
        !std::isfinite(progress) || progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_melee_path(result.ptrw(), count * 4, count, progress, style, stroke) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_reward_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_reward_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_reward_details(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_reward_details(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_building_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_building_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_breeding_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_breeding_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_breeding_details(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_breeding_details(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_ui_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_ui_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_ui_details(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_ui_details(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_elemental_impact(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_elemental_impact(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_elemental_area(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_elemental_area(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_ambient_details(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_ambient_details(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}

PackedFloat32Array NemsisCampaignFX::sample_ambient_motes(double progress, int style, int count) const {
    PackedFloat32Array result;
    if (count < 2 || count > 64 || style < 0 || style > 9 || !std::isfinite(progress) ||
        progress < 0.0 || progress > 1.0) return result;
    result.resize(count * 4);
    if (nemsis_sample_ambient_motes(result.ptrw(), count * 4, count, progress, style) != count * 4)
        result.clear();
    return result;
}
}
