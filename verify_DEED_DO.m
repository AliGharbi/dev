function report = verify_DEED_DO(Pbest, D, Pmin, Pmax, ...
                                 a,b,c, alpha,beta,gamma)

[N, T] = size(Pbest);

Cost_hour      = zeros(T,1);
Emis_hour      = zeros(T,1);
BalanceOK      = true;
LimitViolation = false;

for t = 1:T
    for i = 1:N
        Pi = Pbest(i,t);
        Cost_hour(t) = Cost_hour(t) + a(i) + b(i)*Pi + c(i)*Pi^2;
        Emis_hour(t) = Emis_hour(t) + alpha(i) + beta(i)*Pi + gamma(i)*Pi^2;
        if Pi < Pmin(i)-1e-6 || Pi > Pmax(i)+1e-6
            LimitViolation = true;
        end
    end
    if abs(sum(Pbest(:,t)) - D(t)) > 1e-3
        BalanceOK = false;
    end
end

TotalCost      = sum(Cost_hour);
TotalEmission  = sum(Emis_hour);

fprintf('\n=========== FINAL VERIFICATION ===========\n');
fprintf('Total Cost     = %.4f $\n',   TotalCost);
fprintf('Total Emission = %.4f ton\n', TotalEmission);
fprintf('Power Balance  = %d\n',       BalanceOK);
fprintf('Limit Violation= %d\n',       LimitViolation);

% Plots
figure;
plot(Pbest', 'LineWidth', 1.5);
xlabel('Hour'); ylabel('Power (MW)');
title('Generator Output – MDO'); grid on;

figure;
plot(sum(Pbest), 'b', 'LineWidth', 2); hold on;
plot(D, 'r--', 'LineWidth', 2);
legend('Generation','Demand');
xlabel('Hour'); ylabel('MW');
title('Power Balance – MDO'); grid on;

figure;
plot(Cost_hour, 'k', 'LineWidth', 2);
xlabel('Hour'); ylabel('Cost ($)');
title('Hourly Fuel Cost – MDO'); grid on;

figure;
plot(Emis_hour, 'm', 'LineWidth', 2);
xlabel('Hour'); ylabel('Emission (ton)');
title('Hourly Emission – MDO'); grid on;

% Excel export
Hours    = (1:T)';
TotalGen = sum(Pbest)';

T1 = array2table(Pbest', 'VariableNames', ...
    {'G1','G2','G3','G4','G5','G6','G7','G8','G9','G10'});
T1.Hour = Hours;
T1 = movevars(T1, 'Hour', 'Before', 'G1');

T2 = table(Hours, TotalGen, D', Cost_hour, Emis_hour, ...
    'VariableNames', {'Hour','Generation','Demand','Cost','Emission'});

Summary = table(TotalCost, TotalEmission, BalanceOK, LimitViolation);

writetable(T1, 'MDO_Verification.xlsx', 'Sheet', 'Unit_Output');
writetable(T2, 'MDO_Verification.xlsx', 'Sheet', 'Hourly_Data');
writetable(Summary, 'MDO_Verification.xlsx', 'Sheet', 'Summary');

fprintf('Excel saved: MDO_Verification.xlsx\n');

report.TotalCost      = TotalCost;
report.TotalEmission  = TotalEmission;
report.BalanceOK      = BalanceOK;
report.LimitViolation = LimitViolation;
end
