% =========================================================================
% 0D Windkessel Simulation for Ex-Vivo Liver Perfusion (PV Branch)
% =========================================================================
clear; clc; close all;

%% 1. SYSTEM PARAMETERS (Based on your provided data)
% Target Flow & Pressure
Q_mean_ml_min = 1200;           % Mean PV flow rate (mL/min)
Q_mean = Q_mean_ml_min / 60;    % Convert to mL/s (20 mL/s)
P_mean = 9;                     % Target PV pressure (mmHg)

% Peristaltic Pump Dynamics
RPM_max = 350;
Q_max = 1500;
RPM = (Q_mean_ml_min / Q_max) * RPM_max; % Calculated operating RPM (~280)
num_rollers = 3;                % Standard peristaltic pump roller count
f_Hz = (RPM / 60) * num_rollers; % Pulse frequency in Hz (~14 Hz)

%% 2. WINDKESSEL COMPONENTS (Resistance & Compliance)
% Resistance (R) = Pressure / Flow
% This represents the resistance from your pinch valve + liver bed
R = P_mean / Q_mean;            % units: mmHg / (mL/s)

% Compliance (C) = Volume / Pressure
% We will simulate two scenarios to show the difference
C_rigid = 0.02;     % Scenario A: Just rigid tubing (No dampener)
C_damped = 3.0;     % Scenario B: With a pulse dampener / air chamber

%% 3. INPUT FLOW FUNCTION (Pump waveform)
% We model the peristaltic pump as a baseline flow + a sinusoidal ripple
% Let's assume a 60% ripple fluctuation from the rollers
ripple_fraction = 0.60; 
Q_in = @(t) Q_mean + ripple_fraction * Q_mean * sin(2 * pi * f_Hz * t);

%% 4. DIFFERENTIAL EQUATION DEFINITION
% The core Windkessel ODE: dP/dt = (1/C) * (Q_in - P/R)
dPdt = @(t, P, C) (1/C) * (Q_in(t) - P/R);

%% 5. SOLVE THE DIFFERENTIAL EQUATION USING ODE45
tspan = [0, 1.5]; % Simulate 1.5 seconds of time
P0 = P_mean;      % Initial condition: start at target mean pressure

% Solve for Scenario A (Rigid Tubing)
[t1, P_rigid] = ode45(@(t,P) dPdt(t, P, C_rigid), tspan, P0);
Q_out_rigid = P_rigid / R; % Delivered flow = Pressure / Resistance

% Solve for Scenario B (Damped / Compliant)
[t2, P_damped] = ode45(@(t,P) dPdt(t, P, C_damped), tspan, P0);
Q_out_damped = P_damped / R;

%% 6. PLOTTING THE RESULTS
figure('Name', 'Perfusion Circuit Simulation: PV Branch', 'Color', 'w', 'Position', [100 100 900 700]);

% --- Plot 1: The Raw Input Flow from Pump ---
subplot(3,1,1)
fplot(Q_in, [0 1.5], 'k', 'LineWidth', 1.5)
title('Raw Peristaltic Pump Flow (Q_{in}) into the Circuit');
ylabel('Flow (mL/s)');
xlabel('Time (s)');
grid on; hold on;
yline(Q_mean, 'r--', 'Mean Flow (20 mL/s)', 'LabelHorizontalAlignment', 'left');
ylim([0 35]);

% --- Plot 2: Resulting Pressure Profile ---
subplot(3,1,2)
plot(t1, P_rigid, 'r', 'LineWidth', 1.2)
hold on;
plot(t2, P_damped, 'b', 'LineWidth', 2)
title('Pressure Before the Liver (P)');
ylabel('Pressure (mmHg)');
xlabel('Time (s)');
legend('Rigid Circuit (Pulsatile)', 'With Dampener (Continuous)', 'Location', 'northeast');
grid on;
ylim([0 18]);

% --- Plot 3: Resulting Flow Delivered to Organ ---
subplot(3,1,3)
plot(t1, Q_out_rigid.*60, 'r', 'LineWidth', 1.2) % Converted back to mL/min
hold on;
plot(t2, Q_out_damped.*60, 'b', 'LineWidth', 2)
title('Actual Flow Delivered into the Portal Vein (Q_{out})');
ylabel('Flow (mL/min)');
xlabel('Time (s)');
grid on;
yline(1200, 'k--', 'Target PV Flow (1200 mL/min)', 'LabelHorizontalAlignment', 'left');
ylim([0 2400]);

% Formatting
sgtitle('0D Simulation: Dampening High-Frequency Peristaltic Pulsatility');