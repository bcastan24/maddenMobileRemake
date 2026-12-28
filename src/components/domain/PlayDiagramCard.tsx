import * as React from "react";
import { AlertTriangle } from "lucide-react";

export type PlayCategory = "run" | "short_pass" | "long_pass" | "pa" | "st";

export interface PlayDiagramCardProps {
  name: string;
  formation: string;
  category: PlayCategory;
  selected?: boolean;
  countered?: boolean;
  onSelect?: () => void;
}

const CATEGORY_LABEL: Record<PlayCategory, string> = {
  run: "RUN",
  short_pass: "SHORT",
  long_pass: "LONG",
  pa: "PA",
  st: "ST",
};

export function PlayDiagramCard({
  name,
  formation,
  category,
  selected = false,
  countered = false,
  onSelect,
}: PlayDiagramCardProps) {
  return (
    <button
      type="button"
      onClick={onSelect}
      aria-pressed={selected}
      className={`relative flex h-32 w-[168px] flex-col justify-between overflow-hidden rounded-md border-2 bg-turf p-2 text-left text-on-turf shadow-card transition duration-fast ease-standard ${
        selected ? "border-accent-text ring-2 ring-accent-text/40" : "border-border hover:border-border-input"
      }`}
    >
      <div className="flex items-center justify-between gap-1">
        <span className="rounded-sm bg-bg/70 px-1.5 py-0.5 font-mono text-[10px] font-bold uppercase text-on-turf">
          {CATEGORY_LABEL[category]}
        </span>
        {countered && (
          <span className="inline-flex items-center gap-1 rounded-sm bg-danger px-1.5 py-0.5 font-mono text-[10px] font-bold text-on-danger">
            <AlertTriangle className="h-3 w-3" aria-hidden="true" />
            100%
          </span>
        )}
      </div>

      {/* Clean-room SVG route diagram */}
      <svg
        viewBox="0 0 140 56"
        className="h-14 w-full"
        aria-hidden="true"
      >
        <line x1="0" y1="44" x2="140" y2="44" stroke="currentColor" strokeOpacity="0.35" strokeDasharray="4 3" />
        <line x1="0" y1="22" x2="140" y2="22" stroke="currentColor" strokeOpacity="0.2" />
        {category === "run" ? (
          <path d="M 70 50 Q 82 34 102 12" fill="none" stroke="var(--color-warning-text)" strokeWidth="2.5" strokeLinecap="round" />
        ) : (
          <>
            <path d="M 24 44 L 24 20 L 58 10" fill="none" stroke="var(--color-warning-text)" strokeWidth="2.5" strokeLinecap="round" />
            <path d="M 116 44 L 116 26 L 86 26" fill="none" stroke="var(--color-accent-text)" strokeWidth="2" strokeLinecap="round" />
            <path d="M 70 46 Q 92 42 98 28" fill="none" stroke="currentColor" strokeOpacity="0.7" strokeWidth="1.75" strokeDasharray="3 2" />
          </>
        )}
        <circle cx="70" cy="46" r="3" fill="currentColor" />
      </svg>

      <div>
        <p className="truncate font-display text-sm font-bold uppercase leading-tight text-on-turf">
          {name}
        </p>
        <p className="truncate text-[10px] text-on-turf/80">{formation}</p>
      </div>
    </button>
  );
}
