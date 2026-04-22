#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

if(EXISTS "${BOARD_DIR}/${BOARD}.overlay")
	if("${BOARD_QUALIFIERS}" STREQUAL "/amd_versalnet_rpu/i2c_slave_10bit")
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/versalnet_rpu_se9_jumbo_i2c_slave_10bit.overlay")
	else()
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}.overlay")
	endif()
endif()

if(EXISTS "${BOARD_DIR}/${BOARD}_custom.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}_custom.overlay")
endif()
