function HybridSystemCostOptimizer()

    clc; clear; close all;
    rng(88);

    hrs = 1:24;

    % ---- Demand Structure ----
    base = 42;
    noonRise = 28 * exp(-((hrs-13).^2)/7);
    eveRise = 37 * exp(-((hrs-20).^2)/6);
    load = base + noonRise + eveRise;

    % ---- Solar Production Pattern ----
    sol = exp(-((hrs-13).^2)/10);
    sol(sol < 0.01) = 0;

    % ---- Wind Production Pattern ----
    wnd = 0.4 + 0.55*cos((hrs-23)/3.8);
    wnd(wnd < 0) = 0;
    wnd = wnd + 0.1*rand(1,24);

    % ---- Pricing (₹) ----
    cost_solar = 75000; % per kW
    cost_wind  = 90000; % per kW
    cost_batt  = 12000; % per kWh

    % ---- Search Ranges ----
    PV  = 10:5:100;
    WT  = 10:5:100;
    BAT = 50:10:300;

    best = inf;

    for p = PV
        for w = WT
            for b = BAT

                [flag, capex] = evaluate(p, w, b, load, sol, wnd, ...
                                        cost_solar, cost_wind, cost_batt);

                if flag && capex < best
                    best = capex;
                    optP = p;
                    optW = w;
                    optB = b;
                end

            end
        end
    end

    fprintf("\nOptimal Configuration Found:\n");
    fprintf("PV Size : %d kW\n", optP);
    fprintf("Wind Size : %d kW\n", optW);
    fprintf("Battery : %d kWh\n", optB);
    fprintf("Total CAPEX = ₹%.2f\n\n", best);

    plotSystem(optP, optW, optB, load, sol, wnd);

end


function [ok, cost] = evaluate(P, W, B, load, sol, wnd, csp, csw, csb)

    soc  = 0.5 * B;
    smin = 0.1 * B;
    smax = B;

    ok = true;

    for h = 1:24

        gen  = P*sol(h) + W*wnd(h);
        diff = load(h) - gen;

        if diff <= 0
            soc = min(smax, soc + abs(diff));

        else
            if soc - diff < smin
                ok = false;
                break
            end
            soc = soc - diff;

        end
    end

    if ok
        cost = P*csp + W*csw + B*csb;
    else
        cost = inf;
    end

end


function plotSystem(P, W, B, load, sol, wnd)

    soc = 0.5 * B;

    for h = 1:24
        gen = P*sol(h) + W*wnd(h);

        if gen >= load(h)
            soc = min(B, soc + (gen - load(h)));
        else
            soc = max(0.1 * B, soc - (load(h) - gen));
        end

        LOG(h) = soc;
    end

    figure;

    subplot(2,1,1);
    area([W*wnd' P*sol']);
    hold on;
    plot(load,'r','LineWidth',2);
    ylabel("Power (kW)");
    legend("Wind","Solar","Load");
    title("Power Match");

    subplot(2,1,2);
    plot(LOG,'LineWidth',2);
    ylabel("SOC (kWh)");
    xlabel("Hour");

end