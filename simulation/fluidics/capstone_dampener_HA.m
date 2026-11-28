% =========================================================================
% 0D Windkessel Simulation: HA Branch with Active Pneumatic Damping
% CORRECTED: Dynamic Impedance + Steady-State Cropping
% =========================================================================
clear; clc; close all;

%% 1. SYSTEM PARAMETERS (HA Branch)
Q_mean_ml_min = 375;           % Target HA mean flow (mL/min)
Q_mean = Q_mean_ml_min / 60;   % Convert to mL/s (6.25 mL/s)
P_mean = 40;                   % Target HA mean pressure (mmHg)

% Peristaltic Pump Dynamics
RPM_max = 350;
Q_max = 1500;
RPM = (Q_mean_ml_min / Q_max) * RPM_max; % Calculated RPM (~87.5)
num_rollers = 3;                
f_pump = (RPM / 60) * num_rollers;       % Fast parasitic frequency (~4.38 Hz)

% Physiological Target Dynamics
f_heart = 1.0;                 % Target human heart rate (1 Hz = 60 BPM)

%% 2. WINDKESSEL COMPONENTS
R = P_mean / Q_mean;           % Required Pinch Valve Resistance (6.4 mmHg*s/mL)
C_rigid = 0.02;                % Rigid tubing (No dampener)
C_damped = 1.0;                % Pneumatic compliance chamber

%% 3. INPUT FLOW FUNCTIONS
% Raw peristaltic flow from the pump
ripple_fraction = 0.60; 
Q_pump = @(t) Q_mean + ripple_fraction * Q_mean * sin(2 * pi * f_pump * t);

% Active Pneumatic Injection (Using Dynamic Impedance)
target_pulse_amp_mmHg = 12; % Set to +/- 12 mmHg for pronounced dips/ups
omega = 2 * pi * f_heart;
impedance = R / sqrt(1 + (omega * R * C_damped)^2); 
amp_active = target_pulse_amp_mmHg / impedance;  % Required flow injection 
Q_active = @(t) amp_active * sin(omega * t);

% Total equivalent flow entering the node under Active control
Q_total_active = @(t) Q_pump(t) + Q_active(t);

%% 4. DIFFERENTIAL EQUATIONS
dPdt_rigid   = @(t, P) (1/C_rigid)  * (Q_pump(t) - P/R);
dPdt_passive = @(t, P) (1/C_damped) * (Q_pump(t) - P/R);
dPdt_active  = @(t, P) (1/C_damped) * (Q_total_active(t) - P/R);

%% 5. SOLVE THE ODEs (Run for 20 seconds to allow stabilization)
tspan = [0, 20]; 
P0 = P_mean;    

[t1, P_rigid]   = ode45(dPdt_rigid, tspan, P0);
[t2, P_passive] = ode45(dPdt_passive, tspan, P0);
[t3, P_active]  = ode45(dPdt_active, tspan, P0);

% Calculate Outflow (Q = P/R) and convert to mL/min
Q_out_rigid   = (P_rigid / R) * 60;
Q_out_passive = (P_passive / R) * 60;
Q_out_active  = (P_active / R) * 60;

%% 6. PLOTTING THE RESULTS (Crop to the last 3 seconds)
% Find logical indices for data between 17 and 20 seconds
idx1 = t1 >= 17;
idx2 = t2 >= 17;
idx3 = t3 >= 17;

figure('Name', 'Perfusion Circuit Simulation: HA Branch', 'Color', 'w', 'Position', [150 150 900 800]);

% --- Plot 1: Input Flow from Pump & Air Valve ---
subplot(3,1,1)
plot(t1(idx1)-17, Q_pump(t1(idx1)), 'r:', 'LineWidth', 1.2); hold on;
plot(t3(idx3)-17, Q_total_active(t3(idx3)), 'b-', 'LineWidth', 1.5);
title('Net Flow Acting on Chamber (Peristaltic Pump + Pneumatic Displacement)');
ylabel('Flow (mL/s)');
xlabel('Time (s)');
legend('Raw Pump Flow', 'Active Pneumatic Injection', 'Location', 'southeast');
grid on;
ylim([-80 100]); 
xlim([0 3]);

% --- Plot 2: Resulting Pressure Profile ---
subplot(3,1,2)
plot(t1(idx1)-17, P_rigid(idx1), 'r:', 'LineWidth', 1.2); hold on;
plot(t2(idx2)-17, P_passive(idx2), 'k--', 'LineWidth', 2);
plot(t3(idx3)-17, P_active(idx3), 'b-', 'LineWidth', 1.5);
title('Pressure Before the Liver (HA Branch)');
ylabel('Pressure (mmHg)');
xlabel('Time (s)');
legend('Rigid Circuit', 'Passive Damper', 'Active Damper', 'Location', 'northeast');
grid on;
ylim([15 65]);
xlim([0 3]);
yline(40, 'k-', 'Mean 40 mmHg', 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');

% --- Plot 3: Resulting Flow Delivered to Organ ---
subplot(3,1,3)
plot(t1(idx1)-17, Q_out_rigid(idx1), 'r:', 'LineWidth', 1.2); hold on;
plot(t2(idx2)-17, Q_out_passive(idx2), 'k--', 'LineWidth', 2);
plot(t3(idx3)-17, Q_out_active(idx3), 'b-', 'LineWidth', 1.5);
title('Actual Flow Delivered into the Hepatic Artery');
ylabel('Flow (mL/min)');
xlabel('Time (s)');
grid on;
ylim([100 650]);
xlim([0 3]);
yline(375, 'k-', 'Target Mean HA Flow', 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');
legend('Rigid Circuit', 'Passive Damper', 'Active Damper', 'Location', 'northeast')
sgtitle('Synthesizing Physiological HA Flow via Active Pneumatic Modulation');