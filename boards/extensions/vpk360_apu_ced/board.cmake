# Copyright (c) 2026, Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0

# Set TF-A platform for ARM Trusted Firmware builds
if(CONFIG_BUILD_WITH_TFA)
  set(TFA_PLAT "versal")
  # Add Versal specific TF-A build parameters
  set(TFA_EXTRA_ARGS "TFA_NO_PM=1;PRELOADED_BL33_BASE=${CONFIG_SRAM_BASE_ADDRESS}")
  if(CONFIG_TFA_MAKE_BUILD_TYPE_DEBUG)
    set(BUILD_FOLDER "debug")
  else()
    set(BUILD_FOLDER "release")
  endif()
  set(XSDB_BL31_PATH ${PROJECT_BINARY_DIR}/../tfa/versal/${BUILD_FOLDER}/bl31/bl31.elf)
  board_runner_args(xsdb "--bl31=${XSDB_BL31_PATH}")
endif()

set(XSDB_PDI_PATH ${BOARD_DIR}/support/vpk360_base_boot.pdi)
set(XSDB_PL_PDI_PATH ${BOARD_DIR}/support/vpk360_base_pld.pdi)
board_runner_args(xsdb "--pdi=${XSDB_PDI_PATH}")
board_runner_args(xsdb "--param" "pl_pdi" "${XSDB_PL_PDI_PATH}")
message("PDI: ${XSDB_PDI_PATH}")
message("PL PDI: ${XSDB_PL_PDI_PATH}")

include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
