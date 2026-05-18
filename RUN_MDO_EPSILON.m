clc; clear; close all;

%% ============================================================
%  Modified Dandelion Optimizer (MDO) for DCEED
%  Improvements over DO:
%    1. Fixed 3-phase logic (bug fix from DO)
%    2. Opposition-Based Learning (OBL) initialization
%    3. Nonlinear adaptive weights (w decreases over iterations)
%    4. Gaussian local search phase
%    5. Multiple epsilon values for full Pareto front
%% ============================================================

%% ================= SYSTEM DATA =================
N = 10; T = 24;

D = [734 784 884 984 1034 1134 1184 1234 1334 1400 1450 1500 ...
     1400 1300 1200 1050 1000 1100 1200 1400 1300 1134 934 834];

Pmin = [150 150 20 20 25 20 25 10 10 10]';
Pmax = [455 455 130 130 162 80 85 55 55 55]';

a = [1000 970 700 680 450 370 480 660 665 670]';
b = [16.19 17.26 16.6 16.5 19.7 22.26 27.74 25.92 27.27 27.79]';
c = [0.00048 0.00031 0.002 0.00211 0.00398 0.00712 0.0079 0.00413 0.00222 0.00173]';

alpha = [10.339 10.339 30.039 30.039 32 32 33 33 35 36]';
beta  = [-0.244 -0.244 -0.407 -0.407 -0.381 -0.381 -0.390 -0.390 -0.395 -0.399]';
gamma = [0.00312 0.00312 0.00509 0.00509 0.00344 0.00344 0.00465 0.00465 0.00465 0.0047]';

%% ================= MDO PARAMETERS =================
Pop     = 200;
MaxIter = 1600;

%% ================= EPSILON VALUES (Pareto front) =================
% Range from min-emission solution to max-emission solution
% Adjust these bounds based on your system's emission range
Epsilon = linspace(14000, 22000, 10);

%% ================= STORAGE =================
BestCost = zeros(length(Epsilon), 1);
BestEmis = zeros(length(Epsilon), 1);
BestSol  = cell(length(Epsilon), 1);

%% ================= ε-CONSTRAINT LOOP =================
for e = 1:length(Epsilon)

    Emax = Epsilon(e);
    fprintf('\n===== ε = %.0f =====\n', Emax);

    %% ---- IMPROVEMENT 1: OBL Initialization ----
    % Generate half population randomly, half as opposites
    X    = zeros(N, T, Pop);
    Fit  = zeros(Pop, 1);

    half = floor(Pop/2);

    % Normal random initialization
    for i = 1:half
        for t = 1:T
            X(:,t,i) = Pmin + rand(N,1).*(Pmax - Pmin);
            X(:,t,i) = repair_balance(X(:,t,i), D(t), Pmin, Pmax);
        end
        Fit(i) = fitness_eps(X(:,:,i), Emax, a,b,c, alpha,beta,gamma, D);
    end

    % Opposition-Based initialization for second half
    for i = half+1:Pop
        mirror = i - half;
        for t = 1:T
            X(:,t,i) = Pmin + Pmax - X(:,t,mirror);  % OBL formula
            X(:,t,i) = repair_balance(X(:,t,i), D(t), Pmin, Pmax);
        end
        Fit(i) = fitness_eps(X(:,:,i), Emax, a,b,c, alpha,beta,gamma, D);
    end

    [~, idx] = min(Fit);
    Best = X(:,:,idx);
    BestFit = Fit(idx);

    %% ---- MDO MAIN LOOP ----
    for it = 1:MaxIter

        %% IMPROVEMENT 2: Nonlinear adaptive weight
        % w decreases from 0.9 to 0.2 nonlinearly
        w = 0.9 - 0.7 * (it/MaxIter)^2;

        %% IMPROVEMENT 3: Adaptive Levy scale
        % Scale decreases from 2.0 to 0.5 over iterations
        LevyScale = 2.0 - 1.5*(it/MaxIter);

        for i = 1:Pop

            r = rand;

            %% ---- FIXED 3-PHASE LOGIC ----
            % Phase 1 (Rising/Exploration): 50% probability
            % Phase 2 (Descending/Exploitation): 30% probability
            % Phase 3 (Landing/Local search): 20% probability

            if r < 0.5
                %% Phase 1: Rising — Levy flight (exploration)
                L    = levy_flight(N, T);
                Xnew = X(:,:,i) + LevyScale * L .* (Best - X(:,:,i));

            elseif r < 0.8
                %% Phase 2: Descending — weighted move toward best
                Xnew = X(:,:,i) + w * rand * (Best - X(:,:,i));

            else
                %% Phase 3: Landing — Gaussian local perturbation
                sigma_g = 0.1 * (1 - it/MaxIter);  % shrinks over time
                Xnew = Best + sigma_g * randn(N, T) .* (Pmax - Pmin);
            end

            %% Repair power balance for each hour
            for t = 1:T
                Xnew(:,t) = repair_balance(Xnew(:,t), D(t), Pmin, Pmax);
            end

            %% Greedy selection
            J = fitness_eps(Xnew, Emax, a,b,c, alpha,beta,gamma, D);
            if J < Fit(i)
                X(:,:,i) = Xnew;
                Fit(i)   = J;
            end
        end

        %% IMPROVEMENT 4: OBL re-initialization every 200 iterations
        % Regenerate worst 20% of population using opposition
        if mod(it, 200) == 0
            [~, sortIdx] = sort(Fit, 'descend');
            worst = sortIdx(1:floor(0.2*Pop));
            [~, bestIdx] = min(Fit);
            for k = 1:length(worst)
                for t = 1:T
                    X(:,t,worst(k)) = Pmin + Pmax - X(:,t,bestIdx);
                    X(:,t,worst(k)) = repair_balance(X(:,t,worst(k)), D(t), Pmin, Pmax);
                end
                Fit(worst(k)) = fitness_eps(X(:,:,worst(k)), Emax, a,b,c, alpha,beta,gamma, D);
            end
        end

        %% Update best
        [newBestFit, idx] = min(Fit);
        if newBestFit < BestFit
            BestFit = newBestFit;
            Best    = X(:,:,idx);
        end

        %% Print progress every 400 iters
        if mod(it,400) == 0
            fprintf('  Iter %d | BestFit = %.2f\n', it, BestFit);
        end
    end

    [C, Em] = evaluate_solution(Best, a,b,c, alpha,beta,gamma);
    BestCost(e) = C;
    BestEmis(e) = Em;
    BestSol{e}  = Best;

    fprintf('  --> Cost = %.2f | Emission = %.2f\n', C, Em);
end

%% ================= PARETO FRONT PLOT =================
figure;
plot(BestEmis, BestCost, 'bo-', 'LineWidth', 2, 'MarkerFaceColor','b');
xlabel('Emission (ton)');
ylabel('Cost ($)');
title('Pareto Front – MDO (Modified Dandelion Optimizer)');
grid on;

%% ================= KNEE POINT =================
Cnorm = (BestCost - min(BestCost)) / (max(BestCost) - min(BestCost) + eps);
Enorm = (BestEmis - min(BestEmis)) / (max(BestEmis) - min(BestEmis) + eps);
[~, knee] = min(Cnorm + Enorm);

fprintf('\n============= BEST COMPROMISE SOLUTION =============\n');
fprintf('  Cost     = %.4f $\n',   BestCost(knee));
fprintf('  Emission = %.4f ton\n', BestEmis(knee));

%% ================= VERIFICATION =================
report = verify_DEED_DO(BestSol{knee}, D, Pmin, Pmax, ...
                         a,b,c, alpha,beta,gamma);

%% ================= SAVE PARETO DATA =================
ParetoTable = table(BestEmis, BestCost, ...
    'VariableNames', {'Emission_ton', 'Cost_dollar'});
writetable(ParetoTable, 'MDO_Pareto.xlsx');
fprintf('\nPareto data saved to MDO_Pareto.xlsx\n');
