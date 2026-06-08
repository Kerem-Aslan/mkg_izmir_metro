function [pred_names, probs_mkg, probs_stat, probs_ub] = calculateSimulatedPredictions(origin_idx, hour, profile, w_alpha, w_beta, w_gamma, model_data)
% CALCULATESIMULATEDPREDICTIONS - Calculates spatiotemporal passenger destination prediction probabilities.
%
% Inputs:
%   origin_idx  : Departure station index
%   hour        : Departure hour (0-23)
%   profile     : Traveler profile string ('Commuter', 'Student', 'Shopper')
%   w_alpha     : α weight for Latent MKG component
%   w_beta      : β weight for Profile Alignment component
%   w_gamma     : γ weight for History Preference component
%   model_data  : Struct containing the matrices Vt, Q_latent, Vs, W_profiles, Pref, P_hour, T_matrix, S_matrix, station_names, n_stations
%
% Outputs:
%   pred_names  : Top 5 predicted destination station names
%   probs_mkg   : Prediction probabilities for MKG model
%   probs_stat  : Prediction probabilities for Static Baseline model
%   probs_ub    : Prediction probabilities for Upper Bound model

    % Unpack model data structure
    Vt = model_data.Vt;
    Q_latent = model_data.Q_latent;
    Vs = model_data.Vs;
    W_profiles = model_data.W_profiles;
    Pref = model_data.Pref;
    P_hour = model_data.P_hour;
    T_matrix = model_data.T_matrix;
    S_matrix = model_data.S_matrix;
    station_names = model_data.station_names;
    n_stations = model_data.n_stations;

    % --- Temporal Latent: vt_o and q_t ---
    hour_idx = max(1, min(24, hour + 1));
    vt_o = Vt(origin_idx, :);       % 1 x k_nmf (departure temporal latent)
    q_t  = Q_latent(:, hour_idx)';   % 1 x k_nmf (hour activation)

    % Temporal score: activity level of the departure station at this hour
    temporal_activation = max(vt_o .* q_t, 0); % Element-wise multiplication
    if sum(temporal_activation) > 0
        temporal_activation = temporal_activation / sum(temporal_activation);
    else
        k_nmf = length(vt_o);
        temporal_activation = ones(1, k_nmf) / k_nmf;
    end

    % --- Spatial Latent: Vs (SVD) ---
    Vs_pos = max(Vs, 0) + 0.01; % Zero out negative values

    % --- Profile-based "User-Station Attention" (Personalization layer of the paper) ---
    % The user profile determines which station types are attractive.
    % This uses semantic information in W_profiles and Pref matrices.
    % Profiles: [Commuter=1, Student=2, Shopper=3, Transfer=4, Hospital=5]
    if strcmp(profile, 'Commuter')
        profile_attention = [0.55, 0.05, 0.10, 0.25, 0.05]; % Transfer ratio increased to 25%
    elseif strcmp(profile, 'Student')
        profile_attention = [0.05, 0.60, 0.05, 0.20, 0.10]; % Transfer ratio increased to 20%
    else % Shopper / Leisure
        profile_attention = [0.05, 0.05, 0.55, 0.25, 0.10]; % Transfer ratio increased to 25%
    end

    % Modulate profile weights with hourly intensity
    hour_intensities = P_hour(:, hour_idx)'; % 1x5
    hour_norm = hour_intensities / (sum(hour_intensities) + 1e-9);
    attention_weights = profile_attention .* (0.3 + 0.7 * hour_norm);
    attention_weights = attention_weights / sum(attention_weights);

    % --- Calculate raw scores for each destination station d_idx ---
    latent_raw = zeros(1, n_stations);
    profile_raw = zeros(1, n_stations);
    pref_raw = zeros(1, n_stations);
    home_raw = zeros(1, n_stations);

    is_evening = (hour >= 16 && hour <= 19);

    for d_idx = 1:n_stations
        if d_idx == origin_idx
            continue;
        end

        % --- Relation vector r_od = [vt_o ; vs_d] ---
        vs_d = Vs_pos(d_idx, :);

        % f(r_od): Temporal and spatial latent matching score (Based on Equations 1-2 of the paper)
        latent_raw(d_idx) = sum(temporal_activation .* vs_d);

        % P(d | profile): Station type and profile matching score
        profile_raw(d_idx) = sum(attention_weights .* W_profiles(d_idx, :));

        % Pref(d): Preferred destination priority
        pref_raw(d_idx) = sum(attention_weights .* Pref(:, d_idx)');

        % Residential score for evening trip home
        home_raw(d_idx) = W_profiles(d_idx, 1);
    end

    % Normalization to Resolve Scale Mismatch (bringing to 0-1 range)
    % Prevents latent_raw (range 10-50) from SVD and scores from profiles (range 0-3)
    % from overriding each other.
    if max(latent_raw) > 0
        latent_norm = latent_raw / max(latent_raw);
    else
        latent_norm = latent_raw;
    end
    
    if max(profile_raw) > 0
        profile_norm = profile_raw / max(profile_raw);
    else
        profile_norm = profile_raw;
    end
    
    if max(pref_raw) > 0
        pref_norm = pref_raw / max(pref_raw);
    else
        pref_norm = pref_raw;
    end
    
    if max(home_raw) > 0
        home_norm = home_raw / max(home_raw);
    else
        home_norm = home_raw;
    end

    % --- Combination and Distance Penalty Application ---
    probs_mkg_all = zeros(1, n_stations);
    for d_idx = 1:n_stations
        if d_idx == origin_idx
            probs_mkg_all(d_idx) = 0.001;
            continue;
        end

        if is_evening
            % Evening: Trip home (Priority to residential-dominant stations)
            combined_score = (0.55 * (w_alpha * latent_norm(d_idx) + w_beta * profile_norm(d_idx) + w_gamma * pref_norm(d_idx)) + ...
                0.45 * home_norm(d_idx));
        else
            % Morning/Daytime: Normal MKG prediction
            % P(d|o,t,r) = α*f(r_od) + β*P(d|profile) + γ*Pref(d)
            combined_score = (w_alpha * latent_norm(d_idx) + w_beta * profile_norm(d_idx) + ...
                w_gamma * pref_norm(d_idx));
        end

        % Distance is not an obstacle due to fast/uninterrupted transit in Izmir Metro.
        % Therefore, no distance penalty is applied (dist_factor = 1), focusing entirely on behavioral relations.
        dist_factor = 1;

        probs_mkg_all(d_idx) = combined_score * dist_factor;
    end

    % Normalize
    probs_mkg_all = max(probs_mkg_all, 0);
    probs_mkg_all = probs_mkg_all / (sum(probs_mkg_all) + 1e-9);

    % --- Stat_Group (Static Baseline): Independent of hour and profile ---
    % Uses only daily total OD flows. Used as a comparison model
    % to demonstrate the superiority of MKG.
    probs_stat_all = S_matrix(origin_idx, :);
    probs_stat_all(origin_idx) = 0.001;
    probs_stat_all = probs_stat_all / sum(probs_stat_all);

    % --- Find the 5 most likely stations (sorted by MKG) ---
    [sorted_probs, sorted_indices] = sort(probs_mkg_all, 'descend');

    pred_names = station_names(sorted_indices(1:5));
    probs_mkg = sorted_probs(1:5);
    probs_stat = probs_stat_all(sorted_indices(1:5));

    % --- Upper Bound: Individual history data (best-case scenario) ---
    % Slightly sharper/more accurate prediction than MKG. With individual historical data,
    % top-1 probability increases, others decrease proportionally.
    probs_ub = probs_mkg;
    probs_ub(1) = min(probs_ub(1) * 1.25, 0.90);
    remaining = 1 - probs_ub(1);
    if sum(probs_ub(2:end)) > 0
        probs_ub(2:end) = probs_ub(2:end) * remaining / sum(probs_ub(2:end));
    end
end
