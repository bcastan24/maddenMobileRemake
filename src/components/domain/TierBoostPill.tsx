import * as React from "react";
import { Sparkles } from "lucide-react";

export type CardTier = "bronze" | "silver" | "gold" | "elite" | "master";

const TIER_CLASSES: Record<CardTier, string> = {
  bronze: "bg-tier-bronze text-on-tier-bronze",
  silver: "bg-tier-silver text-on-tier-silver",
  gold: "bg-tier-gold text-on-tier-gold",
  elite: "bg-tier-elite text-on-tier-elite shadow-glow-elite",
  master: "bg-tier-master text-on-tier-master shadow-glow-master",
};

export interface TierPillProps {
  tier: CardTier;
  size?: "xs" | "sm";
}

export function TierPill({ tier, size = "xs" }: TierPillProps) {
  const sizeClass =
    size === "xs" ? "h-5 px-2 text-xs" : "h-6 px-2.5 text-xs";

  return (
    <span
      className={`inline-flex items-center gap-1 rounded-pill font-mono font-bold uppercase tracking-wide ${sizeClass} ${TIER_CLASSES[tier]}`}
    >
      {(tier === "elite" || tier === "master") && (
        <Sparkles className="h-3 w-3" aria-hidden="true" />
      )}
      {tier}
    </span>
  );
}

export interface BoostPillProps {
  stat: string;
  amount: number;
  scope?: string;
}

export function BoostPill({ stat, amount, scope }: BoostPillProps) {
  return (
    <span
      title={scope ? `${scope} boost` : undefined}
      className="inline-flex items-center rounded-pill border border-success-text/40 bg-turf px-2 py-0.5 font-mono text-xs font-bold text-success-text"
    >
      +{amount} {stat.toUpperCase()}
    </span>
  );
}
