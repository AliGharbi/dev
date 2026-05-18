function P = repair_balance(P, D, Pmin, Pmax)
% Repair power balance constraint:
% 1. Clip each unit to its [Pmin, Pmax] limits
% 2. Assign residual mismatch to unit 1 (slack unit)

P = max(P, Pmin);
P = min(P, Pmax);
P(1) = P(1) + (D - sum(P));

% Final clip for unit 1 after correction
P(1) = max(P(1), Pmin(1));
P(1) = min(P(1), Pmax(1));
end
