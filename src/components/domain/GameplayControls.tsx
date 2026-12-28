"use client";

import * as React from "react";
import { Move, ShieldAlert } from "lucide-react";

export function VirtualThumbstick({ sprintActive = false }: { sprintActive?: boolean }) {
  return (
    <div
      aria-label="Virtual movement thumbstick (WASD / Arrow keys on desktop)"
      className={`relative flex h-28 w-28 touch-none items-center justify-center rounded-pill border-2 bg-surface/75 ${
        sprintActive ? "border-warning-text" : "border-border-input"
      }`}
    >
      <div className="flex h-12 w-12 items-center justify-center rounded-pill bg-accent text-on-accent shadow-card">
        <Move className="h-5 w-5" aria-hidden="true" />
      </div>
      <span className="sr-only">Drag to steer ball carrier</span>
    </div>
  );
}

export function SkillMovePad({ mode = "button" }: { mode?: "button" | "swipe" }) {
  if (mode === "swipe") {
    return (
      <div className="flex h-28 w-36 items-center justify-center rounded-lg border border-dashed border-border-input bg-surface/60 p-3 text-center">
        <p className="text-xs font-semibold text-text-muted">
          Swipe Up: Truck / Hurdle
          <br />
          Swipe L/R: Juke / Spin
        </p>
      </div>
    );
  }

  return (
    <div className="flex items-center gap-2" role="group" aria-label="Skill move controls">
      <button
        type="button"
        className="flex h-11 w-11 items-center justify-center rounded-pill border border-border-input bg-surface-raised font-mono text-[11px] font-bold text-text hover:border-accent-text"
      >
        JUKE
      </button>
      <button
        type="button"
        className="flex h-16 w-16 flex-col items-center justify-center rounded-pill border-2 border-warning-text bg-accent font-mono text-xs font-bold text-on-accent shadow-card hover:brightness-110"
      >
        <ShieldAlert className="h-4 w-4" aria-hidden="true" />
        SKILL
      </button>
      <button
        type="button"
        className="flex h-11 w-11 items-center justify-center rounded-pill border border-border-input bg-surface-raised font-mono text-[11px] font-bold text-text hover:border-accent-text"
      >
        SPIN
      </button>
    </div>
  );
}

export function ReceiverPassIcon({
  label,
  coverage = "open",
}: {
  label: string;
  coverage?: "open" | "covered" | "bullet";
}) {
  const ring =
    coverage === "open"
      ? "border-success-text text-success-text"
      : coverage === "covered"
        ? "border-danger-text text-danger-text"
        : "border-tier-gold text-warning-text";

  return (
    <button
      type="button"
      aria-label={`Pass to ${label} (${coverage})`}
      className={`inline-flex h-11 w-11 items-center justify-center rounded-pill border-2 bg-surface-raised font-mono text-xs font-bold shadow-card ${ring}`}
    >
      {label}
    </button>
  );
}

export function KickingMeter({ powerPercent = 82 }: { powerPercent?: number }) {
  return (
    <div
      role="meter"
      aria-label="Kicking power and accuracy meter"
      aria-valuenow={powerPercent}
      aria-valuemin={0}
      aria-valuemax={100}
      className="w-60 rounded-lg border border-border bg-surface-raised p-3 shadow-card"
    >
      <div className="mb-1.5 flex items-center justify-between font-mono text-xs">
        <span className="font-bold text-text">KICK METER</span>
        <span className="text-success-text">{powerPercent}% PWR</span>
      </div>
      <div className="relative h-4 w-full overflow-hidden rounded-pill bg-bg">
        <div
          className="h-full bg-accent"
          style={{ width: `${powerPercent}%` }}
        />
        {/* Sweet-spot accuracy band */}
        <div className="absolute inset-y-0 left-[44%] w-[12%] border-x-2 border-success-text bg-success-text/25" />
      </div>
      <p className="mt-1.5 text-center font-mono text-[10px] text-text-muted">
        TAP OR PRESS SPACE TO LOCK POWER &amp; AIM
      </p>
    </div>
  );
}
