#!/bin/bash
# the CC0 surface scans from Poly Haven used by this project -> source_textures/
cd "$(dirname "$0")/.."; python3 tools/fetch_ph.py source_textures 2k Diffuse,nor_gl,Rough,Displacement brown_leather brown_mud_leaves_01 clay_roof_tiles_02 damaged_concrete_floor damaged_plaster \
  denim_fabric_04 distressed_painted_planks fabric_leather_02 gravel_floor_02 green_metal_rust rocky_gravel rusty_corrugated_iron rusty_metal_02 rusty_painted_metal terracotta_floor_tiles weathered_planks \
  wood_peeling_paint_weathered wood_table_worn worn_mossy_plasterwall worn_plaster_wall worn_tile_floor
