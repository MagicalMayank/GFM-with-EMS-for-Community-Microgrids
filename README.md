<div align="center">

# Simulation and Performance Analysis of Conventional Droop Control and Virtual Inertia-Based Control in a Battery-Supported Islanded Microgrid

**An Undergraduate Power Systems Research Simulation Study**

![Status](https://img.shields.io/badge/Research%20Status-Ongoing%20%26%20Actively%20Updated-0F766E?style=flat-square)
![MATLAB](https://img.shields.io/badge/MATLAB%20%26%20Simulink-R2025a-0076A8?style=flat-square)
![Python](https://img.shields.io/badge/Verification-Python%203.10%2B-3776AB?style=flat-square)
![System](https://img.shields.io/badge/Microgrid-100%20kVA%20%7C%2050%20Hz%20%7C%20400%20V-2E8B57?style=flat-square)
![BESS](https://img.shields.io/badge/BESS-50%20kWh%20%7C%20SOC%2020%E2%80%9390%25-D97706?style=flat-square)
![Report](https://img.shields.io/badge/Technical%20Report-PDF%20Available-B91C1C?style=flat-square)

[Abstract](#abstract) • [Architecture](#1-system-architecture) • [Simulink Diagrams](#2-simulink-implementation--block-diagrams) • [Control & Math](#3-control-topologies--mathematical-formulation) • [Scenarios](#4-simulation-scenarios--validation) • [Results](#5-simulation-results--visualizations) • [Comparison](#6-quantitative-performance-comparison) • [Ongoing Work](#7-preliminary-findings-limitations--ongoing-research) • [How to Run](#8-how-to-run) • [Report](Report/project_report.pdf)

</div>

> [!NOTE]
> **Ongoing Research Project:** This repository documents an **active, ongoing undergraduate research project** on Grid-Forming (GFM) control and Energy Management Systems (EMS) for community microgrids. Code, Simulink models, scenarios, and analyses will continue to be updated as research progresses (e.g., secondary restoration, SOC-adaptive inertia, and multi-inverter EMS coordination).

---

## Abstract

As inverter-based renewable energy resources displace conventional synchronous generators, islanded microgrids lose natural rotational inertia, exposing autonomous buses to steep **Rates of Change of Frequency (RoCoF)** and rapid frequency excursions during load or generation disturbances. This ongoing simulation study establishes a reproducible, averaged electromechanical framework in **MATLAB & Simulink R2025a**—independently verified in **Python** (maximum numerical discrepancy `3.947e-12`)—to compare **Conventional Droop Control (Case A)** against **Droop Control Augmented with Virtual Inertia (Case B)** in a battery-supported `100 kVA`, `50 Hz`, `400 V` islanded AC microgrid.

Using identical steady-state droop slopes (`4%` active, `5%` reactive) and identical disturbance profiles across four baseline scenarios, results show that adding virtual inertia ($H_{\text{virt}} = 3.0\text{ s}$) reduces peak $|\text{RoCoF}|$ by **86.47%–86.48%** (e.g., from `15.231 Hz/s` to `2.060 Hz/s` during a `+25 kW` load step). However, this transient stiffness introduces clear engineering trade-offs: steady-state settling time increases from `0.085–0.095 s` to `0.740–0.785 s`, and frequency-sensitive loads draw slightly more transient energy (`+0.00004` to `+0.00005 kWh`) from the battery. Furthermore, low State-of-Charge (SOC) testing (`21.5%` initial SOC) confirms that once Battery Management System (BMS) power derating activates near the `20%` SOC floor, virtual inertia cannot compensate for energy exhaustion and frequency support collapses under both controllers.

> **Scope Note:** Current results represent an averaged RMS electromechanical simulation study (not hardware-in-the-loop or semiconductor switching validation). Full baseline derivations and discussion are documented in [Report/project_report.pdf](Report/project_report.pdf).

### Research Questions Investigated
1. **Primary:** How does virtual inertia-based control compare with conventional droop control in maintaining frequency and voltage stability during disturbances in an islanded microgrid?
2. How does a sudden load increase affect frequency, voltage, and battery power?
3. How does a sudden solar PV reduction affect active power sharing and frequency?
4. How does virtual inertia affect Rate of Change of Frequency ($\text{RoCoF} = df/dt$)?
5. How does initial battery SOC constrain available frequency support?
6. What physical trade-offs emerge between frequency stiffness, settling speed, and battery energy utilization?

---

## 1. System Architecture

The islanded AC microgrid is modeled as a balanced single-bus network (`100 kVA` base, `50 Hz`, `400 V` line-to-line RMS) powered by a profile-driven Solar PV source and a `50 kWh` Battery Energy Storage System (BESS) interfaced through a **Grid-Forming (GFM)** inverter.

```mermaid
flowchart LR
    PV["Solar PV Array<br/>(Profile-Driven Active Source,<br/>Unity PF)"] -->|"P_pv (kW)"| BUS(("AC Microgrid Bus<br/>f_nom = 50 Hz<br/>V_nom = 400 V"))
    BESS["Battery Energy Storage<br/>(50 kWh, +100/-80 kW,<br/>SOC in 20%-90%, BMS Derating)"] <-->|"P_bat (DC, kW)<br/>eta_bat = 0.95"| INV["Grid-Forming Inverter<br/>(Averaged RMS Model,<br/>eta_inv = 0.96)"]
    INV <-->|"P_inv (kW), Q_inv (kvar)"| BUS
    BUS -->|"P_load(f,V), Q_load(f,V)"| LOAD["Local Electrical Load<br/>(K_pf=1.0, K_pv=0.5,<br/>K_qf=0.5, K_qv=1.5)"]
    BUS -.->|"Measured P_inv_req, Q_inv,<br/>P_unserved"| CTRL["Inverter Control System<br/>Case A: Conventional Droop<br/>Case B: Droop + Virtual Inertia"]
    CTRL -.->|"Frequency & Voltage Refs<br/>(delta_omega_pu, delta_V_pu)"| INV
```

<p align="center"><em>Diagram 1: Power flow and measurement-control topology of the battery-supported islanded AC microgrid.</em></p>

### Subsystem Summary

| Component | MATLAB / Simulink Implementation | Key Assumptions & Engineering Role |
| :--- | :--- | :--- |
| **Solar PV Source** | [`disturbance_scenarios.m`](MATLAB_Scripts/disturbance_scenarios.m) | Profile-driven active power injection ($Q_{\text{pv}} = 0$); enables repeatable step irradiance drops. |
| **BESS & BMS** | [`battery_model.m`](MATLAB_Scripts/battery_model.m) | Discrete energy-balance SOC tracking with piecewise-linear power derating below `22%` / above `88%` SOC. |
| **GFM Inverter** | [`microgrid_model.m`](MATLAB_Scripts/microgrid_model.m) / [`microgrid_model.slx`](Simulink_Model/microgrid_model.slx) | Averaged electromechanical representation ($\eta_{\text{inv}} = 0.96$) establishing bus $f$ and $V$. |
| **Local AC Load** | [`microgrid_model.m`](MATLAB_Scripts/microgrid_model.m) | Linearized frequency- and voltage-dependent load model representing aggregate resistive/motor demand. |
| **Primary Controllers** | [`droop_controller.m`](MATLAB_Scripts/droop_controller.m), [`virtual_inertia_controller.m`](MATLAB_Scripts/virtual_inertia_controller.m) | Case A vs. Case B sharing identical steady-state droop gains ($m_p = 0.04$, $n_q = 0.05$). |

---

## 2. Simulink Implementation & Block Diagrams

In addition to modular MATLAB `.m` scripts, the full microgrid is implemented as an executable Simulink model ([`Simulink_Model/microgrid_model.slx`](Simulink_Model/microgrid_model.slx)) using `ode1` (Forward Euler, `dt = 0.005 s`). Cross-checking Simulink against [`MATLAB_Scripts/microgrid_model.m`](MATLAB_Scripts/microgrid_model.m) on Scenario 1 confirms machine-precision agreement (`max |df| = 4.9738e-14 Hz`, `max |dV| = 5.1159e-13 V`, `max |dSOC| = 5.5511e-16`). See [`Simulink_Model/model_description.md`](Simulink_Model/model_description.md) for signal tables.

<p align="center">
  <img src="Simulink_Model/simulink_top_level.png" alt="Simulink Top-Level Microgrid Model" width="95%"/>
</p>
<p align="center"><em>Diagram 2: Top-level Simulink model (microgrid_model.slx) showing disturbance inputs, AC bus load model, BMS/SOC subsystem, and switchable Case A / Case B controllers.</em></p>

| Case A: Conventional Droop Subsystem | Case B: Virtual Inertia Subsystem |
| :---: | :---: |
| <img src="Simulink_Model/simulink_case_a_droop.png" alt="Simulink Case A Droop Controller" width="100%"/> | <img src="Simulink_Model/simulink_case_b_virtual_inertia.png" alt="Simulink Case B Virtual Inertia Controller" width="100%"/> |

| AC Bus & Load Sensitivity Subsystem | Battery & BMS SOC Constraints Subsystem |
| :---: | :---: |
| <img src="Simulink_Model/simulink_ac_bus_load.png" alt="Simulink AC Bus Load Model" width="100%"/> | <img src="Simulink_Model/simulink_battery_soc.png" alt="Simulink Battery BMS SOC Model" width="100%"/> |

<p align="center"><em>Diagram 3: Hierarchical Simulink subsystems for Case A, Case B, AC bus load coupling, and BMS SOC constraint enforcement.</em></p>

---

## 3. Control Topologies & Mathematical Formulation

### Signal-Flow Equivalence & Structural Difference

To ensure an unbiased comparison, **Case A** and **Case B** use the exact same $Q$–$V$ reactive droop loop, identical steady-state $P$–$f$ droop slope ($4\%$), and identical battery-saturation deficit routing.

```mermaid
flowchart TD
    subgraph CaseA["Case A: Conventional Droop Control"]
        A1["Net Active Power<br/>P_inv_pu"] --> A2["Low-Pass Filter<br/>tau_p = 0.03 s"]
        A2 --> A3["P-f Droop Gain<br/>-m_p = -0.04 pu/pu"]
        DEF_A["Unserved Deficit<br/>P_deficit_pu"] --> A4["Deficit Collapse<br/>Dynamics"]
        A3 --> A5(("Sum"))
        A4 --> A5
        A5 --> A6["delta_omega_pu"]
    end

    subgraph CaseB["Case B: Droop + Virtual Inertia"]
        B1["Power Reference<br/>P_ref_pu = 0.20 pu"] --> B3(("Imbalance<br/>Sum"))
        B2["Net Active Power<br/>P_inv_pu + P_deficit_pu"] -->|"(-)"| B3
        B4["Effective Droop Damping<br/>D_eff = 1/m_p = 25.0 pu/pu"] -->|"(-)"| B3
        B3 --> B5["Virtual Swing Integrator<br/>1 / (M_virt * s), M_virt = 6.0 s"]
        B5 --> B6["delta_omega_pu"]
        B6 --> B4
    end

    subgraph SharedQ["Shared Q-V Reactive Droop (Both Cases)"]
        Q1["Reactive Power Q_inv_pu"] --> Q2["Low-Pass Filter<br/>tau_q = 0.03 s"]
        Q2 --> Q3["Q-V Droop Gain<br/>-n_q = -0.05 pu/pu"]
        Q3 --> Q4["delta_V_pu"]
    end
```

<p align="center"><em>Diagram 4: Control signal flow comparison between Case A (filtered algebraic droop) and Case B (virtual synchronous swing dynamics).</em></p>

### Governing Equations (Per-Unit Convention)

All equations are normalized on $S_{\text{base}} = 100\text{ kVA}$, $f_{\text{nom}} = 50\text{ Hz}$, and $V_{\text{nom}} = 400\text{ V}$, with per-unit frequency deviation $\Delta\omega_{\text{pu}} = \frac{f - f_{\text{nom}}}{f_{\text{nom}}}$.

1. **Synchronous Generator Swing Equation** (deriving inertia constant $H = \frac{\frac{1}{2}J\omega_{m,\text{nom}}^2}{S_{\text{base}}}$ and $M = 2H$):

$$
M \frac{d(\Delta\omega_{\text{pu}})}{dt} = P_{m,\text{pu}} - P_{e,\text{pu}} - D_{\text{pu}} \Delta\omega_{\text{pu}}
$$

2. **Case A — Active Power–Frequency ($P$–$f$) Droop:**

$$
\tau_p \frac{dP_{\text{filt,pu}}}{dt} = P_{\text{inv,pu}} - P_{\text{filt,pu}}, \qquad \Delta\omega_{\text{pu}} = -m_{p,\text{pu}} \left(P_{\text{filt,pu}} - P_{\text{ref,pu}}\right) + \Delta\omega_{\text{deficit,pu}}
$$

3. **Shared Reactive Power–Voltage ($Q$–$V$) Droop:**

$$
\tau_q \frac{dQ_{\text{filt,pu}}}{dt} = Q_{\text{inv,pu}} - Q_{\text{filt,pu}}, \qquad \Delta V_{\text{pu}} = -n_{q,\text{pu}} \left(Q_{\text{filt,pu}} - Q_{\text{ref,pu}}\right)
$$

4. **Case B — Virtual Inertia Swing Control** ($D_{\text{eff,pu}} = \frac{1}{m_{p,\text{pu}}} + D_{\text{extra,pu}}$):

$$
M_{\text{virt}} \frac{d(\Delta\omega_{\text{pu}})}{dt} = \left(P_{\text{ref,pu}} - P_{\text{inv,pu}} - P_{\text{deficit,pu}}\right) - D_{\text{eff,pu}} \Delta\omega_{\text{pu}}
$$

   *(Setting $D_{\text{extra,pu}} = 0$ yields $D_{\text{eff,pu}} = 25.0\text{ pu/pu}$, guaranteeing identical steady-state droop equilibria between Case A and Case B.)*

5. **Discrete Battery State of Charge (SOC)** ($P_{\text{bat}} > 0$ discharging, $P_{\text{bat}} < 0$ charging):

$$
\text{SOC}(k+1) =
\begin{cases}
\text{SOC}(k) - \dfrac{P_{\text{bat}}(k)\,\Delta t}{\eta_{\text{dis}} \cdot 3600 \cdot E_{\text{bat}}}, & P_{\text{bat}}(k) \ge 0 \\
\text{SOC}(k) - \dfrac{\eta_{\text{chg}} \cdot P_{\text{bat}}(k)\,\Delta t}{3600 \cdot E_{\text{bat}}}, & P_{\text{bat}}(k) < 0
\end{cases}
$$

### Baseline System Parameters

| Parameter | Symbol | Value | Units |
| :--- | :---: | :---: | :--- |
| Nominal frequency & line-to-line voltage | $f_{\text{nom}},\; V_{\text{nom}}$ | `50.0`, `400.0` | Hz, $\text{V}_{\text{rms}}$ |
| Base apparent / active / reactive power | $S_{\text{base}}, P_{\text{base}}, Q_{\text{base}}$ | `100.0` | kVA / kW / kvar |
| Initial equilibrium reference | $P_{\text{ref}},\; Q_{\text{ref}}$ | `20.0`, `15.0` | kW, kvar |
| Active & reactive droop slopes | $m_{p,\text{pu}},\; n_{q,\text{pu}}$ | `0.04`, `0.05` | pu/pu |
| Power measurement filter constants | $\tau_p,\; \tau_q$ | `0.03`, `0.03` | s |
| Virtual inertia constant & coefficient | $H_{\text{virt}},\; M_{\text{virt}}$ | `3.0`, `6.0` | s |
| Effective virtual damping | $D_{\text{eff,pu}}$ | `25.0` | pu/pu |
| Load sensitivities | $K_{pf}, K_{pv}, K_{qf}, K_{qv}$ | `1.0, 0.5, 0.5, 1.5` | pu/pu |
| Battery capacity & power bounds | $E_{\text{bat}}, P_{\text{bat,max}}, P_{\text{bat,min}}$ | `50.0`, `+100.0`, `-80.0` | kWh, kW |
| SOC bounds & BMS derating knees | $\text{SOC}_{\min/\max}$, knees | `20% / 90%`, `22% / 88%` | % |
| Efficiencies & integration step | $\eta_{\text{inv}}, \eta_{\text{bat}}, \Delta t$ | `0.96`, `0.95`, `0.005` | –, –, s |

---

## 4. Simulation Scenarios & Validation

### Disturbance Scenarios

| ID | Disturbance at $t = 5.0\text{ s}$ | Horizon | Initial SOC | Engineering Purpose |
| :--- | :--- | :---: | :---: | :--- |
| **Scenario 1** | Load step `+25 kW`, `+12 kvar` | `30 s` | `70.0%` | Baseline active & reactive droop comparison |
| **Scenario 2** | Solar PV drop `40 kW -> 10 kW` (`-30 kW`) | `30 s` | `70.0%` | Cloud-transient renewable compensation by BESS |
| **Scenario 3** | Load step `+25 kW`, `+12 kvar` | `60 s` | `80%`, `50%`, `21.5%` | Impact of BMS derating & low-SOC energy exhaustion |
| **Scenario 4** | Equivalent islanding step `+30 kW`, `+15 kvar` | `30 s` | `70.0%` | Loss of utility grid import (simplified step approximation) |

### Verification Pipeline & Model Checks

```mermaid
flowchart LR
    M["MATLAB R2025a<br/>main.m (dt = 0.005 s)"] -->|"Exports 12 Time-Series CSVs"| R["Results/scenario_*/<br/>+ metrics_summary.csv"]
    M -->|"Exports 7 Figures"| F["Figures/*.png"]
    SLX["Simulink microgrid_model.slx<br/>(ode1, dt = 0.005 s)"] -->|"Scenario 1 Match:<br/>4.97e-14 Hz"| M
    R -->|"Independent Check"| P["Python 3.10.5<br/>analyse_results.py<br/>compare_controllers.py"]
    P -->|"Max Discrepancy:<br/>3.947e-12"| V["Verified Tables &<br/>Technical Report PDF"]
```

<p align="center"><em>Diagram 5: Multi-tool verification pipeline across MATLAB scripts, Simulink, and Python.</em></p>

* **Initial Equilibrium:** `|df(0)| = 0.00e+00 Hz` and `|dV(0)| = 0.00e+00 V` across all runs.
* **SOC Limit Integrity:** `[20%, 90%]` SOC boundaries satisfied across all 12 simulations (`soc_limits_respected = true`).
* **Time-Step Sensitivity (`dt = 5 ms` vs. `1 ms` on Scenario 1):** Steady-state deviation $\Delta f_{\max}$ remained identical at `0.48364 Hz` for both controllers; Case B peak $|\text{RoCoF}|$ shifted `< 1%` (`2.0597 -> 2.0786 Hz/s`), while Case A shifted `15.2308 -> 16.3795 Hz/s` due to finite-difference resolution across the fast `30 ms` measurement filter.
* **Cross-Language & Simulink Consistency:** Maximum discrepancy between MATLAB and Python metric calculations is `3.947e-12`; Simulink matches MATLAB scripts within `4.9738e-14 Hz`.

---

## 5. Simulation Results & Visualizations

### 5.1 Frequency & RoCoF Dynamics (Scenarios 1, 2, and 4)

<p align="center">
  <img src="Figures/frequency_response.png" alt="Frequency Response Comparison" width="88%"/>
</p>
<p align="center"><em>Figure 1: Frequency trajectories in Scenarios 1, 2, and 4. Virtual inertia (Case B) smooths the initial frequency drop without altering the steady-state droop equilibrium.</em></p>

<p align="center">
  <img src="Figures/rocof_comparison.png" alt="RoCoF Comparison" width="88%"/>
</p>
<p align="center"><em>Figure 2: Rate of Change of Frequency (df/dt) computed via unsmoothed central finite differences, showing an ~86.5% reduction in peak |RoCoF| under Case B.</em></p>

* **Physical Interpretation:** Under Case A, frequency tracks the `30 ms` power filter almost immediately, producing steep RoCoF spikes (`15.231–18.293 Hz/s`) capable of nuisance-tripping RoCoF protection relays. Case B's virtual inertia ($M_{\text{virt}} = 6.0\text{ s}$) resists instantaneous acceleration, slashing peak $|\text{RoCoF}|$ to `2.060–2.473 Hz/s`, while increasing the dominant time constant from `0.03 s` to `M_virt / D_eff = 0.24 s` (extending $t_{ss}$ from `0.085–0.095 s` to `0.740–0.785 s`).

---

### 5.2 Voltage & Active Power Sharing

<p align="center">
  <img src="Figures/voltage_response.png" alt="Voltage Response Comparison" width="88%"/>
</p>
<p align="center"><em>Figure 3: Microgrid bus voltage response. Scenarios 1 and 4 experience reactive droop (-2.33 V and -2.91 V), while Scenario 2 exhibits a minor +0.017 V rise due to frequency-dependent reactive load reduction (K_qf = 0.5).</em></p>

<p align="center">
  <img src="Figures/active_power_response.png" alt="Active Power Response" width="88%"/>
</p>
<p align="center"><em>Figure 4: Inverter reference power (P_ref), inverter AC output (P_inv), and battery DC discharge power (P_bat > 0) during Scenarios 1 and 2.</em></p>

* **Physical Interpretation:** In Scenario 2, PV power drops by `30 kW` while nominal reactive load remains fixed at `15 kvar`; because frequency drops by `-0.586 Hz`, inductive load sensitivity ($K_{qf} = 0.5$) slightly reduces reactive demand (`-0.087 kvar`), causing $Q$–$V$ droop to raise voltage by `+0.017 V`. In Figure 4, battery DC power consistently exceeds inverter AC power by $1/\eta_{\text{inv}}$ (`1 / 0.96`), confirming correct conversion loss accounting.

---

### 5.3 Battery State of Charge & Low-SOC Support Limits

<p align="center">
  <img src="Figures/battery_soc.png" alt="Battery SOC Evolution" width="88%"/>
</p>
<p align="center"><em>Figure 5: Battery SOC trajectories across the full [20%, 90%] operating envelope (top) and zoomed Scenario 1 comparison (bottom).</em></p>

<p align="center">
  <img src="Figures/low_soc_comparison.png" alt="Low Battery SOC Comparison" width="88%"/>
</p>
<p align="center"><em>Figure 6: Scenario 3 sensitivity across High (80%), Medium (50%), and Low (21.5%) initial SOC over 60 s.</em></p>

* **Physical Interpretation:** High (`80%`) and Medium (`50%`) initial SOC sustain full frequency regulation throughout the `60 s` window. At `21.5%` initial SOC, once battery discharge reaches the BMS derating threshold (`t ≈ 24.5 s`), available battery power is throttled linearly toward the `20%` SOC floor. Both Case A and Case B suffer `~0.149 kWh` of unserved energy and frequency falls toward `~49.06 Hz`, proving that virtual inertia cannot replace depleted physical energy reserves.

---

### 5.4 Multi-Metric Performance Summary

<p align="center">
  <img src="Figures/performance_comparison.png" alt="Quantitative Performance Comparison" width="90%"/>
</p>
<p align="center"><em>Figure 7: Side-by-side comparison of maximum frequency deviation, peak |RoCoF|, steady-state settling time, voltage deviation, minimum SOC, and discharged battery energy.</em></p>

---

## 6. Quantitative Performance Comparison

All metrics below are computed directly from MATLAB outputs and verified in [`Python_Analysis/analyse_results.py`](Python_Analysis/analyse_results.py). Because primary droop without secondary AGC settles at a non-zero frequency offset outside $50.0 \pm 0.1\text{ Hz}$, nominal settling time is `N/A`, and steady-state settling time $t_{ss}$ (within $\pm 0.02\text{ Hz}$ of $f_{\text{final}}$ held for $1.0\text{ s}$) is reported.

| Scenario | Controller | $\Delta f_{\max}$ (Hz) | Max $\|\text{RoCoF}\|$ (Hz/s) | $t_{ss}$ (s) | $\Delta V_{\max}$ (V) | $\text{SOC}_{\min}$ (%) | $E_{\text{bat}}$ (kWh) | Unserved (kWh) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `scenario_1` | Case A (Droop) | `0.4836` | `15.231` | `0.085` | `2.327` | `69.266` | `0.34856` | `0.00000` |
| `scenario_1` | Case B (Virtual Inertia) | `0.4836` | `2.060` | `0.740` | `2.338` | `69.266` | `0.34860` | `0.00000` |
| `scenario_2` | Case A (Droop) | `0.5860` | `18.293` | `0.095` | `0.017` | `69.188` | `0.38558` | `0.00000` |
| `scenario_2` | Case B (Virtual Inertia) | `0.5860` | `2.473` | `0.785` | `0.017` | `69.188` | `0.38562` | `0.00000` |
| `scenario_3_high_soc` | Case A (Droop) | `0.4836` | `15.231` | `0.085` | `2.327` | `78.459` | `0.73209` | `0.00000` |
| `scenario_3_high_soc` | Case B (Virtual Inertia) | `0.4836` | `2.060` | `0.740` | `2.338` | `78.459` | `0.73213` | `0.00000` |
| `scenario_3_medium_soc` | Case A (Droop) | `0.4836` | `15.231` | `0.085` | `2.327` | `48.459` | `0.73209` | `0.00000` |
| `scenario_3_medium_soc` | Case B (Virtual Inertia) | `0.4836` | `2.060` | `0.740` | `2.338` | `48.459` | `0.73213` | `0.00000` |
| `scenario_3_low_soc` | Case A (Droop) | `0.9351` | `15.231` | `52.320` | `32.422` | `20.324` | `0.55871` | `0.14911` |
| `scenario_3_low_soc` | Case B (Virtual Inertia) | `0.9335` | `2.060` | `52.335` | `32.425` | `20.324` | `0.55872` | `0.14916` |
| `scenario_4` | Case A (Droop) | `0.5787` | `18.272` | `0.090` | `2.900` | `69.194` | `0.38296` | `0.00000` |
| `scenario_4` | Case B (Virtual Inertia) | `0.5787` | `2.471` | `0.780` | `2.915` | `69.194` | `0.38301` | `0.00000` |

---

## 7. Preliminary Findings, Limitations & Ongoing Research

### Preliminary Findings (Phase 1 Baseline Complete)
* **RoCoF Protection vs. Settling Time:** Case B cuts $|\text{RoCoF}|$ by `86.47%–86.48%` across every scenario, but increases steady-state settling time roughly 8x (`0.085 s -> 0.740 s` in Scenario 1).
* **Frequency Stiffness vs. Battery Energy:** Maintaining higher transient frequency during a load rise causes frequency-sensitive loads ($K_{pf} = 1.0$) to absorb slightly more energy, requiring `0.00004–0.00005 kWh` extra battery discharge per event under Case B.
* **Energy Storage Dominance:** When battery SOC falls into BMS derating (`< 22%`), control tuning alone cannot maintain grid stability.

### Current Model Limitations
1. **Averaged RMS Inverter Model:** Excludes PWM semiconductor switching harmonics, dead-time effects, and sub-cycle overcurrent saturation.
2. **Single-Bus Balanced Network:** Assumes decoupled $P$–$f$ and $Q$–$V$ droop (neglecting $R/X$ cross-coupling common in resistive low-voltage feeders).
3. **Simplified PV & BESS Physics:** Neglects PV DC-link/MPPT dynamics and battery electrochemical voltage sag or thermal aging.
4. **Equivalent Islanding Approximation:** Scenario 4 models grid disconnection as a net power step without pre-islanding synchronization or breaker transients.

### Ongoing Research Roadmap (Planned Updates)
* [ ] **Secondary EMS Restoration (AGC):** Eliminate steady-state frequency/voltage droop offsets and restore $50.00\text{ Hz}$ / $400.0\text{ V}$.
* [ ] **SOC-Adaptive Virtual Inertia:** Dynamically schedule $H_{\text{virt}}$ and damping based on battery SOC and $|\text{RoCoF}|$.
* [ ] **Multi-Inverter Community Microgrid:** Extend to multi-bus feeders with $R/X$ virtual impedance and autonomous EMS dispatch.
* [ ] **Switching-Level Simscape Electrical Validation:** Compare averaged RMS predictions against three-phase PWM inverter switching models.

---

## 8. How to Run

### Requirements
* **MATLAB & Simulink R2025a** (Simulink needed only for `Simulink_Model/microgrid_model.slx`; `MATLAB_Scripts/` requires core MATLAB only)
* **Python 3.10+** with packages in [`Python_Analysis/requirements.txt`](Python_Analysis/requirements.txt) (`numpy`, `pandas`, `matplotlib`, `reportlab`)

### Repository Structure
```text
GFM-with-EMS-for-Community-Microgrids/
├── README.md
├── References.md
├── MATLAB_Scripts/
│   ├── main.m                        # Master runner, CSV export, validation checks
│   ├── system_parameters.m           # Nominal ratings, droop, VSM, battery & sim params
│   ├── droop_controller.m            # Case A: Conventional P-f / Q-V droop
│   ├── virtual_inertia_controller.m  # Case B: Droop + Virtual Inertia swing loop
│   ├── battery_model.m               # Discrete SOC update & BMS derating limits
│   ├── microgrid_model.m             # Coupled AC bus & load simulation engine
│   ├── disturbance_scenarios.m       # Scenarios 1–4 profiles
│   ├── performance_metrics.m         # Automated frequency, RoCoF, voltage, SOC metrics
│   └── plot_results.m                # Publication-quality PNG generator
├── Simulink_Model/
│   ├── microgrid_model.slx           # Executable Simulink model (ode1, dt = 5 ms)
│   ├── build_simulink_model.m        # Reproducible model builder & verification script
│   ├── model_description.md          # Subsystem & signal documentation
│   └── simulink_*.png                # Exported top-level & subsystem block diagrams
├── Python_Analysis/
│   ├── analyse_results.py            # Independent CSV metric verification
│   ├── compare_controllers.py        # Side-by-side comparison table builder
│   └── requirements.txt
├── Results/                          # MATLAB time-series CSVs & verified summary tables
├── Figures/                          # 7 publication PNG figures
└── Report/
    └── project_report.pdf            # 8-page, 12-chapter baseline technical report
```

### Execution Steps
1. **Run MATLAB simulation, validation, and figure generation:**
   ```powershell
   matlab -batch "cd('MATLAB_Scripts'); main"
   ```
   *(Or open `MATLAB_Scripts/main.m` in MATLAB and click **Run**.)*

2. **Rebuild & verify the Simulink model (optional):**
   ```powershell
   matlab -batch "cd('Simulink_Model'); build_simulink_model"
   ```

3. **Run independent Python verification and comparison tables:**
   ```bash
   pip install -r Python_Analysis/requirements.txt
   python Python_Analysis/analyse_results.py
   python Python_Analysis/compare_controllers.py
   ```

---

## 9. References

1. **Kundur, P.** (1994). *Power System Stability and Control*. McGraw-Hill / EPRI.
2. **Rocabert, J., Luna, Á., Blaabjerg, F., & Rodríguez, P.** (2012). Control of Power Converters in AC Microgrids. *IEEE Transactions on Power Electronics*, 27(11), 4734–4749.
3. **Zhong, Q.-C., & Weiss, G.** (2011). Synchronverters: Inverters That Mimic Synchronous Generators. *IEEE Transactions on Industrial Electronics*, 58(4), 1259–1267.
4. **D'Arco, S., & Suul, J. A.** (2014). Equivalence of Virtual Synchronous Machines and Frequency-Droops for Converter-Based MicroGrids. *IEEE Transactions on Smart Grid*, 5(1), 394–395.
5. **Milano, F., Dörfler, F., Hug, G., Hill, D. J., & Verbič, G.** (2018). Foundations and Challenges of Low-Inertia Systems. *2018 Power Systems Computation Conference (PSCC)*, IEEE. DOI: `10.23919/PSCC.2018.8450880`.

See [`References.md`](References.md) for annotated bibliographic notes.
