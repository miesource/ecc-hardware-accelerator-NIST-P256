# ECC Hardware Accelerator NIST P-256

## Overview
This project implements an Elliptic Curve Cryptography (ECC) hardware accelerator for the NIST P-256. It targets the Kria K26 (XCK26) and AXI4-Lite wrapped.

## Hardware Setup
![Hardware Setup](hardware.png)

## Simulation Results
![Simulation Results](simulation_results_1.png)
![Simulation Results](simulation_results_2.png)
![Simulation Results](simulation_results_3.png)

## Deployment
``` powershell
scp build/axi_lite_ecc_wrapper.bit build/axi_lite_ecc_wrapper.hwh ubuntu@192.168.137.50:~/
scp -r project/verify ubuntu@192.168.137.50:~/
ssh ubuntu@192.168.137.50
```
``` bash
mv ~/axi_lite_ecc_wrapper.bit ~/axi_lite_ecc_wrapper.hwh ~/verify/
cd ~/verify
sudo PATH="/usr/local/share/pynq-venv/bin:$PATH" XILINX_XRT=/usr \
  /usr/local/share/pynq-venv/bin/python3 verify.py axi_lite_ecc_wrapper.bit
```

## Hardware Results
![Hardware Results](hardware_results.png)

## Implementation Summary
* **Device Details:** XCK26-SFVC784-2LV-C device with a 100 MHz system clock.
* **Timing Performance:** Worst negative slack (WNS) of 0.072 ns.
* **Resource Utilization:** 45,966 LUTs (39.25%) and 35,561 slice registers (15.18%).
* **Power Consumption:** Total on-chip power is 3.525 W with a junction temperature of 33.2°C.


## License

[Apache 2.0](LICENSE)