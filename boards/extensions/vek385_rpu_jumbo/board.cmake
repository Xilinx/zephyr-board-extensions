#
# Copyright (c) 2025 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

set(XSDB_PDI_PATH ${BOARD_DIR}/support/vek385_revA_jumbo_combined.pdi)
board_runner_args(xsdb "--pdi=${XSDB_PDI_PATH}")
include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
