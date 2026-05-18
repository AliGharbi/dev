function [Cost, Emis] = evaluate_solution(P, a,b,c, alpha,beta,gamma)
% Evaluate total fuel cost and total emission over 24 hours

Cost = 0;
Emis = 0;

for t = 1:24
    for i = 1:10
        Pi   = P(i,t);
        Cost = Cost + a(i) + b(i)*Pi + c(i)*Pi^2;
        Emis = Emis + alpha(i) + beta(i)*Pi + gamma(i)*Pi^2;
    end
end
end
