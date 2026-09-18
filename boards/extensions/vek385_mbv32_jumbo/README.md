## DESIGN
- The design has an axi-gpio channel 0 pin 0(output) wired to channel 0 pin 1(input).
- IPI-2 loopback for mailbox driver testing.
- AXI UARTLite + SBSA UART for console and communication.
- AXI Timer for system tick and counter.
- Target Board: VEK385 MicroBlaze V32 (Jumbo configuration)

## Supported Drivers
- UART (SBSA UART + AXI UARTLite)
- GPIO (AXI GPIO)
- MBOX (IPI Mailbox)
- Timer/Counter (AXI Timer)

## Test-specific Overlays

Test-specific overlays are provided for features that are not needed by all
tests. Append them at build time using `-DEXTRA_DTC_OVERLAY_FILE`:

| Overlay | Description |
|---------|-------------|
| `vek385_mbv32_jumbo_uart.overlay` | Selects `axi_uartlite_0` as `zephyr,console` and `zephyr,shell-uart` |

Example:

```bash
west build -p -b vek385_mbv32_jumbo tests/drivers/uart/uart_basic_api/ -- \
    -DEXTRA_DTC_OVERLAY_FILE="${BOARD_ROOT}/boards/extensions/vek385_mbv32_jumbo/vek385_mbv32_jumbo_uart.overlay"
```

## Tests

### Sanity
- drivers.console.uart
  - west build -p -b vek385_mbv32_jumbo tests/drivers/console/hello_world
- drivers.uart.uart_basic_api (requires uart overlay)
  - west build -p -b vek385_mbv32_jumbo tests/drivers/uart/uart_basic_api/ -- -DEXTRA_DTC_OVERLAY_FILE="${BOARD_ROOT}/boards/extensions/vek385_mbv32_jumbo/vek385_mbv32_jumbo_uart.overlay"
- drivers.gpio.gpio_basic_api
  - west build -p -b vek385_mbv32_jumbo tests/drivers/gpio/gpio_basic_api/
- kernel.common
  - west build -p -b vek385_mbv32_jumbo tests/kernel/common/
- kernel.timer.monotonic
  - west build -p -b vek385_mbv32_jumbo tests/kernel/timer/timer_monotonic/

### System
- drivers.gpio.2pin
  - west build -p -b vek385_mbv32_jumbo tests/drivers/gpio/gpio_basic_api/
  - Uses axi_gpio_1 pins 0 (output) and 1 (input) with interrupts connected
    via axi_intc (IRQ 4)
- sample.drivers.mbox (IPI-2 loopback)
  - west build -p -b vek385_mbv32_jumbo samples/drivers/mbox/
- sample.drivers.mbox_data.real_hw (IPI-2 loopback)
  - west build -p -b vek385_mbv32_jumbo samples/drivers/mbox_data/
- kernel.threads.apis
  - west build -p -b vek385_mbv32_jumbo tests/kernel/threads/thread_apis/
- kernel.timer.timepoints
  - west build -p -b vek385_mbv32_jumbo tests/kernel/timer/timepoints/
- kernel.timer.timer
  - west build -p -b vek385_mbv32_jumbo tests/kernel/timer/timer_behavior/

### Performance
- benchmark.kernel.core
  - west build -p -b vek385_mbv32_jumbo tests/benchmarks/sys_kernel/
- benchmark.kernel.latency
  - west build -p -b vek385_mbv32_jumbo tests/benchmarks/latency_measure/
