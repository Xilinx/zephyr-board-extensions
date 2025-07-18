#
# Copyright (c) 2025 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

set(XSDB_PDI_PATH ${BOARD_DIR}/support/vek385_base_boot.pdi)
set(XSDB_BL31_PATH ${BOARD_DIR}/support/bl31.elf)
set(XSDB_DTB_PATH ${BOARD_DIR}/support/system.dtb)
board_runner_args(xsdb "--pdi=${XSDB_PDI_PATH}" "--bl31=${XSDB_BL31_PATH}"
		  "--system-dtb=${XSDB_DTB_PATH}")
include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
