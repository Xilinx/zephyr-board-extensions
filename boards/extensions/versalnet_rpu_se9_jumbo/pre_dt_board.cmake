#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

if(EXISTS "${BOARD_DIR}/${BOARD}.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}.overlay")
endif()

if(EXISTS "${BOARD_DIR}/${BOARD}_custom.overlay")
	list(APPEND EXTRA_DTC_OVERLAY_FILE "${BOARD_DIR}/${BOARD}_custom.overlay")
endif()
