function [W, H] = runSimpleNMF(V, k, max_iter)
% RUNSIMPLENMF - Simple multiplicative update rule NMF solver (Toolbox Independent)
%
% Inputs:
%   V        : Input non-negative matrix
%   k        : Latent dimension
%   max_iter : Maximum number of iterations
%
% Outputs:
%   W, H     : Factorized matrices such that V ≈ W * H

    [m, n] = size(V);
    W = rand(m, k) + 0.1;
    H = rand(k, n) + 0.1;
    for iter = 1:max_iter
        H = H .* ((W' * V) ./ (W' * W * H + 1e-9));
        W = W .* ((V * H') ./ (W * (H * H') + 1e-9));
    end
    
    % Normalization to resolve scale ambiguity
    for j = 1:k
        scale = norm(W(:, j));
        if scale > 0
            W(:, j) = W(:, j) / scale;
            H(j, :) = H(j, :) * scale;
        end
    end
end
