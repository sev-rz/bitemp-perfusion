
%  TERUMO FX-15 — IDEALIZED REAL-TIME simulation WITH VARIABILITY

L  = 0.20;
Nx = 220;
x  = linspace(0, L, Nx);

Ny_w = 20;
Ny_s = 10;
Ny_b = 20;
Ny   = Ny_w + Ny_s + Ny_b;

T_water = 37.0;
T_blood_start = 4.0;
T_blood_target = 37.0;
ramp_rate = 0.5;                   % mean warming rate 

% Mean path stays close to 0.5 °C/min, but instantaneous change is not
amp_base = 0.45;                   % baseline uncertainty band [°C]
wave1_amp = 0.18;                  % slow oscillation [°C]
wave2_amp = 0.08;                  % small irregularity [°C]


t_total_min = 66;
dt_anim_sec = 0.2;                 % pause between frames [s]
speedup     = 60;                  

t_sim_sec_total = t_total_min * 60;
t_vec = 0 : dt_anim_sec*speedup : t_sim_sec_total;
t_min_vec = t_vec / 60;

% VARIABLE TRAJECTORIES 
T_mean = min(T_blood_start + ramp_rate * t_min_vec, T_blood_target);
epsi           = 0.56;

shape_factor = sin(pi * t_min_vec / t_total_min).^1.2;
nonlinear_offset = shape_factor .* ...
    (wave1_amp * sin(2*pi*t_min_vec/14) + wave2_amp * sin(2*pi*t_min_vec/5.5 + 0.9));

T_blood_var = T_mean + nonlinear_offset;
T_blood_var = max(T_blood_var, T_blood_start);
T_blood_var = min(T_blood_var, T_blood_target);
T_blood_var(1) = T_blood_start;

band = amp_base * (0.35 + 0.65 * shape_factor);
T_low = max(T_blood_var - band, T_blood_start);
T_high = min(T_blood_var + band, T_blood_target);


fig = figure('Color',[0.05 0.05 0.08], 'Position',[80 80 1280 710]);

ax1 = subplot(1,2,1);
T_field0 = zeros(Ny, Nx);
hImg = imagesc(ax1, x*100, 1:Ny, T_field0);
set(ax1, 'YDir','normal', 'XTick',[], 'YTick',[], 'Color',[0.05 0.05 0.08]);
colormap(ax1, turbo);
caxis(ax1, [0 40]);
axis(ax1, 'tight');
hold(ax1, 'on');
yline(ax1, Ny_w+0.5, 'w-', 'LineWidth',1.2);
yline(ax1, Ny_w+Ny_s+0.5, 'w-', 'LineWidth',1.2);
hTitle = title(ax1, 'Time = 0.0 min | Perfusate = 4.00°C | Range = ±0.16°C', ...
    'Color','w', 'FontSize',11, 'FontWeight','bold');
text(ax1, -1.5, Ny_w/2, 'Water', 'Color','w', 'FontSize',10, 'Rotation',90, 'HorizontalAlignment','center');
text(ax1, -1.5, Ny_w + Ny_s/2, 'Wall', 'Color','w', 'FontSize',10, 'Rotation',90, 'HorizontalAlignment','center');
text(ax1, -1.5, Ny_w + Ny_s + Ny_b/2, 'Perfusate', 'Color','w', 'FontSize',10, 'Rotation',90, 'HorizontalAlignment','center');

hold(ax1, 'off');

cb = colorbar(ax1);
cb.Color = 'w';
cb.Label.String = 'Temperature (°C)';
cb.Label.Color = 'w';
cb.FontSize = 10;

ax2 = subplot(1,2,2);
hold(ax2, 'on');
grid(ax2, 'on');
set(ax2,'Color',[0.08 0.08 0.12],'XColor','w','YColor','w', ...
    'GridColor',[0.3 0.3 0.3],'GridAlpha',0.4);
xlim(ax2, [0 t_total_min]);
ylim(ax2, [0 42]);
xlabel(ax2, 'Time (min)', 'Color','w', 'FontSize',10);
ylabel(ax2, 'Temperature (°C)', 'Color','w', 'FontSize',10);
title(ax2, 'Perfusate Rewarming with Realistic Variability', 'Color','w', 'FontSize',11, 'FontWeight','bold');
plot(ax2, [0 t_total_min], [T_water T_water], '--', 'Color',[0.4 0.7 1], 'LineWidth',1.8, 'DisplayName','Water = 37°C');
plot(ax2, t_min_vec, T_mean, '--', 'Color',[0.3 0.9 0.5], 'LineWidth',1.6, 'DisplayName','Mean 0.5°C/min');
hFill = fill(ax2, [t_min_vec, fliplr(t_min_vec)], [T_low, fliplr(T_high)], ...
    [1 0.55 0.1], 'FaceAlpha',0.18, 'EdgeColor','none', 'DisplayName','Expected range');
animated_blood = animatedline(ax2, 'Color',[1 0.55 0.1], 'LineWidth',2.8, 'DisplayName','Perfusate trajectory');
legend(ax2, 'Location','southeast', 'TextColor','w', 'Color',[0.1 0.1 0.15], ...
    'EdgeColor',[0.3 0.3 0.3], 'FontSize',9);

annotation_str = sprintf(...
    '\\epsilon = %.2f ', ...
    epsi );
text(ax2, 1, 5.5, annotation_str, ...
    'Color','w', 'FontSize',9, ...
    'BackgroundColor',[0.1 0.1 0.18], ...
    'EdgeColor',[0.4 0.4 0.5], ...
    'VerticalAlignment','bottom');

sgtitle(fig, 'FX-15 Heat Transition with Nonlinear Variability', 'Color','w', 'FontSize',14, 'FontWeight','bold');
set(fig, 'InvertHardcopy', 'off');

save_video = true;

video_folder = pwd;   

video_name = 'fx15HopetoNMPrewarmingSimulation.mp4';
video_file = fullfile(video_folder, video_name);

if save_video
    v = VideoWriter(video_file, 'MPEG-4');
    v.FrameRate = 20;
    v.Quality = 100;
    open(v);
    fprintf('Saving video to:\n%s\n', video_file);
end

% lopp
for k = 1:numel(t_vec)
    t_min = t_min_vec(k);
    T_blood = T_blood_var(k);
    local_band = band(k);

    T_field = zeros(Ny, Nx);
    T_field(1:Ny_w, :) = T_water;

    wall_profile = linspace(T_water, T_blood, Ny_s)';
    T_field(Ny_w+1:Ny_w+Ny_s, :) = repmat(wall_profile, 1, Nx);

    x_mod = 0.12 * sin(2*pi*(x/L) + 2*pi*t_min/9);
    blood_profile = T_blood + x_mod;
    blood_profile = max(min(blood_profile, T_blood_target), T_blood_start);
    T_field(Ny_w+Ny_s+1:Ny, :) = repmat(blood_profile, Ny_b, 1);

    T_field = imgaussfilt(T_field, 1.0);

    set(hImg, 'CData', T_field);
    set(hTitle, 'String', sprintf('Time = %.1f min | Perfusate = %.2f°C | Range = \x00B1%.2f°C', t_min, T_blood, local_band));

    addpoints(animated_blood, t_min, T_blood);
    drawnow;
    pause(dt_anim_sec);

    if save_video
        frame = getframe(fig);
        writeVideo(v, frame);
    end
end

if save_video
    close(v);
end