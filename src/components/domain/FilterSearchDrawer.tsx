"use client";

import * as React from "react";
import { SlidersHorizontal, RotateCcw } from "lucide-react";
import { Button } from "../ui/Button";
import { Input, Select } from "../ui/Input";

export interface FilterValues {
  query: string;
  position: string;
  tier: string;
  minOvr: string;
  maxPrice: string;
}

export interface FilterSearchDrawerProps {
  variant?: "binder" | "auction";
  defaultExpanded?: boolean;
  onApply?: (values: FilterValues) => void;
}

export function FilterSearchDrawer({
  variant = "auction",
  defaultExpanded = false,
  onApply,
}: FilterSearchDrawerProps) {
  const [expanded, setExpanded] = React.useState(defaultExpanded);
  const [values, setValues] = React.useState<FilterValues>({
    query: "",
    position: "ALL",
    tier: "ALL",
    minOvr: "",
    maxPrice: "",
  });

  const panelId = React.useId();

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    onApply?.(values);
  };

  const handleReset = () => {
    const empty = { query: "", position: "ALL", tier: "ALL", minOvr: "", maxPrice: "" };
    setValues(empty);
    onApply?.(empty);
  };

  return (
    <div className="rounded-lg border border-border bg-surface p-3">
      <div className="flex items-center justify-between gap-3">
        <button
          type="button"
          onClick={() => setExpanded((v) => !v)}
          aria-expanded={expanded}
          aria-controls={panelId}
          className="inline-flex min-h-[44px] items-center gap-2 text-sm font-semibold text-text hover:text-accent-text"
        >
          <SlidersHorizontal className="h-4 w-4 text-accent-text" aria-hidden="true" />
          <span>{variant === "auction" ? "Market Search Filters" : "Binder Filters"}</span>
        </button>
        <Button variant="ghost" size="sm" onClick={handleReset}>
          <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" />
          Reset
        </Button>
      </div>

      {expanded && (
        <form
          id={panelId}
          onSubmit={handleSubmit}
          className="mt-3 grid grid-cols-1 gap-3 border-t border-border pt-3 sm:grid-cols-2 lg:grid-cols-5"
        >
          <Input
            label="Player / Item"
            placeholder="Search name..."
            value={values.query}
            onChange={(e) => setValues({ ...values, query: e.target.value })}
          />
          <Select
            label="Position"
            value={values.position}
            onChange={(e) => setValues({ ...values, position: e.target.value })}
          >
            <option value="ALL">All Positions</option>
            <option value="QB">QB</option>
            <option value="HB">HB</option>
            <option value="WR">WR</option>
            <option value="CB">CB</option>
            <option value="MLB">MLB</option>
          </Select>
          <Select
            label="Tier"
            value={values.tier}
            onChange={(e) => setValues({ ...values, tier: e.target.value })}
          >
            <option value="ALL">All Tiers</option>
            <option value="bronze">Bronze</option>
            <option value="silver">Silver</option>
            <option value="gold">Gold</option>
            <option value="elite">Elite</option>
          </Select>
          <Input
            label="Min OVR"
            type="number"
            placeholder="70"
            value={values.minOvr}
            onChange={(e) => setValues({ ...values, minOvr: e.target.value })}
          />
          {variant === "auction" ? (
            <Input
              label="Max BIN"
              type="number"
              placeholder="25000"
              value={values.maxPrice}
              onChange={(e) => setValues({ ...values, maxPrice: e.target.value })}
            />
          ) : (
            <div className="flex items-end">
              <Button type="submit" className="w-full">
                Apply
              </Button>
            </div>
          )}
          {variant === "auction" && (
            <div className="flex items-end sm:col-span-2 lg:col-span-5 lg:justify-end">
              <Button type="submit">Apply Search</Button>
            </div>
          )}
        </form>
      )}
    </div>
  );
}
