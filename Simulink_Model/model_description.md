# Simulink Model Specification (`Simulink_Model`)

This directory contains the executable Simulink implementation ([`microgrid_model.slx`](microgrid_model.slx)), its programmatic builder & verification script ([`build_simulink_model.m`](build_simulink_model.m)), and exported subsystem block diagrams.

* **Solver:** Fixed-step `ode1` (Forward Euler), `dt = 0.005 s`, matching [`MATLAB_Scripts/microgrid_model.m`](../MATLAB_Scripts/microgrid_model.m) (`max |df| = 4.9738e-14 Hz`, `max |dV| = 5.1159e-13 V`, `max |dSOC| = 5.5511e-16` on Scenario 1).
* **Controller Selector:** Set workspace variable `ctrl_mode = 1` for **Case A (Conventional Droop)** or `ctrl_mode = 2` for **Case B (Droop + Virtual Inertia)**.

---

## 1. Top-Level Microgrid Diagram

<p align="center">
  <img src="simulink_top_level.png" alt="Simulink Top-Level Microgrid Model" width="95%"/>
</p>

## 2. Subsystem Block Diagrams

| AC Bus & Frequency/Voltage-Sensitive Load | Battery & BMS SOC Constraints |
| :---: | :---: |
| <img src="simulink_ac_bus_load.png" alt="AC Bus Load Subsystem" width="100%"/> | <img src="simulink_battery_soc.png" alt="Battery and BMS SOC Subsystem" width="100%"/> |

| Case A: Conventional Droop Controller | Case B: Virtual Inertia Controller |
| :---: | :---: |
| <img src="simulink_case_a_droop.png" alt="Case A Droop Subsystem" width="100%"/> | <img src="simulink_case_b_virtual_inertia.png" alt="Case B Virtual Inertia Subsystem" width="100%"/> |

---

## 3. Subsystem Signals & Functions

| Subsystem | Input Signals | Output Signals | Function |
| :--- | :--- | :--- | :--- |
| **`Disturbance_Scenarios`** | Simulation time (`Step` blocks) | `P_pv_kW`, `P_load0_kW`, `Q_load0_kvar` | Generates baseline disturbance step (`+25 kW`, `+12 kvar` at `t = 5 s`). |
| **`AC_Bus_Load_Model`** | `P_pv_kW`, `P_load0_kW`, `Q_load0_kvar`, `d_omega_pu`, `d_V_pu` | `P_inv_req_kW`, `Q_inv_kvar` | Computes load sensitivity (`K_pf, K_pv, K_qf, K_qv`) and net inverter demand. |
| **`Battery_and_BMS_SOC`** | `P_inv_req_kW` | `P_bat_kW`, `P_inv_actual_kW`, `SOC`, `P_unserved_kW` | Enforces inverter/battery efficiencies, BMS derating (`22%`/`88%`), and `[20%, 90%]` SOC limits. |
| **`Case_A_Droop_Controller`** | `P_inv_pu`, `Q_inv_pu`, `P_deficit_pu` | `d_omega_pu`, `d_V_pu` | Filtered `P-f` and `Q-V` droop (`tau_p = tau_q = 0.03 s`) + deficit collapse dynamics. |
| **`Case_B_Virtual_Inertia_Controller`** | `P_inv_pu`, `Q_inv_pu`, `P_deficit_pu` | `d_omega_pu`, `d_V_pu` | Swing-equation integrator (`M_virt = 6.0 s`, `D_eff_pu = 25.0 pu/pu`) + shared `Q-V` droop. |

## 4. How to Run or Rebuild

```matlab
cd('Simulink_Model');
build_simulink_model   % Rebuilds microgrid_model.slx, verifies Case A & B, and exports PNGs
```
*(Note: Keep `MATLAB_Scripts/` off the active path while simulating `microgrid_model.slx` so `microgrid_model.m` and `microgrid_model.slx` do not shadow each other.)*
