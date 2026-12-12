%% BUILD_SIMULINK_MODEL.M
% Programmatically builds, simulates, verifies, and exports screenshots for
% Simulink_Model/microgrid_model.slx matching MATLAB_Scripts/.

clear; clc; close all;

simulink_dir = fileparts(mfilename('fullpath'));
repo_root    = fileparts(simulink_dir);
model_name   = 'microgrid_model';
slx_path     = fullfile(simulink_dir, [model_name '.slx']);

% Load baseline parameters without shadowing microgrid_model.slx
addpath(fullfile(repo_root, 'MATLAB_Scripts'));
params = system_parameters();
rmpath(fullfile(repo_root, 'MATLAB_Scripts'));

% Load MATLAB_Scripts reference curves from Results/scenario_1/ CSVs
tblA = readtable(fullfile(repo_root, 'Results', 'scenario_1', 'scenario_1_droop.csv'));
tblB = readtable(fullfile(repo_root, 'Results', 'scenario_1', 'scenario_1_virtual_inertia.csv'));
mA.freq_Hz = tblA.freq_Hz; mA.V_V = tblA.V_V; mA.SOC = tblA.SOC;
mB.freq_Hz = tblB.freq_Hz; mB.V_V = tblB.V_V; mB.SOC = tblB.SOC;

f_nom        = params.f_nom;
V_nom        = params.V_nom;
P_base       = params.P_base;
Q_base       = params.Q_base;
P_pv0_kW     = params.P_pv0_kW;
P_load0_kW   = params.P_load0_kW;
Q_load0_kvar = params.Q_load0_kvar;
P_ref_pu     = params.P_ref_kW / params.P_base;
Q_ref_pu     = params.Q_ref_kvar / params.Q_base;
K_pf         = params.K_pf;
K_pv         = params.K_pv;
K_qf         = params.K_qf;
K_qv         = params.K_qv;
mp_pu        = params.mp_pu;
nq_pu        = params.nq_pu;
tau_p        = params.tau_p;
tau_q        = params.tau_q;
M_virt       = params.M_virt;
D_eff_pu     = params.D_eff_pu;
D_droop_pu   = params.D_droop_pu;
E_bat_kWh    = params.E_bat_kWh;
P_bat_max_kW = params.P_bat_max_kW;
P_bat_min_kW = params.P_bat_min_kW;
eta_inv      = params.eta_inv;
eta_bat_dis  = params.eta_bat_dis;
eta_bat_chg  = params.eta_bat_chg;
SOC_init     = params.SOC_init;
SOC_min      = params.SOC_min;
SOC_max      = params.SOC_max;
SOC_low_knee = params.SOC_low_knee;
SOC_high_knee= params.SOC_high_knee;
dt           = params.dt;
T_end        = params.T_end;
t_dist       = 5.0;
dP_load_kW   = 25.0;
dQ_load_kvar = 12.0;
ctrl_mode    = 1; % 1 = Case A (Droop), 2 = Case B (Virtual Inertia)

% Push variables to base workspace for Simulink execution
vars_to_base = {'f_nom','V_nom','P_base','Q_base','P_pv0_kW','P_load0_kW','Q_load0_kvar', ...
    'P_ref_pu','Q_ref_pu','K_pf','K_pv','K_qf','K_qv','mp_pu','nq_pu','tau_p','tau_q', ...
    'M_virt','D_eff_pu','D_droop_pu','E_bat_kWh','P_bat_max_kW','P_bat_min_kW', ...
    'eta_inv','eta_bat_dis','eta_bat_chg','SOC_init','SOC_min','SOC_max', ...
    'SOC_low_knee','SOC_high_knee','dt','T_end','t_dist','dP_load_kW','dQ_load_kvar','ctrl_mode'};
for i = 1 : length(vars_to_base)
    assignin('base', vars_to_base{i}, eval(vars_to_base{i}));
end

if bdIsLoaded(model_name)
    close_system(model_name, 0);
end
if exist(slx_path, 'file')
    delete(slx_path);
end

load_system('simulink');
new_system(model_name);
open_system(model_name);

% Solver settings: ode1 (Forward Euler) with dt = 0.005 s matching MATLAB_Scripts
set_param(model_name, ...
    'SolverType', 'Fixed-step', ...
    'Solver', 'ode1', ...
    'FixedStep', 'dt', ...
    'StartTime', '0.0', ...
    'StopTime', 'T_end', ...
    'SaveTime', 'on', ...
    'SaveOutput', 'on');

% =========================================================================
% 1. TOP-LEVEL SUBSYSTEMS & BLOCKS
% =========================================================================
add_block('simulink/Ports & Subsystems/Subsystem', [model_name '/Disturbance_Scenarios'], ...
    'Position', [40, 80, 210, 220], 'BackgroundColor', '[0.90, 0.95, 1.00]');
add_block('simulink/Ports & Subsystems/Subsystem', [model_name '/AC_Bus_Load_Model'], ...
    'Position', [300, 70, 500, 250], 'BackgroundColor', '[0.93, 0.98, 0.93]');
add_block('simulink/Ports & Subsystems/Subsystem', [model_name '/Battery_and_BMS_SOC'], ...
    'Position', [580, 70, 780, 250], 'BackgroundColor', '[1.00, 0.96, 0.88]');

add_block('simulink/Math Operations/Gain', [model_name '/Inv_P_base'], ...
    'Position', [640, 320, 710, 355], 'Gain', '1/P_base', 'Orientation', 'left');
add_block('simulink/Math Operations/Gain', [model_name '/Inv_Q_base'], ...
    'Position', [640, 375, 710, 410], 'Gain', '1/Q_base', 'Orientation', 'left');
add_block('simulink/Math Operations/Gain', [model_name '/Deficit_P_base'], ...
    'Position', [640, 430, 710, 465], 'Gain', '1/P_base', 'Orientation', 'left');

add_block('simulink/Ports & Subsystems/Subsystem', [model_name '/Case_A_Droop_Controller'], ...
    'Position', [320, 310, 520, 410], 'Orientation', 'left', 'BackgroundColor', '[0.88, 0.93, 1.00]');
add_block('simulink/Ports & Subsystems/Subsystem', [model_name '/Case_B_Virtual_Inertia_Controller'], ...
    'Position', [320, 440, 520, 540], 'Orientation', 'left', 'BackgroundColor', '[1.00, 0.92, 0.88]');

add_block('simulink/Sources/Constant', [model_name '/Ctrl_Mode_Select'], ...
    'Position', [235, 258, 285, 286], 'Value', 'ctrl_mode', 'Orientation', 'left');
add_block('simulink/Signal Routing/Multiport Switch', [model_name '/Freq_Mode_Switch'], ...
    'Position', [150, 325, 210, 405], 'Inputs', '2', 'Orientation', 'left');
add_block('simulink/Signal Routing/Multiport Switch', [model_name '/Volt_Mode_Switch'], ...
    'Position', [150, 440, 210, 520], 'Inputs', '2', 'Orientation', 'left');

% Output conversion to Hz and V_LL(rms)
add_block('simulink/Sources/Constant', [model_name '/One_pu'], ...
    'Position', [840, 315, 880, 345], 'Value', '1.0');
add_block('simulink/Math Operations/Sum', [model_name '/Freq_pu_Sum'], ...
    'Position', [920, 330, 950, 360], 'Inputs', '++');
add_block('simulink/Math Operations/Gain', [model_name '/To_Hz'], ...
    'Position', [985, 328, 1055, 362], 'Gain', 'f_nom');

add_block('simulink/Math Operations/Sum', [model_name '/Volt_pu_Sum'], ...
    'Position', [920, 455, 950, 485], 'Inputs', '++');
add_block('simulink/Math Operations/Gain', [model_name '/To_V'], ...
    'Position', [985, 453, 1055, 487], 'Gain', 'V_nom');

% Scopes and Outports
add_block('simulink/Sinks/Scope', [model_name '/Frequency_Scope'], 'Position', [1120, 280, 1160, 315]);
add_block('simulink/Sinks/Scope', [model_name '/Voltage_Scope'],   'Position', [1120, 405, 1160, 440]);
add_block('simulink/Sinks/Scope', [model_name '/SOC_Scope'],       'Position', [860, 215, 900, 250]);

add_block('simulink/Sinks/Out1', [model_name '/freq_Hz'],  'Position', [1120, 338, 1150, 352]);
add_block('simulink/Sinks/Out1', [model_name '/V_V'],      'Position', [1120, 463, 1150, 477]);
add_block('simulink/Sinks/Out1', [model_name '/P_inv_kW'],'Position', [860, 128, 890, 142]);
add_block('simulink/Sinks/Out1', [model_name '/P_bat_kW'],'Position', [860, 83,  890, 97]);
add_block('simulink/Sinks/Out1', [model_name '/SOC'],     'Position', [860, 173, 890, 187]);

% =========================================================================
% 2. POPULATE SUBSYSTEM 1: Disturbance_Scenarios
% =========================================================================
sub1 = [model_name '/Disturbance_Scenarios'];
clear_subsystem(sub1);
add_block('simulink/Sources/Constant', [sub1 '/P_pv_Const'],   'Position', [60, 40, 140, 70], 'Value', 'P_pv0_kW');
add_block('simulink/Sources/Step',     [sub1 '/P_load_Step'], 'Position', [60, 110, 140, 145], ...
    'Time', 't_dist', 'Before', 'P_load0_kW', 'After', 'P_load0_kW + dP_load_kW', 'SampleTime', '0');
add_block('simulink/Sources/Step',     [sub1 '/Q_load_Step'], 'Position', [60, 185, 140, 220], ...
    'Time', 't_dist', 'Before', 'Q_load0_kvar', 'After', 'Q_load0_kvar + dQ_load_kvar', 'SampleTime', '0');

add_block('simulink/Sinks/Out1', [sub1 '/P_pv_kW'],     'Position', [240, 48, 270, 62]);
add_block('simulink/Sinks/Out1', [sub1 '/P_load0_kW'],  'Position', [240, 120, 270, 134]);
add_block('simulink/Sinks/Out1', [sub1 '/Q_load0_kvar'],'Position', [240, 195, 270, 209]);

add_line(sub1, 'P_pv_Const/1',  'P_pv_kW/1');
add_line(sub1, 'P_load_Step/1', 'P_load0_kW/1');
add_line(sub1, 'Q_load_Step/1', 'Q_load0_kvar/1');

% =========================================================================
% 3. POPULATE SUBSYSTEM 2: AC_Bus_Load_Model
% =========================================================================
sub2 = [model_name '/AC_Bus_Load_Model'];
clear_subsystem(sub2);
add_block('simulink/Sources/In1', [sub2 '/P_pv_kW'],     'Position', [40, 40, 70, 54]);
add_block('simulink/Sources/In1', [sub2 '/P_load0_kW'],  'Position', [40, 100, 70, 114]);
add_block('simulink/Sources/In1', [sub2 '/Q_load0_kvar'],'Position', [40, 250, 70, 264]);
add_block('simulink/Sources/In1', [sub2 '/d_omega_pu'],  'Position', [40, 160, 70, 174]);
add_block('simulink/Sources/In1', [sub2 '/d_V_pu'],      'Position', [40, 310, 70, 324]);

add_block('simulink/Sources/Constant', [sub2 '/One'], 'Position', [150, 135, 185, 160], 'Value', '1.0');
add_block('simulink/Math Operations/Gain', [sub2 '/K_pf_Gain'], 'Position', [145, 175, 205, 205], 'Gain', 'K_pf');
add_block('simulink/Math Operations/Gain', [sub2 '/K_pv_Gain'], 'Position', [145, 215, 205, 245], 'Gain', 'K_pv');
add_block('simulink/Math Operations/Sum',  [sub2 '/P_factor'],  'Position', [255, 165, 285, 215], 'Inputs', '+++');
add_block('simulink/Math Operations/Product', [sub2 '/P_load_Prod'], 'Position', [340, 105, 380, 145]);
add_block('simulink/Math Operations/Sum',  [sub2 '/Net_P_Sum'], 'Position', [430, 85, 460, 125], 'Inputs', '-+');

add_block('simulink/Math Operations/Gain', [sub2 '/K_qf_Gain'], 'Position', [145, 275, 205, 305], 'Gain', 'K_qf');
add_block('simulink/Math Operations/Gain', [sub2 '/K_qv_Gain'], 'Position', [145, 325, 205, 355], 'Gain', 'K_qv');
add_block('simulink/Math Operations/Sum',  [sub2 '/Q_factor'],  'Position', [255, 285, 285, 335], 'Inputs', '+++');
add_block('simulink/Math Operations/Product', [sub2 '/Q_load_Prod'], 'Position', [340, 265, 380, 305]);

add_block('simulink/Sinks/Out1', [sub2 '/P_inv_req_kW'], 'Position', [520, 98, 550, 112]);
add_block('simulink/Sinks/Out1', [sub2 '/Q_inv_kvar'],   'Position', [520, 278, 550, 292]);

add_line(sub2, 'd_omega_pu/1', 'K_pf_Gain/1', 'autorouting', 'on');
add_line(sub2, 'd_V_pu/1',     'K_pv_Gain/1', 'autorouting', 'on');
add_line(sub2, 'One/1',        'P_factor/1',  'autorouting', 'on');
add_line(sub2, 'K_pf_Gain/1',  'P_factor/2',  'autorouting', 'on');
add_line(sub2, 'K_pv_Gain/1',  'P_factor/3',  'autorouting', 'on');
add_line(sub2, 'P_load0_kW/1', 'P_load_Prod/1', 'autorouting', 'on');
add_line(sub2, 'P_factor/1',   'P_load_Prod/2', 'autorouting', 'on');
add_line(sub2, 'P_pv_kW/1',    'Net_P_Sum/1', 'autorouting', 'on');
add_line(sub2, 'P_load_Prod/1','Net_P_Sum/2', 'autorouting', 'on');
add_line(sub2, 'Net_P_Sum/1',  'P_inv_req_kW/1', 'autorouting', 'on');

add_line(sub2, 'd_omega_pu/1', 'K_qf_Gain/1', 'autorouting', 'on');
add_line(sub2, 'd_V_pu/1',     'K_qv_Gain/1', 'autorouting', 'on');
add_line(sub2, 'One/1',        'Q_factor/1',  'autorouting', 'on');
add_line(sub2, 'K_qf_Gain/1',  'Q_factor/2',  'autorouting', 'on');
add_line(sub2, 'K_qv_Gain/1',  'Q_factor/3',  'autorouting', 'on');
add_line(sub2, 'Q_load0_kvar/1','Q_load_Prod/1', 'autorouting', 'on');
add_line(sub2, 'Q_factor/1',   'Q_load_Prod/2', 'autorouting', 'on');
add_line(sub2, 'Q_load_Prod/1','Q_inv_kvar/1', 'autorouting', 'on');

% =========================================================================
% 4. POPULATE SUBSYSTEM 3: Battery_and_BMS_SOC
% =========================================================================
sub3 = [model_name '/Battery_and_BMS_SOC'];
clear_subsystem(sub3);
add_block('simulink/Sources/In1', [sub3 '/P_inv_req_kW'], 'Position', [40, 60, 70, 74]);

% BMS derating & efficiency via clean MATLAB Function block inside subsystem
add_block('simulink/User-Defined Functions/MATLAB Function', [sub3 '/BMS_Constraint_Logic'], ...
    'Position', [170, 50, 360, 530]);
cfg_bms = get_param([sub3 '/BMS_Constraint_Logic'], 'MATLABFunctionConfiguration');
cfg_bms.FunctionScript = strjoin({
    'function [P_bat_kW, P_inv_actual_kW, dSOC_dt, P_unserved_kW] = fcn(P_inv_req_kW, SOC_k, P_bat_max_kW, P_bat_min_kW, eta_inv, eta_bat_dis, eta_bat_chg, E_bat_kWh, SOC_min, SOC_max, SOC_low_knee, SOC_high_knee)', ...
    'if P_inv_req_kW >= 0', ...
    '    P_bat_req = P_inv_req_kW / eta_inv;', ...
    'else', ...
    '    P_bat_req = P_inv_req_kW * eta_inv;', ...
    'end', ...
    'if SOC_k <= SOC_min', ...
    '    dis_scale = 0.0;', ...
    'elseif SOC_k < SOC_low_knee', ...
    '    dis_scale = (SOC_k - SOC_min) / (SOC_low_knee - SOC_min);', ...
    'else', ...
    '    dis_scale = 1.0;', ...
    'end', ...
    'if SOC_k >= SOC_max', ...
    '    chg_scale = 0.0;', ...
    'elseif SOC_k > SOC_high_knee', ...
    '    chg_scale = (SOC_max - SOC_k) / (SOC_max - SOC_high_knee);', ...
    'else', ...
    '    chg_scale = 1.0;', ...
    'end', ...
    'P_upper = P_bat_max_kW * dis_scale;', ...
    'P_lower = P_bat_min_kW * chg_scale;', ...
    'P_bat_kW = min(max(P_bat_req, P_lower), P_upper);', ...
    'if P_bat_kW >= 0', ...
    '    dSOC_dt = -P_bat_kW / (eta_bat_dis * 3600.0 * E_bat_kWh);', ...
    '    P_inv_actual_kW = P_bat_kW * eta_inv;', ...
    'else', ...
    '    dSOC_dt = -(eta_bat_chg * P_bat_kW) / (3600.0 * E_bat_kWh);', ...
    '    P_inv_actual_kW = P_bat_kW / eta_inv;', ...
    'end', ...
    'P_unserved_kW = max(0.0, P_inv_req_kW - P_inv_actual_kW);'
}, newline);

% Parameter constants for BMS block (spaced cleanly with ShowName off)
bms_consts = {'P_bat_max_kW','P_bat_min_kW','eta_inv','eta_bat_dis','eta_bat_chg', ...
              'E_bat_kWh','SOC_min','SOC_max','SOC_low_knee','SOC_high_knee'};
for idx = 1 : length(bms_consts)
    y_pos = 135 + 40 * (idx - 1);
    cname = [sub3 '/C_' bms_consts{idx}];
    add_block('simulink/Sources/Constant', cname, 'Position', [20, y_pos, 115, y_pos + 24], ...
        'Value', bms_consts{idx}, 'ShowName', 'off');
    add_line(sub3, ['C_' bms_consts{idx} '/1'], ['BMS_Constraint_Logic/' num2str(idx + 2)], 'autorouting', 'on');
end

add_block('simulink/Continuous/Integrator', [sub3 '/SOC_Integrator'], ...
    'Position', [435, 325, 480, 365], 'InitialCondition', 'SOC_init', ...
    'LimitOutput', 'on', 'UpperSaturationLimit', 'SOC_max', 'LowerSaturationLimit', 'SOC_min');

add_block('simulink/Sinks/Out1', [sub3 '/P_bat_kW'],        'Position', [560, 103, 590, 117]);
add_block('simulink/Sinks/Out1', [sub3 '/P_inv_actual_kW'], 'Position', [560, 223, 590, 237]);
add_block('simulink/Sinks/Out1', [sub3 '/SOC'],             'Position', [560, 338, 590, 352]);
add_block('simulink/Sinks/Out1', [sub3 '/P_unserved_kW'],   'Position', [560, 463, 590, 477]);

add_line(sub3, 'P_inv_req_kW/1',         'BMS_Constraint_Logic/1', 'autorouting', 'on');
add_line(sub3, 'SOC_Integrator/1',       'BMS_Constraint_Logic/2', 'autorouting', 'on');
add_line(sub3, 'BMS_Constraint_Logic/1', 'P_bat_kW/1',             'autorouting', 'on');
add_line(sub3, 'BMS_Constraint_Logic/2', 'P_inv_actual_kW/1',      'autorouting', 'on');
add_line(sub3, 'BMS_Constraint_Logic/3', 'SOC_Integrator/1',       'autorouting', 'on');
add_line(sub3, 'SOC_Integrator/1',       'SOC/1',                  'autorouting', 'on');
add_line(sub3, 'BMS_Constraint_Logic/4', 'P_unserved_kW/1',        'autorouting', 'on');

% =========================================================================
% 5. POPULATE SUBSYSTEM 4: Case_A_Droop_Controller
% =========================================================================
sub4 = [model_name '/Case_A_Droop_Controller'];
clear_subsystem(sub4);
add_block('simulink/Sources/In1', [sub4 '/P_inv_pu'],     'Position', [40, 60, 70, 74]);
add_block('simulink/Sources/In1', [sub4 '/Q_inv_pu'],     'Position', [40, 220, 70, 234]);
add_block('simulink/Sources/In1', [sub4 '/P_deficit_pu'], 'Position', [40, 135, 70, 149]);

% Subtract P_ref_pu before LPF so steady-state initial state is zero
add_block('simulink/Sources/Constant', [sub4 '/P_ref_pu_Const'], 'Position', [40, 95, 95, 118], 'Value', 'P_ref_pu');
add_block('simulink/Math Operations/Sum', [sub4 '/dP_Sum'], 'Position', [135, 60, 165, 95], 'Inputs', '+-');
add_block('simulink/Continuous/Transfer Fcn', [sub4 '/LPF_dP'], ...
    'Position', [205, 58, 295, 96], 'Numerator', '[1]', 'Denominator', '[tau_p 1]');
add_block('simulink/Math Operations/Gain', [sub4 '/Droop_mp'], 'Position', [335, 60, 405, 94], 'Gain', '-mp_pu');

% Deficit frequency collapse path (matches droop_controller.m)
add_block('simulink/Continuous/Transfer Fcn', [sub4 '/Deficit_Collapse'], ...
    'Position', [205, 125, 320, 165], 'Numerator', '[-1]', 'Denominator', '[0.5 D_droop_pu]');
add_block('simulink/Math Operations/Sum', [sub4 '/dOmega_Sum'], 'Position', [445, 70, 475, 110], 'Inputs', '++');

% Q-V droop (subtract Q_ref_pu before LPF so IC = 0)
add_block('simulink/Sources/Constant', [sub4 '/Q_ref_pu_Const'], 'Position', [40, 260, 95, 283], 'Value', 'Q_ref_pu');
add_block('simulink/Math Operations/Sum', [sub4 '/dQ_Sum'], 'Position', [135, 220, 165, 255], 'Inputs', '+-');
add_block('simulink/Continuous/Transfer Fcn', [sub4 '/LPF_dQ'], ...
    'Position', [205, 218, 295, 256], 'Numerator', '[1]', 'Denominator', '[tau_q 1]');
add_block('simulink/Math Operations/Gain', [sub4 '/Droop_nq'], 'Position', [335, 220, 405, 254], 'Gain', '-nq_pu');

add_block('simulink/Sinks/Out1', [sub4 '/d_omega_pu'], 'Position', [520, 83, 550, 97]);
add_block('simulink/Sinks/Out1', [sub4 '/d_V_pu'],     'Position', [520, 230, 550, 244]);

add_line(sub4, 'P_inv_pu/1',        'dP_Sum/1',           'autorouting', 'on');
add_line(sub4, 'P_ref_pu_Const/1',  'dP_Sum/2',           'autorouting', 'on');
add_line(sub4, 'dP_Sum/1',          'LPF_dP/1',           'autorouting', 'on');
add_line(sub4, 'LPF_dP/1',          'Droop_mp/1',         'autorouting', 'on');
add_line(sub4, 'P_deficit_pu/1',    'Deficit_Collapse/1', 'autorouting', 'on');
add_line(sub4, 'Droop_mp/1',        'dOmega_Sum/1',       'autorouting', 'on');
add_line(sub4, 'Deficit_Collapse/1','dOmega_Sum/2',       'autorouting', 'on');
add_line(sub4, 'dOmega_Sum/1',      'd_omega_pu/1',       'autorouting', 'on');

add_line(sub4, 'Q_inv_pu/1',        'dQ_Sum/1',           'autorouting', 'on');
add_line(sub4, 'Q_ref_pu_Const/1',  'dQ_Sum/2',           'autorouting', 'on');
add_line(sub4, 'dQ_Sum/1',          'LPF_dQ/1',           'autorouting', 'on');
add_line(sub4, 'LPF_dQ/1',          'Droop_nq/1',         'autorouting', 'on');
add_line(sub4, 'Droop_nq/1',        'd_V_pu/1',           'autorouting', 'on');

% =========================================================================
% 6. POPULATE SUBSYSTEM 5: Case_B_Virtual_Inertia_Controller
% =========================================================================
sub5 = [model_name '/Case_B_Virtual_Inertia_Controller'];
clear_subsystem(sub5);
add_block('simulink/Sources/In1', [sub5 '/P_inv_pu'],     'Position', [40, 80, 70, 94]);
add_block('simulink/Sources/In1', [sub5 '/Q_inv_pu'],     'Position', [40, 230, 70, 244]);
add_block('simulink/Sources/In1', [sub5 '/P_deficit_pu'], 'Position', [40, 125, 70, 139]);

add_block('simulink/Sources/Constant', [sub5 '/P_ref_pu_Const'], 'Position', [40, 35, 95, 58], 'Value', 'P_ref_pu');
add_block('simulink/Math Operations/Sum', [sub5 '/Swing_Sum'], 'Position', [185, 65, 220, 145], 'Inputs', '+---');
add_block('simulink/Math Operations/Gain', [sub5 '/Inv_M_virt'], 'Position', [265, 88, 345, 122], 'Gain', '1/M_virt');
add_block('simulink/Continuous/Integrator', [sub5 '/Virtual_Rotor'], 'Position', [385, 85, 425, 125], 'InitialCondition', '0.0');
add_block('simulink/Math Operations/Gain', [sub5 '/D_eff_Feedback'], 'Position', [270, 165, 350, 198], 'Gain', 'D_eff_pu', 'Orientation', 'left');

% Q-V droop (same as Case A)
add_block('simulink/Sources/Constant', [sub5 '/Q_ref_pu_Const'], 'Position', [40, 270, 95, 293], 'Value', 'Q_ref_pu');
add_block('simulink/Math Operations/Sum', [sub5 '/dQ_Sum'], 'Position', [155, 230, 185, 265], 'Inputs', '+-');
add_block('simulink/Continuous/Transfer Fcn', [sub5 '/LPF_dQ'], 'Position', [225, 228, 315, 266], 'Numerator', '[1]', 'Denominator', '[tau_q 1]');
add_block('simulink/Math Operations/Gain', [sub5 '/Droop_nq'], 'Position', [355, 230, 425, 264], 'Gain', '-nq_pu');

add_block('simulink/Sinks/Out1', [sub5 '/d_omega_pu'], 'Position', [520, 98, 550, 112]);
add_block('simulink/Sinks/Out1', [sub5 '/d_V_pu'],     'Position', [520, 240, 550, 254]);

add_line(sub5, 'P_ref_pu_Const/1', 'Swing_Sum/1',      'autorouting', 'on');
add_line(sub5, 'P_inv_pu/1',       'Swing_Sum/2',      'autorouting', 'on');
add_line(sub5, 'P_deficit_pu/1',   'Swing_Sum/3',      'autorouting', 'on');
add_line(sub5, 'D_eff_Feedback/1', 'Swing_Sum/4',      'autorouting', 'on');
add_line(sub5, 'Swing_Sum/1',      'Inv_M_virt/1',     'autorouting', 'on');
add_line(sub5, 'Inv_M_virt/1',     'Virtual_Rotor/1',  'autorouting', 'on');
add_line(sub5, 'Virtual_Rotor/1',  'd_omega_pu/1',     'autorouting', 'on');
add_line(sub5, 'Virtual_Rotor/1',  'D_eff_Feedback/1', 'autorouting', 'on');

add_line(sub5, 'Q_inv_pu/1',       'dQ_Sum/1',         'autorouting', 'on');
add_line(sub5, 'Q_ref_pu_Const/1', 'dQ_Sum/2',         'autorouting', 'on');
add_line(sub5, 'dQ_Sum/1',         'LPF_dQ/1',         'autorouting', 'on');
add_line(sub5, 'LPF_dQ/1',         'Droop_nq/1',       'autorouting', 'on');
add_line(sub5, 'Droop_nq/1',       'd_V_pu/1',         'autorouting', 'on');

% =========================================================================
% 7. WIRE TOP-LEVEL CONNECTIONS
% =========================================================================
add_line(model_name, 'Disturbance_Scenarios/1', 'AC_Bus_Load_Model/1', 'autorouting', 'on');
add_line(model_name, 'Disturbance_Scenarios/2', 'AC_Bus_Load_Model/2', 'autorouting', 'on');
add_line(model_name, 'Disturbance_Scenarios/3', 'AC_Bus_Load_Model/3', 'autorouting', 'on');

add_line(model_name, 'AC_Bus_Load_Model/1',   'Battery_and_BMS_SOC/1', 'autorouting', 'on');
add_line(model_name, 'AC_Bus_Load_Model/1',   'Inv_P_base/1',          'autorouting', 'on');
add_line(model_name, 'AC_Bus_Load_Model/2',   'Inv_Q_base/1',          'autorouting', 'on');
add_line(model_name, 'Battery_and_BMS_SOC/4', 'Deficit_P_base/1',      'autorouting', 'on');

% Feed pu measurements to Case A and Case B
add_line(model_name, 'Inv_P_base/1',     'Case_A_Droop_Controller/1',           'autorouting', 'on');
add_line(model_name, 'Inv_Q_base/1',     'Case_A_Droop_Controller/2',           'autorouting', 'on');
add_line(model_name, 'Deficit_P_base/1', 'Case_A_Droop_Controller/3',           'autorouting', 'on');
add_line(model_name, 'Inv_P_base/1',     'Case_B_Virtual_Inertia_Controller/1', 'autorouting', 'on');
add_line(model_name, 'Inv_Q_base/1',     'Case_B_Virtual_Inertia_Controller/2', 'autorouting', 'on');
add_line(model_name, 'Deficit_P_base/1', 'Case_B_Virtual_Inertia_Controller/3', 'autorouting', 'on');

% Controller selection switches
add_line(model_name, 'Ctrl_Mode_Select/1',                  'Freq_Mode_Switch/1', 'autorouting', 'on');
add_line(model_name, 'Case_A_Droop_Controller/1',           'Freq_Mode_Switch/2', 'autorouting', 'on');
add_line(model_name, 'Case_B_Virtual_Inertia_Controller/1', 'Freq_Mode_Switch/3', 'autorouting', 'on');

add_line(model_name, 'Ctrl_Mode_Select/1',                  'Volt_Mode_Switch/1', 'autorouting', 'on');
add_line(model_name, 'Case_A_Droop_Controller/2',           'Volt_Mode_Switch/2', 'autorouting', 'on');
add_line(model_name, 'Case_B_Virtual_Inertia_Controller/2', 'Volt_Mode_Switch/3', 'autorouting', 'on');

% Feedback to AC bus load model
add_line(model_name, 'Freq_Mode_Switch/1', 'AC_Bus_Load_Model/4', 'autorouting', 'on');
add_line(model_name, 'Volt_Mode_Switch/1', 'AC_Bus_Load_Model/5', 'autorouting', 'on');

% Outputs (Hz, V, P_bat, P_inv, SOC) with signal labels
add_line(model_name, 'One_pu/1',           'Freq_pu_Sum/1', 'autorouting', 'on');
add_line(model_name, 'Freq_Mode_Switch/1', 'Freq_pu_Sum/2', 'autorouting', 'on');
hF = add_line(model_name, 'Freq_pu_Sum/1', 'To_Hz/1',       'autorouting', 'on'); set_param(hF, 'Name', 'f_pu');
hHz = add_line(model_name, 'To_Hz/1',      'freq_Hz/1',     'autorouting', 'on'); set_param(hHz, 'Name', 'freq_Hz');
add_line(model_name, 'To_Hz/1',            'Frequency_Scope/1', 'autorouting', 'on');

add_line(model_name, 'One_pu/1',           'Volt_pu_Sum/1', 'autorouting', 'on');
add_line(model_name, 'Volt_Mode_Switch/1', 'Volt_pu_Sum/2', 'autorouting', 'on');
add_line(model_name, 'Volt_pu_Sum/1',      'To_V/1',        'autorouting', 'on');
hV = add_line(model_name, 'To_V/1',        'V_V/1',         'autorouting', 'on'); set_param(hV, 'Name', 'V_V');
add_line(model_name, 'To_V/1',             'Voltage_Scope/1', 'autorouting', 'on');

hPb = add_line(model_name, 'Battery_and_BMS_SOC/1', 'P_bat_kW/1',  'autorouting', 'on'); set_param(hPb, 'Name', 'P_bat_kW');
hPi = add_line(model_name, 'Battery_and_BMS_SOC/2', 'P_inv_kW/1',  'autorouting', 'on'); set_param(hPi, 'Name', 'P_inv_kW');
hSc = add_line(model_name, 'Battery_and_BMS_SOC/3', 'SOC/1',       'autorouting', 'on'); set_param(hSc, 'Name', 'SOC');
add_line(model_name, 'Battery_and_BMS_SOC/3', 'SOC_Scope/1', 'autorouting', 'on');

% Save model
save_system(model_name, slx_path);
fprintf('Saved Simulink model to: %s\n', slx_path);

% =========================================================================
% 8. VERIFY SIMULINK EXECUTION (CASE A & CASE B ON SCENARIO 1)
% =========================================================================
assignin('base', 'ctrl_mode', 1);
simA = sim(model_name);
fA_sim   = simA.yout{1}.Values.Data;
vA_sim   = simA.yout{2}.Values.Data;
socA_sim = simA.yout{5}.Values.Data;

assignin('base', 'ctrl_mode', 2);
simB = sim(model_name);
fB_sim   = simB.yout{1}.Values.Data;
vB_sim   = simB.yout{2}.Values.Data;
socB_sim = simB.yout{5}.Values.Data;

% Compare against MATLAB_Scripts/microgrid_model.m reference computed earlier
fprintf('Simulink vs MATLAB Script Verification (Scenario 1):\n');
fprintf('  Case A max |df| = %.4e Hz, max |dV| = %.4e V, max |dSOC| = %.4e\n', ...
    max(abs(fA_sim - mA.freq_Hz)), max(abs(vA_sim - mA.V_V)), max(abs(socA_sim - mA.SOC)));
fprintf('  Case B max |df| = %.4e Hz, max |dV| = %.4e V, max |dSOC| = %.4e\n', ...
    max(abs(fB_sim - mB.freq_Hz)), max(abs(vB_sim - mB.V_V)), max(abs(socB_sim - mB.SOC)));

% =========================================================================
% 9. EXPORT HIGH-RESOLUTION BLOCK DIAGRAM SCREENSHOTS
% =========================================================================
open_system(model_name);
print(['-s' model_name], '-dpng', '-r250', fullfile(simulink_dir, 'simulink_top_level.png'));
open_system(sub4);
print(['-s' sub4], '-dpng', '-r250', fullfile(simulink_dir, 'simulink_case_a_droop.png'));
open_system(sub5);
print(['-s' sub5], '-dpng', '-r250', fullfile(simulink_dir, 'simulink_case_b_virtual_inertia.png'));
open_system(sub3);
print(['-s' sub3], '-dpng', '-r250', fullfile(simulink_dir, 'simulink_battery_soc.png'));
open_system(sub2);
print(['-s' sub2], '-dpng', '-r250', fullfile(simulink_dir, 'simulink_ac_bus_load.png'));

close_system(model_name, 0);
fprintf('Exported 5 Simulink block diagram PNGs to Simulink_Model/.\n');

function clear_subsystem(sub_path)
    lines = find_system(sub_path, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
    delete_line(lines);
    blocks = find_system(sub_path, 'SearchDepth', 1, 'Type', 'Block');
    for k = 1 : length(blocks)
        if ~strcmp(blocks{k}, sub_path)
            delete_block(blocks{k});
        end
    end
end
