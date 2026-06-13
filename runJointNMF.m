function [Vt, Q, Vs, D] = runJointNMF(T, S, kt, ks, lambda, max_iter)
% RUNJOINTNMF - Multiplicative update solver for Equation (3) of the paper.
% Separates temporal (Vt) and spatial (Vs) latent matrices to maintain 100% fidelity.
%
% Objective function:
%   min_{Vt, Vs, Q, D >= 0} ||T - Vt * Q||^2 + ||S - Vs * D * Vs'||^2 + lambda * (||Vt||^2 + ||Vs||^2 + ||Q||^2 + ||D||^2)

    [n, ~] = size(T);
    
    % Initialize independent positive random values
    Vt = rand(n, kt) + 0.1;
    Q = rand(kt, size(T, 2)) + 0.1;
    Vs = rand(n, ks) + 0.1;
    d = rand(ks, 1) + 0.1;
    
    epsilon = 1e-9;
    
    for iter = 1:max_iter
        % 1. Update Vt (Temporal Latent Matrix - Independent)
        num_Vt = T * Q';
        den_Vt = Vt * (Q * Q') + lambda * Vt;
        Vt = Vt .* (num_Vt ./ (den_Vt + epsilon));
        
        % 2. Update Q (Temporal Coefficients)
        num_Q = Vt' * T;
        den_Q = (Vt' * Vt) * Q + lambda * Q;
        Q = Q .* (num_Q ./ (den_Q + epsilon));
        
        % 3. Update d (Diagonal entries of D - Spatial Component)
        M = Vs' * Vs;
        num_d = diag(Vs' * S * Vs);
        den_d = (M .* M) * d + lambda * d;
        d = d .* (num_d ./ (den_d + epsilon));
        D = diag(d);
        
        % 4. Update Vs (Spatial Latent Matrix - Independent)
        num_Vs = (S + S') * Vs * D;
        den_Vs = 2 * Vs * D * (Vs' * Vs) * D + lambda * Vs;
        Vs = Vs .* (num_Vs ./ (den_Vs + epsilon));
    end
    
    % --- Normalization to resolve scale ambiguity ---
    for j = 1:kt
        scale = norm(Vt(:, j));
        if scale > 0
            Vt(:, j) = Vt(:, j) / scale;
            Q(j, :) = Q(j, :) * scale;
        end
    end
    
    for j = 1:ks
        scale = norm(Vs(:, j));
        if scale > 0
            Vs(:, j) = Vs(:, j) / scale;
            d(j) = d(j) * (scale^2);
        end
    end
    D = diag(d);
end
