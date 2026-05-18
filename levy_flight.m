function L = levy_flight(N, T)
% Levy flight step generator
% Uses Mantegna's algorithm for Levy distribution
% beta = 1.8 (heavy-tail exponent, standard for optimization)

beta_lv = 1.8;

num     = gamma(1 + beta_lv) * sin(pi * beta_lv / 2);
den     = gamma((1 + beta_lv) / 2) * beta_lv * 2^((beta_lv - 1) / 2);
sigma   = (num / den)^(1 / beta_lv);

u = randn(N, T) * sigma;
v = randn(N, T);

L = u ./ (abs(v).^(1 / beta_lv));

% Clip extreme values to avoid numerical explosion
L = max(min(L, 5), -5);
end
