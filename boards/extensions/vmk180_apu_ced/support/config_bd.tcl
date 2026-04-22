# Copyright (C) 2026, Advanced Micro Devices, Inc.
# SPDX-License-Identifier: Apache-2.0


proc create_project_1 { parentCell nameHier } {

set parentObj [get_bd_cells $parentCell]

set oldCurInst [current_bd_instance .]

current_bd_instance $parentObj

if {$nameHier ne "" } {

set hier_obj [create_bd_cell -type hier $nameHier]

current_bd_instance $hier_obj

}
set sys_clk0_0 [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:diff_clock_rtl:1.0 sys_clk0_0 ] 

set_property -dict [ list \
CONFIG.FREQ_HZ {200000000} \
] $sys_clk0_0

set CH0_DDR4_0_0 [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:ddr4_rtl:1.0 CH0_DDR4_0_0 ] 

set ::PS_INST versal_cips_0
set versal_cips_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:versal_cips versal_cips_0 ] 

apply_bd_automation -rule xilinx.com:bd_rule:cips -config {board_preset {Yes} configure_noc {None} design_flow {Full System} debug_config {JTAG} mc_type {None} num_mc {1} pl_clocks {None} pl_resets {None}} [get_bd_cells versal_cips_0] 

set_property -dict [ list \
CONFIG.PS_PMC_CONFIG { \
PMC_HSM0_CLOCK_ENABLE 1 \
PMC_HSM1_CLOCK_ENABLE 1 \
PMC_USE_PMC_NOC_AXI0 1 \
PS_GEM0_ROUTE_THROUGH_FPD 1 \
PS_GEM1_ROUTE_THROUGH_FPD 1 \
PS_GEN_IPI0_ENABLE 1 \
PS_GEN_IPI0_MASTER A72 \
PS_GEN_IPI1_ENABLE 1 \
PS_GEN_IPI1_MASTER R5_0 \
PS_GEN_IPI2_ENABLE 1 \
PS_GEN_IPI2_MASTER R5_1 \
PS_GEN_IPI3_ENABLE 1 \
PS_GEN_IPI3_MASTER A72 \
PS_GEN_IPI4_ENABLE 1 \
PS_GEN_IPI4_MASTER A72 \
PS_GEN_IPI5_ENABLE 1 \
PS_GEN_IPI5_MASTER A72 \
PS_GEN_IPI6_ENABLE 1 \
PS_GEN_IPI6_MASTER A72 \
PS_GEN_IPI_PMCNOBUF_ENABLE 1 \
PS_GEN_IPI_PMC_ENABLE 1 \
PS_GEN_IPI_PSM_ENABLE 1 \
PS_LPDMA0_ROUTE_THROUGH_FPD 1 \
PS_LPDMA1_ROUTE_THROUGH_FPD 1 \
PS_LPDMA2_ROUTE_THROUGH_FPD 1 \
PS_LPDMA3_ROUTE_THROUGH_FPD 1 \
PS_LPDMA4_ROUTE_THROUGH_FPD 1 \
PS_LPDMA5_ROUTE_THROUGH_FPD 1 \
PS_LPDMA6_ROUTE_THROUGH_FPD 1 \
PS_LPDMA7_ROUTE_THROUGH_FPD 1 \
PS_NUM_FABRIC_RESETS 4 \
PS_TTC0_PERIPHERAL_ENABLE 1 \
PS_TTC1_PERIPHERAL_ENABLE 1 \
PS_TTC2_PERIPHERAL_ENABLE 1 \
PS_TTC3_PERIPHERAL_ENABLE 1 \
PS_USB_ROUTE_THROUGH_FPD 1 \
PS_USE_FPD_AXI_NOC0 1 \
PS_USE_FPD_AXI_NOC1 1 \
PS_USE_FPD_CCI_NOC 1 \
PS_USE_FPD_CCI_NOC 1 \
PS_USE_FPD_CCI_NOC 1 \
PS_USE_FPD_CCI_NOC 1 \
PS_USE_FPD_CCI_NOC0 1 \
PS_USE_FPD_CCI_NOC1 1 \
PS_USE_FPD_CCI_NOC2 1 \
PS_USE_FPD_CCI_NOC3 1 \
PS_USE_NOC_LPD_AXI0 1 \
PS_USE_PMCPL_CLK0 1 \
PS_WWDT0_CLK { \
{ENABLE 1} \
{IO {APB}} \
} \
PS_WWDT0_PERIPHERAL { \
{ENABLE 1} \
{IO {EMIO}} \
} \
} \
] [get_bd_cells versal_cips_0] 

set ::NOC_INST_1 axi_noc_1
set axi_noc_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_noc axi_noc_1 ]
set_property -dict [ list \
CONFIG.NUM_CLKS {8} \
CONFIG.NUM_MI {0} \
CONFIG.NUM_NMI {0} \
CONFIG.NUM_NSI {0} \
CONFIG.NUM_SI {8} \
] $axi_noc_1 

set_property -dict [ list \
CONFIG.CONTROLLERTYPE {DDR4_SDRAM} \
CONFIG.MC_BA_WIDTH {2} \
CONFIG.MC_BG_WIDTH {2} \
CONFIG.MC_CHAN_REGION0 {DDR_LOW0} \
CONFIG.MC_CHAN_REGION1 {DDR_LOW1} \
CONFIG.MC_COMPONENT_WIDTH {x8} \
CONFIG.MC_DATAWIDTH {64} \
CONFIG.MC_EN_INTR_RESP {FALSE} \
CONFIG.MC_INPUTCLK0_PERIOD {5000} \
CONFIG.MC_INTERLEAVE_SIZE {128} \
CONFIG.MC_MEMORY_DEVICETYPE {UDIMMs} \
CONFIG.MC_MEMORY_SPEEDGRADE {DDR4-3200AA(22-22-22)} \
CONFIG.MC_MEMORY_TIMEPERIOD0 {625} \
CONFIG.MC_NO_CHANNELS {Single} \
CONFIG.MC_OP_TIMEPERIOD0 {None} \
CONFIG.MC_PARITY {false} \
CONFIG.MC_PRE_DEF_ADDR_MAP_SEL {ROW_COLUMN_BANK} \
CONFIG.MC_RANK {1} \
CONFIG.MC_ROWADDRESSWIDTH {16} \
CONFIG.MC_SYSTEM_CLOCK {Differential} \
CONFIG.MC_WRITE_DM_DBI {DM_NO_DBI} \
CONFIG.NUM_MC {1} \
CONFIG.NUM_MCP {4} \
] [get_bd_cells axi_noc_1]

set_property -dict [ list \
CONFIG.MI_SIDEBAND_PINS {} \
] [get_bd_cells axi_noc_1]

set_property -dict [ list \
CONFIG.CATEGORY {ps_nci} \
CONFIG.CONNECTIONS {MC_0 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S00_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_nci} \
CONFIG.CONNECTIONS {MC_1 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S01_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_cci} \
CONFIG.CONNECTIONS {MC_0 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S02_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_cci} \
CONFIG.CONNECTIONS {MC_1 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S03_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_cci} \
CONFIG.CONNECTIONS {MC_2 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S04_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_cci} \
CONFIG.CONNECTIONS {MC_3 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S05_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_rpu} \
CONFIG.CONNECTIONS {MC_2 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S06_AXI]

set_property -dict [ list \
CONFIG.CATEGORY {ps_pmc} \
CONFIG.CONNECTIONS {MC_3 {write_bw {5} read_bw {5}}} \
] [get_bd_intf_pins axi_noc_1/S07_AXI]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S00_AXI} \
] [get_bd_pins axi_noc_1/aclk0]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S01_AXI} \
] [get_bd_pins axi_noc_1/aclk1]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S02_AXI} \
] [get_bd_pins axi_noc_1/aclk2]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S03_AXI} \
] [get_bd_pins axi_noc_1/aclk3]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S04_AXI} \
] [get_bd_pins axi_noc_1/aclk4]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S05_AXI} \
] [get_bd_pins axi_noc_1/aclk5]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S06_AXI} \
] [get_bd_pins axi_noc_1/aclk6]

set_property -dict [ list \
CONFIG.ASSOCIATED_BUSIF {S07_AXI} \
] [get_bd_pins axi_noc_1/aclk7]

connect_bd_intf_net -intf_net versal_cips_0_FPD_AXI_NOC_0_axi_noc_1_S00_AXI [get_bd_intf_pins versal_cips_0/FPD_AXI_NOC_0] [get_bd_intf_pins axi_noc_1/S00_AXI]
connect_bd_intf_net -intf_net versal_cips_0_FPD_AXI_NOC_1_axi_noc_1_S01_AXI [get_bd_intf_pins versal_cips_0/FPD_AXI_NOC_1] [get_bd_intf_pins axi_noc_1/S01_AXI]
connect_bd_intf_net -intf_net versal_cips_0_FPD_CCI_NOC_0_axi_noc_1_S02_AXI [get_bd_intf_pins versal_cips_0/FPD_CCI_NOC_0] [get_bd_intf_pins axi_noc_1/S02_AXI]
connect_bd_intf_net -intf_net versal_cips_0_FPD_CCI_NOC_1_axi_noc_1_S03_AXI [get_bd_intf_pins versal_cips_0/FPD_CCI_NOC_1] [get_bd_intf_pins axi_noc_1/S03_AXI]
connect_bd_intf_net -intf_net versal_cips_0_FPD_CCI_NOC_2_axi_noc_1_S04_AXI [get_bd_intf_pins versal_cips_0/FPD_CCI_NOC_2] [get_bd_intf_pins axi_noc_1/S04_AXI]
connect_bd_intf_net -intf_net versal_cips_0_FPD_CCI_NOC_3_axi_noc_1_S05_AXI [get_bd_intf_pins versal_cips_0/FPD_CCI_NOC_3] [get_bd_intf_pins axi_noc_1/S05_AXI]
connect_bd_intf_net -intf_net versal_cips_0_LPD_AXI_NOC_0_axi_noc_1_S06_AXI [get_bd_intf_pins versal_cips_0/LPD_AXI_NOC_0] [get_bd_intf_pins axi_noc_1/S06_AXI]
connect_bd_intf_net -intf_net versal_cips_0_PMC_NOC_AXI_0_axi_noc_1_S07_AXI [get_bd_intf_pins versal_cips_0/PMC_NOC_AXI_0] [get_bd_intf_pins axi_noc_1/S07_AXI]
connect_bd_net -net versal_cips_0_fpd_axi_noc_axi0_clk_axi_noc_1_aclk0 [get_bd_pins versal_cips_0/fpd_axi_noc_axi0_clk] [get_bd_pins axi_noc_1/aclk0]
connect_bd_net -net versal_cips_0_fpd_axi_noc_axi1_clk_axi_noc_1_aclk1 [get_bd_pins versal_cips_0/fpd_axi_noc_axi1_clk] [get_bd_pins axi_noc_1/aclk1]
connect_bd_net -net versal_cips_0_fpd_cci_noc_axi0_clk_axi_noc_1_aclk2 [get_bd_pins versal_cips_0/fpd_cci_noc_axi0_clk] [get_bd_pins axi_noc_1/aclk2]
connect_bd_net -net versal_cips_0_fpd_cci_noc_axi1_clk_axi_noc_1_aclk3 [get_bd_pins versal_cips_0/fpd_cci_noc_axi1_clk] [get_bd_pins axi_noc_1/aclk3]
connect_bd_net -net versal_cips_0_fpd_cci_noc_axi2_clk_axi_noc_1_aclk4 [get_bd_pins versal_cips_0/fpd_cci_noc_axi2_clk] [get_bd_pins axi_noc_1/aclk4]
connect_bd_net -net versal_cips_0_fpd_cci_noc_axi3_clk_axi_noc_1_aclk5 [get_bd_pins versal_cips_0/fpd_cci_noc_axi3_clk] [get_bd_pins axi_noc_1/aclk5]
connect_bd_net -net versal_cips_0_lpd_axi_noc_clk_axi_noc_1_aclk6 [get_bd_pins versal_cips_0/lpd_axi_noc_clk] [get_bd_pins axi_noc_1/aclk6]
connect_bd_net -net versal_cips_0_pmc_axi_noc_axi0_clk_axi_noc_1_aclk7 [get_bd_pins versal_cips_0/pmc_axi_noc_axi0_clk] [get_bd_pins axi_noc_1/aclk7]
connect_bd_intf_net -intf_net axi_noc_1_CH0_DDR4_0_CH0_DDR4_0_0_CH0_DDR4_0_0 [get_bd_intf_pins axi_noc_1/CH0_DDR4_0] [get_bd_intf_ports CH0_DDR4_0_0]
connect_bd_intf_net -intf_net sys_clk0_0_sys_clk0_0_axi_noc_1_sys_clk0 [get_bd_intf_ports sys_clk0_0] [get_bd_intf_pins axi_noc_1/sys_clk0]

current_bd_instance $oldCurInst

}

create_project_1 "" ""

