import * as React from "react";
import { Check, Lock, PlusCircle } from "lucide-react";

export type SetSlotState = "empty" | "eligible" | "filled" | "locked";

export interface SetSlotCardProps {
  index: number;
  total: number;
  requirementLabel: string;
  state: SetSlotState;
  filledLabel?: string;
  onClick?: () => void;
}

const STATE_STYLES: Record<SetSlotState, string> = {
  empty: "border-dashed border-border-input bg-surface text-text-muted",
  eligible: "border-solid border-accent-text bg-surface-raised text-text",
  filled: "border-solid border-success-text bg-surface-raised text-text",
  locked: "border-solid border-warning-text bg-surface text-warning-text",
};

export function SetSlotCard({
  index,
  total,
  requirementLabel,
  state,
  filledLabel,
  onClick,
}: SetSlotCardProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={state === "locked"}
      aria-label={`Slot ${index} of ${total}: ${requirementLabel}, ${state}`}
      className={`flex h-[120px] w-24 flex-col items-center justify-between rounded-md border-2 p-2 text-center transition duration-fast ease-standard hover:brightness-110 disabled:cursor-not-allowed disabled:opacity-60 ${STATE_STYLES[state]}`}
    >
      <span className="font-mono text-[10px] font-bold uppercase text-text-muted">
        #{index}
      </span>

      <div className="my-auto flex flex-col items-center gap-1">
        {state === "filled" ? (
          <Check className="h-6 w-6 text-success-text" aria-hidden="true" />
        ) : state === "locked" ? (
          <Lock className="h-5 w-5 text-warning-text" aria-hidden="true" />
        ) : (
          <PlusCircle
            className={`h-6 w-6 ${
              state === "eligible" ? "text-accent-text" : "text-text-muted"
            }`}
            aria-hidden="true"
          />
        )}
      </div>

      <span className="line-clamp-2 text-[11px] font-semibold leading-tight">
        {state === "filled" && filledLabel ? filledLabel : requirementLabel}
      </span>
    </button>
  );
}
