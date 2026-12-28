"use client";

import * as React from "react";
import { ChevronUp, Lock, RotateCw } from "lucide-react";
import { type CardTier } from "./TierBoostPill";

export type PlayerCardVariant = "mini" | "slot" | "strip" | "full";

export interface PlayerCardData {
  id: string;
  firstName?: string;
  lastName?: string;
  name: string;
  position: string;
  teamAbbr: string;
  jerseyNumber?: number;
  teamPrimary?: string;
  teamSecondary?: string;
  program: string;
  tier: CardTier;
  baseOvr: number;
  boostedOvr?: number;
  isAuctionable?: boolean;
  showHighUpgrade?: boolean;
  boost?: { stat: string; amount: number; scope?: string };
  stats?: Record<string, number>;
}

export interface PlayerCardProps {
  player?: PlayerCardData;
  slotLabel?: string;
  variant?: PlayerCardVariant;
  flippable?: boolean;
  onSelect?: () => void;
}

const SIZE_CLASSES: Record<PlayerCardVariant, string> = {
  mini: "h-[94px] w-[68px]",
  slot: "h-[108px] w-[78px]",
  strip: "h-[150px] w-[108px]",
  full: "h-[246px] w-[180px]",
};

const TIER_BOTTOM_BAR: Record<CardTier, string> = {
  bronze: "bg-tier-bronze",
  silver: "bg-tier-silver",
  gold: "bg-tier-gold",
  elite: "bg-tier-elite",
  master: "bg-tier-master",
};

const TIER_FIRST_NAME_TEXT: Record<CardTier, string> = {
  bronze: "text-tier-bronze",
  silver: "text-tier-silver",
  gold: "text-tier-gold",
  elite: "text-danger-text",
  master: "text-tier-master",
};

const TIER_PIPS: Record<CardTier, number> = {
  bronze: 1,
  silver: 2,
  gold: 3,
  elite: 4,
  master: 4,
};

const TEAM_COLORS: Record<string, { primary: string; secondary: string }> = {
  NE: { primary: "#002244", secondary: "#C60C30" },
  NYG: { primary: "#0B2265", secondary: "#A71930" },
  NYJ: { primary: "#125740", secondary: "#FFFFFF" },
  BAL: { primary: "#241773", secondary: "#9E7C0C" },
  OAK: { primary: "#111418", secondary: "#A5ACAF" },
  LV: { primary: "#111418", secondary: "#A5ACAF" },
  PHI: { primary: "#004C54", secondary: "#A5ACAF" },
  CHI: { primary: "#0B162A", secondary: "#C83803" },
  DEN: { primary: "#FB4F14", secondary: "#002244" },
  MIA: { primary: "#008E97", secondary: "#FC4C02" },
  DET: { primary: "#0076B6", secondary: "#B0B7BC" },
  ARI: { primary: "#97233F", secondary: "#FFB612" },
  WAS: { primary: "#5A1414", secondary: "#FFB612" },
  GB: { primary: "#203731", secondary: "#FFB612" },
  IND: { primary: "#002C5F", secondary: "#A2AAAD" },
  PIT: { primary: "#101820", secondary: "#FFB612" },
  CAR: { primary: "#0085CA", secondary: "#101820" },
  KC: { primary: "#E31837", secondary: "#FFB81C" },
  BUF: { primary: "#00338D", secondary: "#C60C30" },
  CIN: { primary: "#FB4F14", secondary: "#101820" },
};

export function PlayerCard({
  player,
  slotLabel,
  variant = "slot",
  flippable = false,
  onSelect,
}: PlayerCardProps) {
  const [flipped, setFlipped] = React.useState(false);

  if (!player) {
    return (
      <button
        type="button"
        onClick={onSelect}
        aria-label={`Empty ${slotLabel ?? "roster"} slot`}
        className={`flex flex-col items-center justify-center gap-1 rounded-sm border border-dashed border-border-input bg-surface/80 text-text-muted transition duration-fast ease-standard hover:border-accent-text hover:text-text ${SIZE_CLASSES[variant]}`}
      >
        <span className="font-mono text-[10px] font-bold uppercase">
          {slotLabel ?? "EMPTY"}
        </span>
      </button>
    );
  }

  const effectiveOvr = player.boostedOvr ?? player.baseOvr;
  const isBoosted = effectiveOvr > player.baseOvr;
  const parts = player.name.trim().split(/\s+/);
  const firstName = player.firstName ?? (parts.length > 1 ? parts[0] : player.teamAbbr);
  const lastName = player.lastName ?? (parts.length > 1 ? parts.slice(1).join(" ") : parts[0]);
  const pipCount = TIER_PIPS[player.tier];
  const palette = TEAM_COLORS[player.teamAbbr] ?? { primary: "#1c2638", secondary: "#94a3b8" };
  const jerseyNo = player.jerseyNumber ?? (effectiveOvr % 89) + 10;

  const handleClick = () => {
    if (flippable) setFlipped((prev) => !prev);
    onSelect?.();
  };

  const statEntries = Object.entries(player.stats ?? {}).slice(0, 9);

  return (
    <div className={`perspective-1000 shrink-0 ${SIZE_CLASSES[variant]}`}>
      <button
        type="button"
        onClick={handleClick}
        aria-label={`${effectiveOvr} OVR ${player.position} ${player.name}, ${player.tier} tier${flippable ? ", press to flip card" : ""}`}
        aria-pressed={flippable ? flipped : undefined}
        className={`preserve-3d motion-safe-flip relative h-full w-full rounded-sm text-left transition-transform duration-flip ease-standard ${
          flipped ? "rotate-y-180" : ""
        }`}
      >
        {/* Front Face: MM16 sharp rectangular card with uniformed player portrait + jersey number */}
        <div
          className={`backface-hidden absolute inset-0 flex flex-col justify-between overflow-hidden rounded-sm border border-border bg-surface shadow-card ${
            player.tier === "elite"
              ? "shadow-glow-elite"
              : player.tier === "master"
                ? "shadow-glow-master"
                : ""
          }`}
          style={{
            backgroundImage: `linear-gradient(145deg, ${palette.primary}cc 0%, #14171c 65%, #0b0d10 100%)`,
          }}
        >
          {/* Top-left Team Crest & Top-right OVR + POS */}
          <div className="relative z-10 flex items-start justify-between p-1.5">
            <div className="flex flex-col items-start gap-0.5">
              <span
                className="inline-flex h-4 min-w-[22px] items-center justify-center rounded-sm border px-1 font-display text-[8px] font-extrabold text-text shadow-card"
                style={{ backgroundColor: palette.primary, borderColor: palette.secondary }}
              >
                {player.teamAbbr}
              </span>
              {player.isAuctionable === false && (
                <Lock className="h-2.5 w-2.5 text-text-muted" aria-label="Non-auctionable" />
              )}
            </div>
            <div className="text-right leading-none drop-shadow">
              <span
                className={`block font-display font-extrabold tracking-tight ${
                  variant === "full" ? "text-2xl" : variant === "strip" ? "text-lg" : "text-base"
                } ${isBoosted ? "text-success-text" : "text-text"}`}
              >
                {effectiveOvr}
              </span>
              <span className="block font-display text-[10px] font-bold uppercase text-text">
                {player.position}
              </span>
            </div>
          </div>

          {/* Uniformed Football Player Cutout SVG (Helmet + Pads + Jersey #) */}
          <div className="pointer-events-none absolute inset-x-0 bottom-6 top-3 flex items-center justify-center">
            <svg viewBox="0 0 80 86" className="h-full w-auto" aria-hidden="true">
              {/* Helmet */}
              <circle cx="40" cy="20" r="11" fill={palette.primary} stroke={palette.secondary} strokeWidth="2" />
              <rect x="38" y="9" width="4" height="22" fill={palette.secondary} />
              <rect x="33" y="21" width="14" height="8" rx="2" fill="none" stroke={palette.secondary} strokeWidth="1.5" />
              {/* Shoulder Pads & Jersey */}
              <path
                d="M24 31 L56 31 L72 45 L63 55 L59 52 L57 84 L23 84 L21 52 L17 55 L8 45 Z"
                fill={palette.primary}
                stroke={palette.secondary}
                strokeWidth="1.8"
              />
              <rect x="17" y="34" width="4" height="12" fill={palette.secondary} />
              <rect x="59" y="34" width="4" height="12" fill={palette.secondary} />
              <text
                x="40"
                y="63"
                textAnchor="middle"
                fill="#f8fafc"
                fontSize="22"
                fontWeight="800"
                fontFamily="Barlow Condensed, sans-serif"
              >
                {jerseyNo}
              </text>
            </svg>
          </div>

          {/* Optional HIGH upgrade badge */}
          {player.showHighUpgrade && (
            <div className="absolute bottom-7 right-1 z-20 flex flex-col items-center rounded-sm border border-success-text bg-turf px-1 py-0.5 leading-none">
              <ChevronUp className="h-2.5 w-2.5 text-success-text" aria-hidden="true" />
              <span className="font-display text-[8px] font-extrabold text-text">
                HIGH
              </span>
            </div>
          )}

          {/* Bottom dark nameplate + 4 vertical tier pips + tier stripe */}
          <div className="relative z-10">
            <div className="flex items-end justify-between gap-1 bg-bg/95 px-1.5 py-1">
              <div className="min-w-0 leading-none">
                <span
                  className={`block truncate font-display text-[8px] font-bold uppercase tracking-wide ${TIER_FIRST_NAME_TEXT[player.tier]}`}
                >
                  {firstName}
                </span>
                <span className="block truncate font-display text-[11px] font-extrabold uppercase tracking-tight text-text">
                  {lastName}
                </span>
              </div>
              <div className="flex flex-col gap-[2px] pb-0.5" aria-hidden="true">
                {[0, 1, 2, 3].map((idx) => (
                  <span
                    key={idx}
                    className={`h-[3px] w-[3px] ${
                      idx >= 4 - pipCount ? TIER_BOTTOM_BAR[player.tier] : "bg-border"
                    }`}
                  />
                ))}
              </div>
            </div>
            <div className={`h-[3px] w-full ${TIER_BOTTOM_BAR[player.tier]}`} />
          </div>
        </div>

        {/* Back Face (Stats Grid) */}
        <div className="backface-hidden rotate-y-180 absolute inset-0 flex flex-col justify-between overflow-hidden rounded-sm border border-border bg-surface p-2 shadow-card">
          <div className="flex items-center justify-between border-b border-border pb-1">
            <span className="truncate font-display text-xs font-bold uppercase text-text">
              {lastName}
            </span>
            <span className="font-mono text-[10px] font-bold text-accent-text">
              {effectiveOvr} {player.position}
            </span>
          </div>
          <div className="my-1 grid grid-cols-3 gap-1">
            {statEntries.length > 0 ? (
              statEntries.map(([key, val]) => (
                <div key={key} className="rounded-sm bg-surface-raised px-1 py-0.5 text-center">
                  <span className="block font-mono text-[8px] uppercase text-text-muted">
                    {key}
                  </span>
                  <span className="font-mono text-[10px] font-bold text-text">{val}</span>
                </div>
              ))
            ) : (
              <p className="col-span-3 text-center text-[10px] text-text-muted">No stats</p>
            )}
          </div>
          <div className="flex items-center justify-between text-[9px] text-text-muted">
            <span>{player.program}</span>
            <span className="inline-flex items-center gap-0.5">
              <RotateCw className="h-2.5 w-2.5" aria-hidden="true" />
              Flip
            </span>
          </div>
        </div>
      </button>
    </div>
  );
}
