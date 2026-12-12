function sim_out = microgrid_model(scenario, controller_type, params)
% MICROGRID_MODEL Time-domain simulation of the battery-supported islanded
% AC microgrid under either Conventional Droop ('droop') or Droop with
% Virtual Inertia ('virtual_inertia').
%
% Inputs:
%   scenario        - struct from disturbance_scenarios()
%   controller_type - 'droop' or 'virtual_inertia'
%   params          - struct from system_parameters()
%
% Output:
%   sim_out         - struct of simulation time series and metadata

    dt = params.dt;
    t  = scenario.t(:);
    N  = length(t);

    % Pre-allocate output vectors
    freq_Hz       = zeros(N, 1);
    delta_omega   = zeros(N, 1);
    V_V           = zeros(N, 1);
    V_pu          = zeros(N, 1);
    P_ref_kW      = params.P_ref_kW * ones(N, 1);
    P_pv_kW       = scenario.P_pv_kW(:);
    P_load_kW     = zeros(N, 1);
    Q_load_kvar   = zeros(N, 1);
    P_inv_req_kW  = zeros(N, 1);
    P_inv_kW      = zeros(N, 1);
    Q_inv_kvar    = zeros(N, 1);
    P_bat_kW      = zeros(N, 1);
    P_unserved_kW = zeros(N, 1);
    SOC           = zeros(N, 1);
    rocof_Hz_s    = zeros(N, 1);
    limit_hit     = false(N, 1);

    % Initial SOC (allows Scenario 3 overrides)
    if isfield(scenario, 'SOC_init')
        SOC(1) = scenario.SOC_init;
    else
        SOC(1) = params.SOC_init;
    end

    % Initial controller states (equilibrium at t = 0)
    P_ref_pu = params.P_ref_kW / params.P_base;
    Q_ref_pu = params.Q_ref_kvar / params.Q_base;

    if strcmpi(controller_type, 'droop')
        ctrl_state.P_filt_pu        = P_ref_pu;
        ctrl_state.Q_filt_pu        = Q_ref_pu;
        ctrl_state.deficit_omega_pu = 0.0;
        d_omega_curr = 0.0;
        d_V_curr     = 0.0;
    elseif strcmpi(controller_type, 'virtual_inertia')
        ctrl_state.delta_omega_pu = 0.0;
        ctrl_state.Q_filt_pu      = Q_ref_pu;
        d_omega_curr = 0.0;
        d_V_curr     = 0.0;
    else
        error('Unknown controller_type: %s', controller_type);
    end

    % Main discrete time-stepping loop
    for k = 1 : N
        % 1. Bus frequency and voltage at step k
        freq_Hz(k)     = params.f_nom * (1.0 + d_omega_curr);
        delta_omega(k) = d_omega_curr;
        V_pu(k)        = 1.0 + d_V_curr;
        V_V(k)         = params.V_nom * V_pu(k);

        % 2. Frequency- and voltage-dependent local load demand
        P_load_kW(k) = scenario.P_load0_kW(k) * (1.0 + params.K_pf * d_omega_curr + params.K_pv * d_V_curr);
        Q_load_kvar(k) = scenario.Q_load0_kvar(k) * (1.0 + params.K_qf * d_omega_curr + params.K_qv * d_V_curr);

        % 3. Net active & reactive power requested from the GFM inverter
        P_inv_req_kW(k) = P_load_kW(k) - P_pv_kW(k);
        Q_inv_kvar(k)   = Q_load_kvar(k);

        % 4. Battery constraints & SOC update
        if k < N
            [SOC(k+1), P_bat_kW(k), P_inv_kW(k), limit_hit(k)] = ...
                battery_model(SOC(k), P_inv_req_kW(k), params, dt);
        else
            [~, P_bat_kW(k), P_inv_kW(k), limit_hit(k)] = ...
                battery_model(SOC(k), P_inv_req_kW(k), params, dt);
        end

        % 5. Unserved power if battery saturates or SOC reaches limit.
        %    Pass net demanded inverter power (P_inv_req_kW) as the load signal
        %    and P_unserved_kW as an uncompensated bus power deficit so that
        %    battery saturation visibly degrades frequency support rather than
        %    canceling out in the droop term.
        P_unserved_kW(k) = max(0.0, P_inv_req_kW(k) - P_inv_kW(k));

        P_inv_meas_pu = P_inv_req_kW(k) / params.P_base;
        Q_inv_meas_pu = Q_inv_kvar(k) / params.Q_base;
        P_deficit_pu  = P_unserved_kW(k) / params.P_base;

        % 6. Step controller forward to obtain next d_omega and d_V
        if k < N
            if strcmpi(controller_type, 'droop')
                [ctrl_state, d_omega_next, d_V_next] = droop_controller( ...
                    ctrl_state, P_inv_meas_pu, Q_inv_meas_pu, P_deficit_pu, params, dt);
            else
                [ctrl_state, d_omega_next, d_V_next] = virtual_inertia_controller( ...
                    ctrl_state, P_inv_meas_pu, Q_inv_meas_pu, P_deficit_pu, params, dt);
            end
            d_omega_curr = d_omega_next;
            d_V_curr     = d_V_next;
        end
    end

    % 7. Numerical RoCoF calculation (central difference internally, one-sided at boundaries)
    rocof_Hz_s = gradient(freq_Hz, dt);

    % Package output struct
    sim_out.scenario_id     = scenario.id;
    sim_out.scenario_name   = scenario.name;
    sim_out.controller_type = controller_type;
    sim_out.t_dist          = scenario.t_dist;
    sim_out.t               = t;
    sim_out.freq_Hz         = freq_Hz;
    sim_out.delta_omega_pu  = delta_omega;
    sim_out.V_V             = V_V;
    sim_out.V_pu            = V_pu;
    sim_out.P_ref_kW        = P_ref_kW;
    sim_out.P_pv_kW         = P_pv_kW;
    sim_out.P_load_kW       = P_load_kW;
    sim_out.Q_load_kvar     = Q_load_kvar;
    sim_out.P_inv_req_kW    = P_inv_req_kW;
    sim_out.P_inv_kW        = P_inv_kW;
    sim_out.Q_inv_kvar      = Q_inv_kvar;
    sim_out.P_bat_kW        = P_bat_kW;
    sim_out.P_unserved_kW   = P_unserved_kW;
    sim_out.SOC             = SOC;
    sim_out.rocof_Hz_s      = rocof_Hz_s;
    sim_out.limit_hit       = limit_hit;
end
