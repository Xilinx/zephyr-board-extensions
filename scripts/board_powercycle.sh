#!/usr/bin/expect -f
# Copyright (C) 2026, Advanced Micro Devices, Inc.
# SPDX-License-Identifier: Apache-2.0
# Power cycle script using expect
# Waits for systest prompt between commands

set timeout 120

# Get environment variables
set hw_server $env(HW_SERVER_URL)
set user $env(USER)

# Extract hostname from HW_SERVER_URL
regexp {^([^:]+)} $hw_server match host

set client_path "/opt/systest/common/bin/systest-client"
set systest_prompt "# "

puts stderr "Power cycling via $user@$host..."

# SSH to the remote host
spawn ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no $user@$host

# Wait for shell prompt (tcsh uses %, bash uses $, some use >)
expect {
    -re {[%$>] } { }
    timeout { 
        puts stderr "ERROR: Timeout waiting for shell prompt"
        exit 1
    }
}

puts stderr "Connected, starting systest-client..."

# Start systest-client
send "$client_path\r"

# Wait for systest prompt
expect {
    $systest_prompt { }
    timeout { 
        puts stderr "ERROR: Timeout waiting for systest prompt"
        exit 1
    }
}

puts stderr "Executing power 0..."

# Send power 0 command
send "power 0\r"

# Wait for systest prompt again
expect {
    $systest_prompt { }
    timeout { 
        puts stderr "ERROR: Timeout after power 0"
        exit 1
    }
}

puts stderr "Executing power 1..."

# Send power 1 command
send "power 1\r"

# Wait for systest prompt again
expect {
    $systest_prompt { }
    timeout { 
        puts stderr "ERROR: Timeout after power 1"
        exit 1
    }
}

puts stderr "Exiting systest-client..."

# Exit systest-client
send "exit\r"

# Wait for shell prompt
expect {
    -re {[%$>] } { }
    timeout { }
}

# Exit SSH
send "exit\r"

expect eof

puts stderr "Power cycle completed successfully"
exit 0
