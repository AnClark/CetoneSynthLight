#  FactoryPresets.cmake - Factory bank (built-in presets) support
#
#  Copyright (C) 2026 AnClark Liu. All rights reserved.
#
#  This program is free software; you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation; either version 3 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program; if not, write to the Free Software
#  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.

set (FACTORY_PRESET_DIR ${PROJECT_SOURCE_DIR}/presets/factory)
set (FACTORY_PRESET_HEADER_FILE ${PROJECT_BINARY_DIR}/factory_presets.h)

set (factory_patch_converter_BUILD_DIR ${PROJECT_BINARY_DIR}/fpconv_build)
set (factory_patch_converter_PATH ${factory_patch_converter_BUILD_DIR}/factory_patch_converter)

# Build utility to convert .clight preset files to C++ header with factory presets
# Always build the converter with local native toolchain, so it can run properly on cross-compilation
# (especially when cross-building for Windows).
include (ExternalProject)
ExternalProject_Add (build_native_factory_patch_converter
  SOURCE_DIR ${PROJECT_SOURCE_DIR}/utils/
  BINARY_DIR ${factory_patch_converter_BUILD_DIR}
  CMAKE_ARGS
      -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
      "-DCMAKE_TOOLCHAIN_FILE:STRING="    # KEY: Prevent subproject from inheriting cross toolchain via environment variable
      -DCMAKE_INSTALL_PREFIX="${PROJECT_BINARY_DIR}"    # Dummy install prefix in order to mute CMake Warning CMP0225
      -DCETONE_ENABLE_POLYPHONY=${CETONE_ENABLE_POLYPHONY}
  INSTALL_COMMAND ""
  BUILD_BYPRODUCTS
      ${factory_patch_converter_PATH}
)

target_compile_definitions (${PROJECT_NAME}-ui PRIVATE INCLUDE_FACTORY_PRESETS)
target_include_directories (${PROJECT_NAME}-ui PRIVATE ${PROJECT_BINARY_DIR})  # Include directory for generated header

# Generate factory presets header at build time
#
# Track the .clight files themselves, so that editing a preset re-runs the
# converter.  CONFIGURE_DEPENDS makes the glob re-evaluate on every build,
# so adding or removing a preset file also re-configures.
#
# NOTICE: Must add FACTORY_PRESET_FILES as dependency on BOTH add_custom_command()
#         and add_custom_target() stages, otherwise the header will not be re-generated!
file (GLOB FACTORY_PRESET_FILES CONFIGURE_DEPENDS "${FACTORY_PRESET_DIR}/*.clight")

add_custom_command (
    OUTPUT ${FACTORY_PRESET_HEADER_FILE}
    COMMAND ${factory_patch_converter_PATH} ${FACTORY_PRESET_DIR} ${FACTORY_PRESET_HEADER_FILE}
    DEPENDS build_native_factory_patch_converter
            ${FACTORY_PRESET_FILES}
    WORKING_DIRECTORY ${PROJECT_SOURCE_DIR}
    COMMENT "Generating factory presets header from .clight files..."
)
add_custom_target (generate_factory_presets ALL
    DEPENDS ${FACTORY_PRESET_HEADER_FILE}
            ${FACTORY_PRESET_FILES}
)
add_dependencies (${PROJECT_NAME}-ui generate_factory_presets)
