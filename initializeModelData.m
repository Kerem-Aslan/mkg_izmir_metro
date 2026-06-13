function [model_data, x_coords, y_coords, station_types] = initializeModelData()
% INITIALIZEMODELDATA - Model initialization for Izmir Metro MKG Demo.
% Loads CSV, defines weight matrices, profiles, and generates temporal & spatial factors.
%
% Outputs:
%   model_data    : Struct containing all matrices and names needed for prediction
%   x_coords      : 1xN array of schematic X coordinates
%   y_coords      : 1xN array of schematic Y coordinates
%   station_types : 1xN cell array of station category labels

    % --- 1. Loading Station Data (Reading Only from CSV) ---
    script_dir = fileparts(mfilename('fullpath'));
    csv_file = fullfile(script_dir, 'metro-istasyonlar.csv');

    opts = detectImportOptions(csv_file, 'TextType', 'string');
    tbl = readtable(csv_file, opts);

    n_stations = height(tbl);
    station_names = cell(1, n_stations);

    for i = 1:n_stations
        station_names{i} = char(strtrim(tbl.ISTASYON_ADI(i)));
    end

    % Make names suitable for presentation and more readable
    for i = 1:n_stations
        if strcmp(station_names{i}, 'FALTAY')
            station_names{i} = 'FAHRETTİN ALTAY';
        elseif strcmp(station_names{i}, 'EVKA3')
            station_names{i} = 'EVKA-3';
        elseif strcmp(station_names{i}, 'ÜNİVERSİTE')
            station_names{i} = 'EGE ÜNİVERSİTESİ';
        elseif strcmp(station_names{i}, 'DOKUZ EYLÜL ÜNİVERSİTESİ HASTANESİ')
            station_names{i} = 'DEÜ HASTANESİ';
        end
    end
    fprintf('Station data loaded successfully from CSV file.\n');

    % Place stations on a linear schematic line for an aesthetic appearance,
    % zero label overlaps, and a clean layout in the interface.
    x_coords = 1:n_stations;
    y_coords = (1:n_stations) * 0.4;

    % Station types (For presentation and matching legend - Exact match)
    station_types = { ...
        'Administrative / Res', ... % 1. Narlidere Kaymakamlik
        'Residential', ...          % 2. Sehitlik
        'Residential', ...          % 3. Narlidere Itfaiye
        'Residential', ...          % 4. Guzel Sanatlar
        'Hospital', ...             % 5. DEU Hastanesi
        'Residential', ...          % 6. Cagdas
        'Leisure / Shopping Malls', ... % 7. Balcova
        'Major Transfer Hub', ...   % 8. Fahrettin Altay
        'Residential', ...          % 9. Poligon
        'Residential', ...          % 10. Goztepe
        'Residential', ...          % 11. Hatay
        'Residential', ...          % 12. Izmirspor
        'Transfer', ...             % 13. Ucyol
        'Administrative / Res', ... % 14. Konak
        'Industrial / Commercial', ... % 15. Cankaya
        'Transfer', ...             % 16. Basmane
        'Transfer', ...             % 17. Hilal
        'Major Transfer Hub', ...   % 18. Halkapinar
        'Residential', ...          % 19. Stadyum
        'Industrial', ...           % 20. Sanayi
        'Industrial / Commercial', ... % 21. Bolge
        'Mixed (Univ/Leis/Hosp/Tr)', ... % 22. Bornova
        'University', ...           % 23. Ege Universitesi
        'Transit / Residential' ... % 24. Evka-3
        };

    % --- 1.2. Definition and Storage of Spatiotemporal Data (Data Storage) ---
    % Station profiles weight matrix (24 stations x 5 latent features)
    % Features: [Commuter, Student, Shopper, Transfer, Hospital]
    W_profiles = [
        0.7, 0.1, 0.1, 0.1, 0.0;   % 1. Narlidere Kaymakamlik
        0.5, 0.2, 0.1, 0.2, 0.0;   % 2. Sehitlik
        0.6, 0.2, 0.1, 0.1, 0.0;   % 3. Narlidere Itfaiye
        0.3, 0.4, 0.1, 0.1, 0.1;   % 4. Guzel Sanatlar
        0.1, 0.2, 0.0, 0.1, 0.6;   % 5. DEU Hastanesi (Hospital + Student)
        0.5, 0.1, 0.1, 0.2, 0.1;   % 6. Cagdas
        0.2, 0.1, 0.6, 0.1, 0.0;   % 7. Balcova (Leisure/Malls)
        0.3, 0.1, 0.2, 0.4, 0.0;   % 8. Fahrettin Altay (Shopping + Major Transfer)
        0.7, 0.2, 0.0, 0.0, 0.1;   % 9. Poligon
        0.7, 0.2, 0.0, 0.0, 0.1;   % 10. Goztepe
        0.6, 0.1, 0.1, 0.1, 0.1;   % 11. Hatay
        0.4, 0.1, 0.2, 0.1, 0.2;   % 12. Izmirspor (Residential + Hospital)
        0.4, 0.1, 0.1, 0.4, 0.0;   % 13. Ucyol (Transfer / Dense Res)
        0.5, 0.1, 0.2, 0.2, 0.0;   % 14. Konak (Business / Ferry)
        0.3, 0.2, 0.2, 0.3, 0.0;   % 15. Cankaya
        0.4, 0.1, 0.3, 0.2, 0.0;   % 16. Basmane (Train + Commercial)
        0.2, 0.1, 0.1, 0.6, 0.0;   % 17. Hilal (Transfer)
        0.3, 0.1, 0.1, 0.5, 0.0;   % 18. Halkapinar (Transfer Hub)
        0.5, 0.1, 0.2, 0.1, 0.1;   % 19. Stadyum
        0.6, 0.0, 0.1, 0.1, 0.2;   % 20. Sanayi (Industrial)
        0.4, 0.1, 0.1, 0.2, 0.2;   % 21. Bolge
        0.3, 0.20, 0.20, 0.2, 0.1; % 22. Bornova (Mixed: Univ, Mall, Hospital, Transfer, Residential)
        0.1, 0.8, 0.1, 0.0, 0.0;   % 23. Ege Universitesi
        0.4, 0.2, 0.1, 0.3, 0.0    % 24. Evka-3
        ];

    % Hourly activity intensity profiles (5 profiles x 24 hours)
    t_axis = 1:24;
    P_hour = zeros(5, 24);
    P_hour(1,:) = 100 * exp(-((t_axis-8)/1.5).^2) + 90 * exp(-((t_axis-17.5)/2.0).^2); % Commuter peak
    P_hour(2,:) = 80 * exp(-((t_axis-8.5)/1.2).^2) + 70 * exp(-((t_axis-16)/1.5).^2);   % Student peak
    P_hour(3,:) = 50 * exp(-((t_axis-14)/3.0).^2) + 60 * exp(-((t_axis-19.5)/2.5).^2);  % Shopper/Leisure
    P_hour(4,:) = 40 * exp(-((t_axis-8)/2.0).^2) + 40 * exp(-((t_axis-13)/3.0).^2) + 40 * exp(-((t_axis-18)/2.0).^2); % Transfer
    P_hour(5,:) = 70 * exp(-((t_axis-9)/2.0).^2) + 50 * exp(-((t_axis-15)/2.0).^2);   % Hospital peak

    % Zero out traffic for hours 1 to 5 when the metro is closed (indices 2 to 6)
    P_hour(:, 2:6) = 0;

    % T matrix (Station Hourly Passenger Boardings - 24 stations x 24 hours)
    T_matrix = W_profiles * P_hour;
    % Add random noise only to active hours (hours 0, and 6 to 23 - indices 1 and 7 to 24)
    active_hours = [1, 7:24];
    T_matrix(:, active_hours) = T_matrix(:, active_hours) + 5 * rand(24, 19);
    % S matrix (Daily OD Flow Matrix - 24x24)
    Pref = zeros(5, 24);
    Pref(1, [15, 16, 20]) = 2.0;         % Commuter -> Cankaya, Basmane, Sanayi
    Pref(1, [8, 13, 14, 18, 22]) = 3.5;   % Commuter -> Fahrettin Altay, Ucyol, Konak, Halkapinar, Bornova (Main Hubs)
    Pref(2, [23, 5, 8]) = 3.0;            % Student -> Ege Univ, DEU Hospital, Fahrettin Altay
    Pref(3, [7, 22, 14, 8]) = 2.5;        % Shopper -> Balcova, Bornova, Konak, Fahrettin Altay
    Pref(4, [18, 17, 13, 8]) = 3.0;        % Transfer -> Halkapinar, Hilal, Ucyol, Fahrettin Altay
    Pref(5, [5, 12, 22]) = 4.0;           % Hospital -> DEU Hospital, Izmirspor, Bornova
    Pref = Pref + 0.1;

    S_matrix = zeros(24, 24);
    for o = 1:24
        for d = 1:24
            if o == d
                continue;
            end
            dist_factor = 1; % No distance penalty is applied due to rapid rail transit on the Izmir Metro line
            S_matrix(o, d) = sum(W_profiles(o, :) .* Pref(:, d)') * dist_factor * 10;
        end
    end
    S_matrix = S_matrix + 0.2 * rand(24, 24);

    % --- 1.3. Joint Optimization Solver (Eq 3) ---
    % Solves Equation (3) of the paper to learn Vt, Vs, Q_latent and D jointly.
    kt = 5;
    ks = 5;
    lambda = 0.01;
    max_iter = 100;
    [Vt, Q_latent, Vs, D] = runJointNMF(T_matrix, S_matrix, kt, ks, lambda, max_iter);

    % Pack model data
    model_data.Vt = Vt;
    model_data.Q_latent = Q_latent;
    model_data.Vs = Vs;
    model_data.D = D;
    model_data.W_profiles = W_profiles;
    model_data.Pref = Pref;
    model_data.P_hour = P_hour;
    model_data.T_matrix = T_matrix;
    model_data.S_matrix = S_matrix;
    model_data.station_names = station_names;
    model_data.n_stations = n_stations;
end
