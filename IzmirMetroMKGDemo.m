function fig = IzmirMetroMKGDemo()
% IZMIRMETROMKGDEMO - Mobility Knowledge Graph (MKG) with Izmir Metro Network
% Live Presentation Demo (Controller).
%
% This application is the controller entry point that connects the model 
% (initializeModelData.m), the view (buildDemoUI.m), the joint NMF solver 
% (runJointNMF.m), arrow drawing (drawTripArrow.m), and spatiotemporal 
% predictions logic (calculateSimulatedPredictions.m).
%
% To run, type in the MATLAB command line:
% >> IzmirMetroMKGDemo

    % --- 1. Initialize Model Data (Load CSV, Weights, Profiles, Joint NMF) ---
    [model_data, x_coords, y_coords, station_types] = initializeModelData();
    
    station_names = model_data.station_names;
    n_stations = model_data.n_stations;
    T_matrix = model_data.T_matrix;
    S_matrix = model_data.S_matrix;
    W_profiles = model_data.W_profiles;
    Pref = model_data.Pref;
    Vs = model_data.Vs;
    Vt = model_data.Vt;
    Q_latent = model_data.Q_latent;
    
    range_x = max(x_coords) - min(x_coords);
    range_y = max(y_coords) - min(y_coords);

    % --- 2. Build Programmatic GUI ---
    [fig, ui_handles] = buildDemoUI(station_names, @updateApp);

    % --- 3. Interactive Update Function (Callback) ---
    function updateApp(~, ~)
        % 3.1. Read Selected Parameters
        origin_name = ui_handles.dd_origin.Value;
        origin_idx = find(strcmp(station_names, origin_name));
        hour = round(ui_handles.sld_hour.Value);

        % Read and normalize slider values (Online Weight Tuning)
        raw_alpha = ui_handles.sld_alpha.Value;
        raw_beta = ui_handles.sld_beta.Value;
        raw_gamma = ui_handles.sld_gamma.Value;
        sum_w = raw_alpha + raw_beta + raw_gamma;
        if sum_w > 0
            w_alpha = raw_alpha / sum_w;
            w_beta = raw_beta / sum_w;
            w_gamma = raw_gamma / sum_w;
        else
            w_alpha = 1/3;
            w_beta = 1/3;
            w_gamma = 1/3;
        end

        % Update percentage labels
        ui_handles.lbl_alpha_val.Text = sprintf('%.0f%%', w_alpha * 100);
        ui_handles.lbl_beta_val.Text = sprintf('%.0f%%', w_beta * 100);
        ui_handles.lbl_gamma_val.Text = sprintf('%.0f%%', w_gamma * 100);

        % Determine traveler profile
        if ui_handles.rb_commuter.Value
            profile = 'Commuter';
            profile_label = 'Commuter (Worker)';
        elseif ui_handles.rb_student.Value
            profile = 'Student';
            profile_label = 'Student';
        else
            profile = 'Shopper';
            profile_label = 'Shopper / Leisure';
        end

        % Update description text
        ui_handles.lbl_desc.Text = sprintf('%s profile boarded from %s station around %02d:00.', ...
            profile_label, origin_name, hour);

        % 3.2. Calculate Simulated Prediction Probabilities (with NMF Model)
        [pred_names, probs_mkg, probs_stat, probs_ub] = calculateSimulatedPredictions(origin_idx, hour, profile, w_alpha, w_beta, w_gamma, model_data);

        % 3.3. Redraw the Map
        cla(ui_handles.map_ax);

        scatter_handles = [];
        legend_labels = {};

        types_unique = {'Transit / Residential', 'University', 'Mixed (Univ/Leis/Hosp/Tr)', ...
            'Industrial / Commercial', 'Industrial', 'Residential', ...
            'Major Transfer Hub', 'Transfer', 'Hospital', ...
            'Leisure / Shopping Malls', 'Administrative / Res'};
        colors = [
            0.6, 0.6, 0.6;    % Transit / Residential: Grey
            0.1, 0.5, 0.8;    % University: Blue
            0.9, 0.3, 0.2;    % Mixed: Maroon/Orange
            0.5, 0.3, 0.1;    % Industrial / Commercial: Brown
            0.5, 0.5, 0.5;    % Industrial: Light Grey
            0.7, 0.7, 0.7;    % Residential: Dark Grey
            0.0, 0.7, 0.6;    % Major Transfer Hub: Turquoise
            0.0, 0.5, 0.5;    % Transfer: Dark Turquoise
            0.8, 0.1, 0.1;    % Hospital: Bright Red
            0.8, 0.4, 0.8;    % Leisure/Malls: Purple
            0.4, 0.7, 0.2     % Administrative: Green
            ];

        % --- SCHEMATIC STRAIGHT LINE MAP PLOTTING (100% Stable and Readable) ---
        % We shift the metro line downwards in the visual using asymmetric margins.
        % Wide margins left at the top (45%) and right (25%) prevent angled labels from overflowing.
        ui_handles.map_ax.XLim = [min(x_coords) - range_x * 0.25, max(x_coords) + range_x * 0.12];
        ui_handles.map_ax.YLim = [min(y_coords) - range_y * 0.10, max(y_coords) + range_y * 0.45];
        daspect(ui_handles.map_ax, [1, 1, 1]); % 1:1 scale
        ui_handles.map_ax.XTick = [];
        ui_handles.map_ax.YTick = [];

        % Metro Line (Thick maroon solid line)
        plot(ui_handles.map_ax, x_coords, y_coords, '-', 'Color', [0.55, 0.08, 0.15], 'LineWidth', 4);

        % Draw All Stations According to Their Types
        for k = 1:length(types_unique)
            type_idx = false(1, n_stations);
            for idx = 1:n_stations
                if strcmp(station_types{idx}, types_unique{k})
                    type_idx(idx) = true;
                end
            end
            if any(type_idx)
                h_sc = scatter(ui_handles.map_ax, x_coords(type_idx), y_coords(type_idx), 80, ...
                    'MarkerFaceColor', colors(k,:), 'MarkerEdgeColor', [0.2 0.2 0.2], ...
                    'LineWidth', 1.2);
                scatter_handles = [scatter_handles, h_sc]; %#ok<AGROW>
                legend_labels = [legend_labels, types_unique{k}]; %#ok<AGROW>
            end
        end

        % Station Labels (Angled and Properly Aligned)
        % The font size of the station names is set to 11, bolded, and rotated -50 degrees
        % to ensure excellent readability in accordance with transit maps.
        p_vec = [-0.37, 0.93];
        offset_dist = 0.50;

        for idx = 1:n_stations
            % Place all labels neatly on the top-left side of the line
            label_x = x_coords(idx) + p_vec(1) * offset_dist;
            label_y = y_coords(idx) + p_vec(2) * offset_dist;

            text(ui_handles.map_ax, label_x, label_y, station_names{idx}, ...
                'FontSize', 11, 'FontWeight', 'bold', 'Color', [0.2 0.2 0.2], ...
                'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', ...
                'Rotation', -50, 'FontName', 'Arial');
        end

        % START Highlight (Green Ring)
        plot(ui_handles.map_ax, x_coords(origin_idx), y_coords(origin_idx), 'o', ...
            'MarkerSize', 15, 'LineWidth', 3, 'Color', [0.1, 0.7, 0.3]);
        % Place START label below the node to avoid overlapping with angled labels above
        text(ui_handles.map_ax, x_coords(origin_idx), y_coords(origin_idx) - 0.70, 'START', ...
            'FontSize', 12, 'FontWeight', 'bold', 'Color', [0.1, 0.6, 0.2], ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');

        % DESTINATION Highlight (Red Star)
        dest_name = pred_names{1};
        dest_idx = find(strcmp(station_names, dest_name));
        plot(ui_handles.map_ax, x_coords(dest_idx), y_coords(dest_idx), 'h', ...
            'MarkerSize', 18, 'MarkerFaceColor', [0.9, 0.2, 0.2], ...
            'MarkerEdgeColor', 'black', 'LineWidth', 1.2);
        text(ui_handles.map_ax, x_coords(dest_idx), y_coords(dest_idx) - 0.70, 'DESTINATION', ...
            'FontSize', 12, 'FontWeight', 'bold', 'Color', [0.9, 0.2, 0.2], ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');

        % Trip Flow Arrow
        drawTripArrow(ui_handles.map_ax, x_coords(origin_idx), y_coords(origin_idx), ...
            x_coords(dest_idx), y_coords(dest_idx), range_x);

        % Legend and Title Update
        legend(ui_handles.map_ax, scatter_handles, legend_labels, 'Location', 'northwest', 'FontSize', 10);
        ui_handles.map_ax.Title.String = sprintf('Traveler Flow Route (%02d:00)', hour);

        % 3.4. Right Panel: Comparative Destination Prediction Probabilities
        cla(ui_handles.chart_ax);

        % Plot top 5 predictions only
        y_pos_bars = 1:5;
        bar_data = [probs_stat; probs_mkg; probs_ub]'; % 5 x 3 matrix

        b = barh(ui_handles.chart_ax, y_pos_bars, bar_data, 'grouped');

        b(1).FaceColor = [0.15, 0.55, 0.82];  % Blue: Stat_Group
        b(2).FaceColor = [0.85, 0.15, 0.15];  % Red: MKG_Rule (Rule-Based)
        b(3).FaceColor = [0.15, 0.75, 0.15];  % Green: Upper Bound (Truth)

        ui_handles.chart_ax.YTick = y_pos_bars;
        ui_handles.chart_ax.YTickLabel = pred_names;
        ui_handles.chart_ax.YDir = 'reverse';
        ui_handles.chart_ax.XLim = [0, 1];
        xlabel(ui_handles.chart_ax, 'Prediction Probability');
        title(ui_handles.chart_ax, 'Top 5 Destination Predictions');
        legend(ui_handles.chart_ax, {'Stat\_Group (Static)', 'MKG\_Rule (Rule-Based)', 'Upper Bound (Truth)'}, ...
            'Location', 'southeast', 'FontSize', 10);
        grid(ui_handles.chart_ax, 'on');

        % 3.5. Bottom Panel: Hourly Station Load Chart
        cla(ui_handles.profile_ax);

        % Fetch hourly boardings for selected station
        hourly_boardings = T_matrix(origin_idx, :);

        % Plot load profile
        hours_x = 0:23;
        bar(ui_handles.profile_ax, hours_x, hourly_boardings, 'FaceColor', [0.0, 0.45, 0.45], 'EdgeColor', 'none', 'FaceAlpha', 0.6);

        % Draw departure hour marker
        plot(ui_handles.profile_ax, [hour, hour], [0, max(hourly_boardings)*1.15], 'r--', 'LineWidth', 2);

        ui_handles.profile_ax.XLim = [-0.5, 23.5];
        ui_handles.profile_ax.YLim = [0, max(hourly_boardings)*1.2];
        ui_handles.profile_ax.XTick = 0:4:23;
        xlabel(ui_handles.profile_ax, 'Hour', 'FontSize', 9);
        ylabel(ui_handles.profile_ax, 'Boardings', 'FontSize', 9);
        title(ui_handles.profile_ax, sprintf('%s Daily Passenger Traffic', origin_name), 'FontSize', 11, 'FontWeight', 'bold');
        grid(ui_handles.profile_ax, 'on');
    end

    % --- 4. Export Main Variables to Base Workspace (For Ease of Inspection) ---
    assignin('base', 'station_names', station_names);
    assignin('base', 'T_matrix', T_matrix);
    assignin('base', 'S_matrix', S_matrix);
    assignin('base', 'W_profiles', W_profiles);
    assignin('base', 'Pref', Pref);
    assignin('base', 'Vs', Vs);
    assignin('base', 'Vt', Vt);
    assignin('base', 'Q_latent', Q_latent);

    % --- 5. Start the Application ---
    updateApp();
end
