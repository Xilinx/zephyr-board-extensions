## DESIGN
- The design has I3C0 enabled with the on-board LSM6DSO IMU as an I3C target

## Tests
- Zephyr sample sensor.lsm6dso_i2c_on_i3c
- Build cmd
  - west build -p -b versalnet_rpu_se9_jumbo samples/sensor/lsm6dso_i2c_on_i3c

## Hardware setup
- Hardware setup is provided on xhd-tenzing2-36 for given sensor testing
