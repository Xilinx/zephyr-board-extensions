#
# Copyright (c) 2024 - 2025 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

set(XSDB_BITSTREAM_PATH ${BOARD_DIR}/support/mb_preset_wrapper.bit)
board_runner_args(xsdb "--bitstream" "${XSDB_BITSTREAM_PATH}")
message("BITSTREAM: ${XSDB_BITSTREAM_PATH}")


include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
