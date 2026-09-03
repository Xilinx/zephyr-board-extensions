#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0
#

set(XSDB_PDI_PATH ${BOARD_DIR}/support/design_1_wrapper_boot.pdi)
set(XSDB_PLD_PDI_PATH ${BOARD_DIR}/support/design_1_wrapper_pld.pdi)
board_runner_args(xsdb "--pdi=${XSDB_PDI_PATH}" "--param" "pld" "${XSDB_PLD_PDI_PATH}")
message("BOOT PDI: ${XSDB_PDI_PATH}")
message("PLD PDI: ${XSDB_PLD_PDI_PATH}")

include(${ZEPHYR_BASE}/boards/common/xsdb.board.cmake)
