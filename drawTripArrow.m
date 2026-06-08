function drawTripArrow(ax, x1, y1, x2, y2, range_x)
% DRAWTRIPARROW - Draws a directed dashed arrow from origin to destination on the map.
%
% Inputs:
%   ax      : Target axes handle
%   x1, y1  : Origin coordinates
%   x2, y2  : Destination coordinates
%   range_x : X-axis range for dynamic scaling

    dx = x2 - x1;
    dy = y2 - y1;
    dist = sqrt(dx^2 + dy^2);

    if dist < 0.0001
        return;
    end

    ux = dx / dist;
    uy = dy / dist;

    % Arrow size scaling (dynamic for geographic and schematic coordinates)
    start_offset = range_x * 0.03;
    end_offset = range_x * 0.045;
    arrow_len = range_x * 0.035;
    arrow_width = range_x * 0.015;

    start_x = x1 + start_offset * ux;
    start_y = y1 + start_offset * uy;
    end_x = x2 - end_offset * ux;
    end_y = y2 - end_offset * uy;

    % Dashed connecting line
    plot(ax, [start_x, end_x], [start_y, end_y], 'Color', [0.3 0.3 0.3], ...
        'LineStyle', '--', 'LineWidth', 2);

    % Corner coordinates of the arrow tip
    ax_tip = end_x;
    ay_tip = end_y;

    ax_base_x = end_x - arrow_len * ux;
    ax_base_y = end_y - arrow_len * uy;

    % Normal vector
    nx = -uy;
    ny = ux;

    ax_left_x = ax_base_x + arrow_width * nx;
    ax_left_y = ax_base_y + arrow_width * ny;

    ax_right_x = ax_base_x - arrow_width * nx;
    ax_right_y = ax_base_y - arrow_width * ny;

    % Draw arrow tip (fill as a triangle)
    fill(ax, [ax_tip, ax_left_x, ax_right_x], [ay_tip, ax_left_y, ax_right_y], ...
        [0.9, 0.2, 0.2], 'EdgeColor', 'none');
end
