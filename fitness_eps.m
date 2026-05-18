function J = fitness_eps(P, Emax, a,b,c, alpha,beta,gamma, D)
% Fitness function for ε-constraint method
% Minimizes cost subject to emission <= Emax

[Cost, Emis] = evaluate_solution(P, a,b,c, alpha,beta,gamma);

% Power balance penalty
Penalty = 0;
for t = 1:24
    Penalty = Penalty + (sum(P(:,t)) - D(t))^2;
end

% Emission constraint penalty
if Emis > Emax
    J = Cost + 1e6*(Emis - Emax)^2 + 1e5*Penalty;
else
    J = Cost + 1e5*Penalty;
end
end
