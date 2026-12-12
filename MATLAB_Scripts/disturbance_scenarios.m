function scenarios = disturbance_scenarios(params)
% DISTURBANCE_SCENARIOS Defines the four disturbance test scenarios for
% comparing Conventional Droop (Case A) and Virtual Inertia (Case B).
%
% Scenarios:
%   1 - Sudden load increase (+25 kW, +12 kvar at t = 5 s)
%   2 - Sudden solar PV generation reduction (40 kW -> 10 kW at t = 5 s)
%   3 - Low battery SOC sweep (High = 0.80, Medium = 0.50, Low = 0.215)
%   4 - Islanding disturbance (equivalent loss of 30 kW / 15 kvar grid import)

    dt = params.dt;

    % --- Scenario 1: Sudden Load Increase ---
    t1 = (0 : dt : params.T_end)';
    s1.id           = 'scenario_1';
    s1.name         = 'Scenario 1: Sudden Load Increase';
    s1.t            = t1;
    s1.t_dist       = 5.0;
    s1.SOC_init     = params.SOC_init;
    s1.P_pv_kW      = params.P_pv0_kW * ones(size(t1));
    s1.P_load0_kW   = params.P_load0_kW * ones(size(t1));
    s1.Q_load0_kvar = params.Q_load0_kvar * ones(size(t1));
    s1.P_load0_kW(t1 >= s1.t_dist)   = params.P_load0_kW + 25.0;   % +25 kW step
    s1.Q_load0_kvar(t1 >= s1.t_dist) = params.Q_load0_kvar + 12.0; % +12 kvar step

    % --- Scenario 2: Sudden Solar Generation Reduction ---
    % Starts in equilibrium: P_load0 = 60 kW, P_pv = 40 kW -> P_inv0 = 20 kW = P_ref
    t2 = (0 : dt : params.T_end)';
    s2.id           = 'scenario_2';
    s2.name         = 'Scenario 2: Sudden Solar PV Reduction';
    s2.t            = t2;
    s2.t_dist       = 5.0;
    s2.SOC_init     = params.SOC_init;
    s2.P_pv_kW      = 40.0 * ones(size(t2));
    s2.P_pv_kW(t2 >= s2.t_dist) = 10.0; % -30 kW cloud-induced PV drop
    s2.P_load0_kW   = 60.0 * ones(size(t2));
    s2.Q_load0_kvar = params.Q_load0_kvar * ones(size(t2));

    % --- Scenario 3: Low Battery SOC Comparison (3 sub-cases) ---
    T_s3 = 60.0; % Longer window to observe low-SOC BMS derating & floor
    t3 = (0 : dt : T_s3)';
    soc_levels = [0.80, 0.50, 0.215];
    soc_labels = {'High SOC (80%)', 'Medium SOC (50%)', 'Low SOC (21.5%)'};
    soc_tags   = {'high_soc', 'medium_soc', 'low_soc'};

    s3_cases = cell(1, length(soc_levels));
    for idx = 1 : length(soc_levels)
        sc.id           = ['scenario_3_' soc_tags{idx}];
        sc.name         = ['Scenario 3: ' soc_labels{idx}];
        sc.soc_label    = soc_labels{idx};
        sc.t            = t3;
        sc.t_dist       = 5.0;
        sc.SOC_init     = soc_levels(idx);
        sc.P_pv_kW      = params.P_pv0_kW * ones(size(t3));
        sc.P_load0_kW   = params.P_load0_kW * ones(size(t3));
        sc.Q_load0_kvar = params.Q_load0_kvar * ones(size(t3));
        sc.P_load0_kW(t3 >= sc.t_dist)   = params.P_load0_kW + 25.0;
        sc.Q_load0_kvar(t3 >= sc.t_dist) = params.Q_load0_kvar + 12.0;
        s3_cases{idx} = sc;
    end

    % --- Scenario 4: Islanding Disturbance (Equivalent Power Imbalance) ---
    % Pre-islanding: local demand served by grid import (30 kW, 15 kvar) + GFM (20 kW, 15 kvar) + PV (20 kW).
    % At t = 5 s, grid disconnects -> GFM inverter sees +30 kW / +15 kvar step.
    t4 = (0 : dt : params.T_end)';
    s4.id           = 'scenario_4';
    s4.name         = 'Scenario 4: Islanding Disturbance (Equivalent Step)';
    s4.t            = t4;
    s4.t_dist       = 5.0;
    s4.SOC_init     = params.SOC_init;
    s4.P_pv_kW      = params.P_pv0_kW * ones(size(t4));
    s4.P_load0_kW   = params.P_load0_kW * ones(size(t4));
    s4.Q_load0_kvar = params.Q_load0_kvar * ones(size(t4));
    s4.P_load0_kW(t4 >= s4.t_dist)   = params.P_load0_kW + 30.0;
    s4.Q_load0_kvar(t4 >= s4.t_dist) = params.Q_load0_kvar + 15.0;

    scenarios.s1       = s1;
    scenarios.s2       = s2;
    scenarios.s3_cases = s3_cases;
    scenarios.s4       = s4;
end
