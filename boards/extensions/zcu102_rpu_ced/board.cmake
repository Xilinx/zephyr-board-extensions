# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0

set(XSDB_BITSTREAM_PATH ${BOARD_DIR}/support/project_1.bit)
set(XSDB_FSBL_PATH ${BOARD_DIR}/support/zynqmp_fsbl.elf)
board_runner_args(xsdb "--bitstream=${XSDB_BITSTREAM_PATH}")
board_runner_args(xsdb "--fsbl=${XSDB_FSBL_PATH}")
message("BITSTREAM: ${XSDB_BITSTREAM_PATH}")

include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
