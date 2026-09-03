#!/bin/bash
# Copyright (C) 2026, Advanced Micro Devices, Inc.
# SPDX-License-Identifier: Apache-2.0
# Serial PTY script for Zephyr twister
# Connects to hardware server via SSH and forwards serial console output
#
# Board configuration is determined from environment variables:
#   TWISTER_PLATFORM - Platform/board name (set by twister)
#   SERIAL_PORT      - Override serial port name
#   SERIAL_BAUD      - Override baud rate

# Extract hostname from HW_SERVER_URL (strip port if present)
HW_SERVER_FULL="${HW_SERVER_URL}"
HW_SERVER_HOST="${HW_SERVER_FULL%%:*}"

# ============================================================================
# Board-Specific Serial Configuration
# ============================================================================
# Define serial port and baud rate for each board
# Add your boards here following the same pattern:

configure_board_serial() {
    local board="$1"
    
    case "${board}" in
        # Xilinx/AMD FPGA Boards - All using com0 @ 115200
        kcu105_mbv32_ced/mbv32)
            SERIAL_PORT="serial"
            BAUDRATE="115200"
            ;;
        
        kcu105_mbv32_jumbo/mbv32)
            SERIAL_PORT="com1"
            BAUDRATE="115200"
            ;;
        
        scu35_mbv32_ced/mbv32)
            SERIAL_PORT="serial"
            BAUDRATE="115200"
            ;;
        
        sp701_mbv32/mbv32)
            SERIAL_PORT="serial"
            BAUDRATE="115200"
            ;;
        
        # Versal Boards - APU variants
        vek385_apu_ced/amd_versal2_apu)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;
        
        versalnet_apu_se9)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;
        
        # Versal Boards - RPU variants
        vek385_rpu_ced)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;

        vek385_revb_rpu_ced/amd_versal2_rpu)
            SERIAL_PORT="com1"
            BAUDRATE="115200"
            ;;

        vek385_revb_apu_ced/amd_versal2_apu)
            SERIAL_PORT="com1"
            BAUDRATE="115200"
            ;;

        vek385_revb_apu_ced/amd_versal2_apu/smp)
            SERIAL_PORT="com1"
            BAUDRATE="115200"
            ;;

        versalnet_rpu_se7)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;
        
        versalnet_rpu_se9)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;
        
        scu200_mbv32_ced)
            SERIAL_PORT="com0"
            BAUDRATE="115200"
            ;;

        vek385_mbv32_jumbo/mbv32)
            SERIAL_PORT="com3"
            BAUDRATE="115200"
            ;;

        # Default configuration for unknown boards
        *)
            SERIAL_PORT="${SERIAL_PORT:-com0}"
            BAUDRATE="${SERIAL_BAUD:-115200}"
            echo "Warning: Board '${board}' not configured, using defaults: ${SERIAL_PORT} @ ${BAUDRATE}" >&2
            ;;
    esac
    
    echo "Board: ${board} -> Serial Port: ${SERIAL_PORT} @ ${BAUDRATE} baud" >&2
}

# Get board name from TWISTER_PLATFORM environment variable (set by twister)
BOARD_NAME="${TWISTER_PLATFORM:-unknown}"

# Apply board-specific configuration (can be overridden by env vars)
if [ -z "${SERIAL_PORT}" ] || [ -z "${SERIAL_BAUD}" ]; then
    configure_board_serial "${BOARD_NAME}"
else
    # Use environment variables if explicitly set
    SERIAL_PORT="${SERIAL_PORT}"
    BAUDRATE="${SERIAL_BAUD}"
    echo "Using environment config: ${SERIAL_PORT} @ ${BAUDRATE} baud" >&2
fi

# Setup directory for systest configuration files on remote host
# Use /tmp on the remote server with unique filename to avoid conflicts
SHARED_DIR="/tmp"

# Create unique filenames to avoid conflicts between concurrent runs
SYSTEST_TARGET="${SHARED_DIR}/systest_target_${USER}_$$.systest"

# Reconnection loop to handle temporary disconnections
while true; do
    # Create the systest target configuration on the remote server via SSH
    ssh "${HW_SERVER_HOST}" "cat > ${SYSTEST_TARGET}" <<TARGETEOF
${SERIAL_PORT} baud=${BAUDRATE}
connect ${SERIAL_PORT}
TARGETEOF
    
    # Connect to systest-client via SSH and run it with the configuration file
    ssh "${HW_SERVER_HOST}" "cd /opt/systest/common/bin/ && ./systest-client ${SYSTEST_TARGET}"
    
    EXIT_CODE=$?
    
    # Exit cleanly if terminated by signal (from twister)
    if [ $EXIT_CODE -eq 143 ] || [ $EXIT_CODE -eq 130 ]; then
        # Clean up the remote configuration file
        ssh "${HW_SERVER_HOST}" "rm -f ${SYSTEST_TARGET}" 2>/dev/null
        exit 0
    fi
    
    # Otherwise reconnect after brief delay
    echo "Reconnecting to systest-client..." >&2
    sleep 1
done

