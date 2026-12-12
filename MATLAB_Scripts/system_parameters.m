function params = system_parameters()
% SYSTEM_PARAMETERS Defines physical, control, battery, and simulation
% parameters for the battery-supported islanded AC microgrid.
%
% Conventions:
%   - Base apparent power: S_base = 100 kVA (P_base = 100 kW, Q_base = 100 kvar)
%   - Nominal frequency:   f_nom  = 50 Hz
%   - Nominal voltage:     V_nom  = 400 V (line-to-line RMS)
%   - Battery power sign:  P_bat > 0 means discharging; P_bat < 0 means charging.

    % --- Nominal System Ratings ---
    params.f_nom   = 50.0;        % Nominal frequency [Hz]
    params.V_nom   = 400.0;       % Nominal line-to-line RMS voltage [V]
    params.S_base  = 100.0;       % Base apparent power [kVA]
    params.P_base  = 100.0;       % Base active power [kW]
    params.Q_base  = 100.0;       % Base reactive power [kvar]

    % --- Initial Steady-State Operating Point ---
    params.P_pv0_kW    = 20.0;    % Initial PV active power [kW]
    params.P_load0_kW  = 40.0;    % Initial local active load [kW]
    params.Q_load0_kvar= 15.0;    % Initial local reactive load [kvar]
    % Reference setpoints match initial net demand so t < t_dist is in equilibrium
    params.P_ref_kW    = params.P_load0_kW - params.P_pv0_kW; % 20.0 kW
    params.Q_ref_kvar  = params.Q_load0_kvar;                 % 15.0 kvar

    % --- Load Frequency and Voltage Sensitivity (ZIP-like linear model) ---
    params.K_pf    = 1.0;         % Load active power sensitivity to frequency [pu/pu]
    params.K_pv    = 0.5;         % Load active power sensitivity to voltage [pu/pu]
    params.K_qf    = 0.5;         % Load reactive power sensitivity to frequency [pu/pu]
    params.K_qv    = 1.5;         % Load reactive power sensitivity to voltage [pu/pu]

    % --- Case A: Conventional Droop Control Parameters ---
    params.mp_pu   = 0.04;        % Active power-frequency droop (4% -> 2 Hz per 100 kW)
    params.nq_pu   = 0.05;        % Reactive power-voltage droop (5% -> 20 V per 100 kvar)
    params.tau_p   = 0.03;        % Active power measurement filter time constant [s]
    params.tau_q   = 0.03;        % Reactive power measurement filter time constant [s]

    % --- Case B: Virtual Inertia Control Parameters ---
    params.H_virt          = 3.0;                  % Virtual inertia constant [s]
    params.M_virt          = 2.0 * params.H_virt;  % Virtual inertia coefficient M = 2H [s]
    params.D_droop_pu      = 1.0 / params.mp_pu;   % Droop damping (25.0 pu/pu -> matches Case A SS)
    params.D_virt_extra_pu = 0.0;                  % Optional extra damping [pu/pu]
    params.D_eff_pu        = params.D_droop_pu + params.D_virt_extra_pu;

    % --- Battery Energy Storage System (BESS) & Inverter Parameters ---
    params.E_bat_kWh     = 50.0;  % Battery usable energy capacity [kWh] (2C GFM buffer)
    params.P_bat_max_kW  = 100.0; % Maximum discharge power [kW]
    params.P_bat_min_kW  = -80.0; % Maximum charge power [kW] (negative = charging)
    params.eta_inv       = 0.96;  % Inverter power conversion efficiency [-]
    params.eta_bat_dis   = 0.95;  % Battery discharging efficiency [-]
    params.eta_bat_chg   = 0.95;  % Battery charging efficiency [-]
    params.SOC_init      = 0.70;  % Default initial SOC [-] (70%)
    params.SOC_min       = 0.20;  % Lower SOC limit [-] (20%)
    params.SOC_max       = 0.90;  % Upper SOC limit [-] (90%)
    params.SOC_low_knee  = 0.22;  % BMS discharge power derating threshold [-]
    params.SOC_high_knee = 0.88;  % BMS charge power derating threshold [-]

    % --- Simulation Timing ---
    params.dt      = 0.005;       % Integration time step [s] (5 ms)
    params.T_end   = 30.0;        % Default simulation horizon [s]

    % --- Performance Metric Settings ---
    params.f_tol_nom_Hz  = 0.10;  % Tolerance band around nominal frequency [Hz]
    params.f_tol_ss_Hz   = 0.02;  % Tolerance band around steady-state frequency [Hz]
    params.settle_hold_s = 1.0;   % Required hold duration inside tolerance band [s]
end
