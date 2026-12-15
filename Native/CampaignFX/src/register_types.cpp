#include "campaign_fx.h"
#include "island_stardust_node.h"
#include "sovereign_cleave_node.h"
#include "sovereign_voidflame_node.h"
#include "sovereign_faultbreaker_node.h"
#include "sovereign_aetherfall_node.h"
#include "gravebound_tremor_node.h"
#include "gravebound_grasp_node.h"
#include "diver_hadal_grasp_node.h"
#include "king_royal_eclipse_node.h"
#include "king_sovereign_drive_node.h"
#include "prism_spectrum_fracture_node.h"
#include "terra_faultline_slam_node.h"
#include "aqua_tidal_surge_node.h"
#include "pyro_cinder_cast_node.h"
#include "aether_celestial_gale_node.h"
#include "mecha_reactor_breaker_node.h"
#include "umbra_abyssal_maw_node.h"
#include "ember_serpent_breath_node.h"
#include "ember_serpent_black_sun_node.h"
#include <godot_cpp/godot.hpp>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

static void initialize_campaign_fx(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
        ClassDB::register_class<NemsisCampaignFX>();
        ClassDB::register_class<NemsisIslandStardust>();
        ClassDB::register_class<NemsisSovereignCleave>();
        ClassDB::register_class<NemsisSovereignVoidflame>();
        ClassDB::register_class<NemsisSovereignFaultbreaker>();
        ClassDB::register_class<NemsisSovereignAetherfall>();
        ClassDB::register_class<NemsisGraveboundTremor>();
        ClassDB::register_class<NemsisGraveboundGrasp>();
        ClassDB::register_class<NemsisDiverHadalGrasp>();
        ClassDB::register_class<NemsisKingRoyalEclipse>();
        ClassDB::register_class<NemsisKingSovereignDrive>();
        ClassDB::register_class<NemsisPrismSpectrumFracture>();
        ClassDB::register_class<NemsisTerraFaultlineSlam>();
        ClassDB::register_class<NemsisAquaTidalSurge>();
        ClassDB::register_class<NemsisPyroCinderCast>();
        ClassDB::register_class<NemsisAetherCelestialGale>();
        ClassDB::register_class<NemsisMechaReactorBreaker>();
        ClassDB::register_class<NemsisUmbraAbyssalMaw>();
        ClassDB::register_class<NemsisSerpentBreath>();
        ClassDB::register_class<NemsisSerpentBlackSun>();
    }
}

static void uninitialize_campaign_fx(ModuleInitializationLevel level) {
    (void)level;
}

extern "C" GDExtensionBool GDE_EXPORT nemsis_campaign_fx_init(
    GDExtensionInterfaceGetProcAddress get_proc_address,
    GDExtensionClassLibraryPtr library,
    GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
    init.register_initializer(initialize_campaign_fx);
    init.register_terminator(uninitialize_campaign_fx);
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
