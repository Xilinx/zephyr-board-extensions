#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

if(EXISTS "${BOARD_DIR}/${BOARD}.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}.overlay")
endif()

# The axi_iic variant defines its EEPROM targets (on the AXI IIC loopback) in
# its generated devicetree, so the Cadence PS-I2C custom overlay must not also
# be applied there - it would duplicate the eeprom0/eeprom1 labels. Apply the
# custom overlay only for the base board.
if(NOT "${BOARD_QUALIFIERS}" STREQUAL "/amd_versal2_rpu/axi_iic")
	if(EXISTS "${BOARD_DIR}/${BOARD}_custom.overlay")
		list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}_custom.overlay")
	endif()
endif()
