import * as React from "react";
import { Menu, Zap, Coins, Banknote, Shield, Plus } from "lucide-react";

export interface TopResourceHUDProps {
  variant?: "full" | "compact";
  level: number;
  xpPercent: number;
  staminaCur: number;
  staminaMax: number;
  regenTimer?: string;
  coins: number;
  cash: number;
  teamOvr: number;
  sidebarOpen?: boolean;
  onToggleSidebar?: () => void;
  onRefillStamina?: () => void;
}

export function TopResourceHUD({
  variant = "full",
  level,
  xpPercent,
  staminaCur,
  staminaMax,
  regenTimer,
  coins,
  cash,
  teamOvr,
  sidebarOpen = false,
  onToggleSidebar,
  onRefillStamina,
}: TopResourceHUDProps) {
  const lowStamina = staminaCur <= Math.max(2, Math.floor(staminaMax * 0.15));

  return (
    <header className="sticky top-0 z-30 flex h-14 w-full items-center justify-between gap-2 border-b border-border bg-surface-raised px-3 md:px-5">
      <div className="flex items-center gap-3">
        {variant === "full" && (
          <button
            type="button"
            onClick={onToggleSidebar}
            aria-label="Toggle navigation drawer"
            aria-expanded={sidebarOpen}
            className="inline-flex h-10 w-10 items-center justify-center rounded-md border border-border bg-surface text-text hover:border-border-input"
          >
            <Menu className="h-5 w-5" aria-hidden="true" />
          </button>
        )}

        {variant === "full" && (
          <div className="hidden items-center gap-2 sm:flex" aria-label={`Level ${level}`}>
            <span className="inline-flex h-8 w-8 items-center justify-center rounded-md bg-accent font-mono text-xs font-bold text-on-accent">
              L{level}
            </span>
            <div className="w-20">
              <div className="flex justify-between text-[10px] font-semibold uppercase text-text-muted">
                <span>XP</span>
                <span className="font-mono">{xpPercent}%</span>
              </div>
              <div className="mt-0.5 h-1.5 w-full overflow-hidden rounded-pill bg-bg">
                <div
                  className="h-full rounded-pill bg-accent-text"
                  style={{ width: `${Math.min(100, Math.max(0, xpPercent))}%` }}
                />
              </div>
            </div>
          </div>
        )}
      </div>

      {/* Resource Counters */}
      <div className="flex items-center gap-2 overflow-x-auto">
        {/* Stamina */}
        <div
          aria-label={`Stamina ${staminaCur} of ${staminaMax}`}
          className={`flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-pill border px-2.5 py-1 ${
            lowStamina
              ? "border-warning-text bg-surface text-warning-text"
              : "border-border bg-surface text-text"
          }`}
        >
          <Zap className="h-4 w-4 text-accent-text" aria-hidden="true" />
          <span className="font-mono text-xs font-bold tabular-nums">
            {staminaCur}/{staminaMax}
          </span>
          {regenTimer && staminaCur < staminaMax && (
            <span className="hidden font-mono text-[10px] text-text-muted sm:inline">
              {regenTimer}
            </span>
          )}
          {onRefillStamina && (
            <button
              type="button"
              onClick={onRefillStamina}
              aria-label="Refill stamina"
              className="ml-0.5 inline-flex h-5 w-5 items-center justify-center rounded-pill bg-accent text-on-accent hover:brightness-110"
            >
              <Plus className="h-3 w-3" aria-hidden="true" />
            </button>
          )}
        </div>

        {/* Coins */}
        <div
          aria-label={`${coins.toLocaleString()} Coins`}
          className="flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-pill border border-border bg-surface px-2.5 py-1"
        >
          <Coins className="h-4 w-4 text-warning-text" aria-hidden="true" />
          <span className="font-mono text-xs font-bold tabular-nums text-text">
            {coins.toLocaleString()}
          </span>
        </div>

        {/* Madden Cash */}
        <div
          aria-label={`${cash.toLocaleString()} Cash`}
          className="flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-pill border border-border bg-surface px-2.5 py-1"
        >
          <Banknote className="h-4 w-4 text-success-text" aria-hidden="true" />
          <span className="font-mono text-xs font-bold tabular-nums text-text">
            {cash.toLocaleString()}
          </span>
        </div>

        {/* Team OVR */}
        {variant === "full" && (
          <div
            aria-label={`Team Overall ${teamOvr}`}
            className="flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-pill border border-accent-text/40 bg-surface px-2.5 py-1"
          >
            <Shield className="h-4 w-4 text-accent-text" aria-hidden="true" />
            <span className="font-mono text-xs font-bold tabular-nums text-accent-text">
              {teamOvr} OVR
            </span>
          </div>
        )}
      </div>
    </header>
  );
}
