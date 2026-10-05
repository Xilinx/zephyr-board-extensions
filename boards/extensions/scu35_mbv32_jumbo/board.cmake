#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

set(XSDB_PDI_PATH ${BOARD_DIR}/support/design_1_wrapper.pdi)
board_runner_args(xsdb "--pdi=${XSDB_PDI_PATH}")
message("PDI: ${XSDB_PDI_PATH}")

include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
