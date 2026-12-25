"""Frozen engineering spec v2 for UNIT_TSOD_GORGON_PLATFORM:
Clean Circular Anti-Gravity Disc Base (referencing Dawn of the World & Dragon-Rider Type-I,
discarding the non-canon complex 4/6-sided glass space-station portrait).

Coordinate conventions:
  - Normalized Assembly Frame (Blender):
      Forward = -Y, Aft = +Y, Port = -X, Starboard = +X, Up = +Z.
      Matches Star Temple Civ6 orient(v) = (-v.y, v.x, v.z) so Forward(-Y) -> +X in host space.
      Main circular platform disc outer diameter = 0.920 BU (radius R = 0.460 BU).
      Intentional hovering ground clearance in assembly frame: Z_min = 0.000 at primary cyan halo bottom,
      with explicit HOST_HOVER_Z = 95.0 applied during Civ6 CN6 export.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[3]
SUITE = REPO / "vendor" / "civ6-modding-suite"
LIBRARY = REPO.parent / "黎明之剑-素材"
TOOLCHAIN = REPO / "mods" / "silver-empire" / "models" / "star-temple" / "toolchain"

REFS_DIR = ROOT / "refs"
PARTS_DIR = ROOT / "parts"
WORK_DIR = ROOT / "work"
TEX_DIR = ROOT / "textures"
RENDERS_DIR = ROOT / "renders"
EXPORT_DIR = ROOT / "game-v2"

ASSEMBLY_SPEC = {
    "unit_type": "UNIT_TSOD_GORGON_PLATFORM",
    "asset_name": "TSOD_GorgonPlatform",
    "death_clip_name": "TSOD_GorgonPlatform_Death",
    "xlp_name": "TSOD_GorgonPlatform",
    "blp_package": "units/tsod_gorgon_platform",
    "member_type": "TSOD_GORGON_PLATFORM",
    "host_bone": "GDR_Root",
    "design_forward": "-Y",
    # Circular disc base proportions (cleaner, bolder silhouette at Civ6 42-48 deg camera)
    "disc_radius": 0.460,           # Circular hull diameter = 0.920 BU
    "deck_z": 0.340,                # Flat main upper deck Z
    "rim_top_z": 0.366,             # Beveled circular outer armor collar top
    "belly_z": 0.235,               # Smooth saucer underbelly junction
    "keel_tip_z": 0.052,            # Tapered circular lower stabilizer spire tip
    "halo_main_z": 0.032,           # Primary floating cyan anti-gravity halo ring Z
    "halo_main_r": 0.230,           # Primary halo radius
    "halo_sec_z": 0.098,            # Secondary floating cyan anti-gravity ring Z
    "halo_sec_r": 0.145,            # Secondary halo radius
    "interpenetration_min_m": 0.006,
    # Escort / Docked Dragon-Rider Type-I fighters (modular reusable sub-asset)
    "dragon_rider_placements": [
        # Orbiting port-forward airborne wingman (high readability in Civ6 aerial view)
        {"name": "GEO-dr_escort_port", "loc": (-0.44, -0.30, 0.49), "scale": 0.22, "rot_deg": (-5.0, 12.0, 14.0)},
        # Docked compact Dragon-Rider resting on the port-forward launch pad
        {"name": "GEO-dr_deck_parked", "loc": (-0.195, -0.155, 0.392), "scale": 0.155, "rot_deg": (0.0, 0.0, -32.0)},
    ],
}

CIV6_SPEC = {
    "length_host": 245.0,
    "hover_host": 95.0,
    "member_scale": 0.75,
    "lod_ratios": (1.0, 0.45, 0.16),
    "tri_budget_min": 14000,
    "tri_budget_max": 36000,
    "tex_size_blend": 2048,
    "tex_size_game": 1024,
    "emissive_weight": 2.4,
}

# Strict Modular Part Registry (Circular Disc Chassis + Clean Modular Loadout + Split Dragon-Rider)
PART_REGISTRY = [
    {
        "id": "gorgon_disc_chassis",
        "object_name": "GEO-gorgon_disc_chassis",
        "collection": "Gorgon Platform LOD0",
        "role": "Circular stepped steel-and-gunmetal saucer disc hull, recessed cyan rune ring & 6 docking lugs",
        "target_tris_max": 5500,
    },
    {
        "id": "gorgon_propulsion",
        "object_name": "GEO-gorgon_propulsion",
        "collection": "Gorgon Platform LOD0",
        "role": "Smooth tapered circular underside reactor keel + 6 circular thruster pods & cyan emitter vents",
        "target_tris_max": 4500,
    },
    {
        "id": "gorgon_halo",
        "object_name": "GEO-gorgon_halo",
        "collection": "Gorgon Platform LOD0",
        "role": "Dual concentric circular cyan anti-gravity rings suspended under the central spire",
        "target_tris_max": 1800,
    },
    {
        "id": "mod_command_spire",
        "object_name": "GEO-mod_command_spire",
        "collection": "Gorgon Platform LOD0",
        "role": "Clean Cecil central command cupola, obelisk-style glowing cyan mana needle spire & twin telemetry fins",
        "target_tris_max": 3500,
    },
    {
        "id": "mod_combat_battery",
        "object_name": "GEO-mod_combat_battery",
        "collection": "Gorgon Platform LOD0",
        "role": "Simplified Calibrator twin-prong arcane prism cannon turret (441cbb86 style) + circular Dragon-Rider landing pad",
        "target_tris_max": 3500,
    },
    {
        "id": "mod_hector_cargo",
        "object_name": "GEO-mod_hector_cargo",
        "collection": "Gorgon Platform LOD0",
        "role": "Simplified Hector Foundry smelter dome with glowing crucible core, heavy crane boom & beveled cloud-cargo pods",
        "target_tris_max": 2500,
    },
    {
        "id": "dr_fuselage",
        "object_name": "GEO-dr_fuselage",
        "collection": "Dragon Rider Source",
        "role": "Dragon-Rider Type-I sculpted ovoid hull, sloped glass cockpit + pilot bust, 8 underside pods, rear vent & keel",
        "target_tris_max": 3800,
    },
    {
        "id": "dr_wings_fins_halo",
        "object_name": "GEO-dr_wings_fins_halo",
        "collection": "Dragon Rider Source",
        "role": "Crescent saucer wings with crisp cyan rune insignia + gear hinge struts, bat-wing dorsal fins & anti-grav halo",
        "target_tris_max": 2800,
    },
]
