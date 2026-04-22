#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

if(EXISTS "${BOARD_DIR}/${BOARD}.overlay")
	if("${BOARD_QUALIFIERS}" STREQUAL "/amd_versalnet_rpu/mmc")
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/versalnet_rpu_se8_mmc.overlay")
	elseif("${BOARD_QUALIFIERS}" STREQUAL "/amd_versalnet_rpu/sdmmc")
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/versalnet_rpu_se8_sdmmc.overlay")
	else()
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}.overlay")
	endif()
endif()

if(EXISTS "${BOARD_DIR}/${BOARD}_custom.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}_custom.overlay")
endif()
