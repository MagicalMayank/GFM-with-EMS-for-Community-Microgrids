# Microgrid Block-Diagram Architecture (`Simulink_Model`)

> **Implementation Note:** All executable simulations in this repository are implemented as modular, toolbox-free MATLAB `.m` scripts in [`MATLAB_Scripts/`](../MATLAB_Scripts/) rather than a binary `.slx` file, ensuring full compatibility across MATLAB installations without requiring Simulink or Simscape Electrical toolboxes. This document specifies the equivalent subsystem block diagram, signals, and equations if implemented in Simulink.

---

## High-Level Subsystem Block Diagram

```text
+--------------------+     P_pv(t)
| Disturbance        |-------------------+
| Profiles           |     P_L0(t), Q_L0 |     +-----------------------------+
| (disturbance_      |-------------------+---> | AC Microgrid Bus &          |
|  scenarios.m)      |                         | Frequency/Voltage-Sensitive |
+--------------------+                         | Load Model                  |
                                               | P_load(f,V), Q_load(f,V)    |
                                               +--------------+--------------+
                                                              | P_inv_req, Q_inv
                                                              v
+--------------------+     P_inv_actual        +-----------------------------+
| Battery Energy     | <---------------------> | Battery Constraints &       |
| Storage (SOC)      |     P_bat, SOC          | BMS Derating Model          |
| (battery_model.m)  |                         | (SOC_min=20%, SOC_max=90%)  |
+--------------------+                         +--------------+--------------+
                                                              | P_unserved
                                                              v
+--------------------+     d_omega_pu, d_V_pu  +-----------------------------+
| Microgrid Bus      | <---------------------- | GFM Inverter Control        |
| Frequency & Voltage|                         | - Case A: droop_controller  |
| f(t), V(t), RoCoF  | ----------------------> | - Case B: virtual_inertia_  |
+--------------------+     P_inv_req, Q_inv    |           controller        |
                                               +-----------------------------+
```

---

## Subsystem Descriptions and Signals

| Subsystem | MATLAB Equivalent | Input Signals | Output Signals | Core Function |
| :--- | :--- | :--- | :--- | :--- |
| **Disturbance Generator** | [`disturbance_scenarios.m`](../MATLAB_Scripts/disturbance_scenarios.m) | Simulation time `t` | `P_pv_kW`, `P_load0_kW`, `Q_load0_kvar`, `SOC_init` | Generates repeatable step profiles for Scenarios 1–4. |
| **AC Bus & Load Model** | [`microgrid_model.m`](../MATLAB_Scripts/microgrid_model.m) | `P_load0_kW`, `Q_load0_kvar`, `P_pv_kW`, `d_omega_pu`, `d_V_pu` | `P_inv_req_kW`, `Q_inv_kvar` | Computes linear frequency/voltage-sensitive load demand and net inverter power request. |
| **BESS & BMS Constraints** | [`battery_model.m`](../MATLAB_Scripts/battery_model.m) | `SOC(k)`, `P_inv_req_kW` | `SOC(k+1)`, `P_bat_kW`, `P_inv_actual_kW`, `limit_hit` | Applies inverter/battery efficiencies, BMS low/high-SOC derating, and hard `[20%, 90%]` SOC bounds. |
| **Case A: Conventional Droop** | [`droop_controller.m`](../MATLAB_Scripts/droop_controller.m) | `P_inv_req_pu`, `Q_inv_pu`, `P_deficit_pu` | `d_omega_pu`, `d_V_pu` | First-order power measurement filters (`tau_p = tau_q = 0.03 s`) driving `P-f` and `Q-V` droop laws. |
| **Case B: Virtual Inertia** | [`virtual_inertia_controller.m`](../MATLAB_Scripts/virtual_inertia_controller.m) | `P_inv_req_pu`, `Q_inv_pu`, `P_deficit_pu` | `d_omega_pu`, `d_V_pu` | Swing-equation integrator (`M_virt = 6.0 s`, `D_eff = 25.0 pu/pu`) paired with `Q-V` droop. |
| **Metrics & Visualization** | [`performance_metrics.m`](../MATLAB_Scripts/performance_metrics.m), [`plot_results.m`](../MATLAB_Scripts/plot_results.m) | `sim_out` struct | CSVs in `Results/`, PNGs in `Figures/` | Computes `df_max`, `RoCoF`, settling times, `dV_max`, SOC metrics, and publication plots. |
