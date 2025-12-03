# Copyright (c) 2022 Linaro.
#
# SPDX-License-Identifier: Apache-2.0
set(XSDB_BIT_PATH ${BOARD_DIR}/support/zynqmp.kv260.bit)
set(XSDB_FSBL_PATH ${BOARD_DIR}/support/kv260.fsbl.r5.elf)
board_runner_args(xsdb "--bitstream=${XSDB_BIT_PATH}" "--fsbl=${XSDB_FSBL_PATH}")
include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
