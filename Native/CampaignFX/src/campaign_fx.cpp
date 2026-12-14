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
}
