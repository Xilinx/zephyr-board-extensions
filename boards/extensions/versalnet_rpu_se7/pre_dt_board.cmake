#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

if(EXISTS "${BOARD_DIR}/${BOARD}.overlay")
	if("${BOARD_QUALIFIERS}" STREQUAL "/amd_versalnet_rpu/ospi")
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/versalnet_rpu_se7_amd_versalnet_rpu_ospi.overlay")
	else()
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}.overlay")
	endif()
endif()

if(EXISTS "${BOARD_DIR}/${BOARD}_custom.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}_custom.overlay")
endif()
