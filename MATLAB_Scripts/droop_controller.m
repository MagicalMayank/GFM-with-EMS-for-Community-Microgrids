function [state_next, delta_omega_pu, delta_V_pu] = droop_controller(state, P_meas_in_pu, Q_meas_in_pu, P_deficit_pu, params, dt)
% DROOP_CONTROLLER Case A: Conventional P-f and Q-V droop controller
% with first-order power measurement low-pass filters.
%
% Inputs:
%   state         - struct with fields P_filt_pu, Q_filt_pu, deficit_omega_pu
%   P_meas_in_pu  - instantaneous net inverter active power demand [pu]
%   Q_meas_in_pu  - instantaneous net inverter reactive power demand [pu]
%   P_deficit_pu  - unserved active power deficit (if battery saturates) [pu]
%   params        - parameter struct from system_parameters()
%   dt            - simulation time step [s]
%
% Outputs:
%   state_next    - updated controller state struct
%   delta_omega_pu- per-unit angular frequency deviation [-]
%   delta_V_pu    - per-unit voltage deviation [-]

    P_ref_pu = params.P_ref_kW / params.P_base;
    Q_ref_pu = params.Q_ref_kvar / params.Q_base;

    % 1. First-order low-pass measurement filters on P and Q
    dP_filt_dt = (P_meas_in_pu - state.P_filt_pu) / params.tau_p;
    dQ_filt_dt = (Q_meas_in_pu - state.Q_filt_pu) / params.tau_q;

    P_filt_next = state.P_filt_pu + dP_filt_dt * dt;
    Q_filt_next = state.Q_filt_pu + dQ_filt_dt * dt;

    % 2. If battery power/SOC limits cause an unserved power deficit,
    %    frequency collapses proportionally (models loss of GFM support).
    if P_deficit_pu > 0
        d_def_dt = (-P_deficit_pu - params.D_droop_pu * state.deficit_omega_pu) / 0.5;
        deficit_omega_next = state.deficit_omega_pu + d_def_dt * dt;
    else
        deficit_omega_next = state.deficit_omega_pu * exp(-dt / 0.2);
    end

    % 3. Conventional P-f and Q-V droop equations evaluated at next step
    delta_omega_pu = -params.mp_pu * (P_filt_next - P_ref_pu) + deficit_omega_next;
    delta_V_pu     = -params.nq_pu * (Q_filt_next - Q_ref_pu);

    % Clamp voltage if battery support is completely lost
    if P_deficit_pu > 0.05
        delta_V_pu = delta_V_pu - 0.15 * min(1.0, P_deficit_pu / 0.5);
    end

    state_next.P_filt_pu        = P_filt_next;
    state_next.Q_filt_pu        = Q_filt_next;
    state_next.deficit_omega_pu = deficit_omega_next;
end
