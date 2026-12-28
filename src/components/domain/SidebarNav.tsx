import * as React from "react";
import {
  Home,
  MapPin,
  Users,
  Layers,
  ShoppingBag,
  Gavel,
  Swords,
  Calendar,
  Trophy,
  Settings,
} from "lucide-react";

export interface SidebarNavItem {
  id: string;
  label: string;
  badge?: number;
  icon: React.ComponentType<{ className?: string }>;
}

export const DEFAULT_NAV_ITEMS: SidebarNavItem[] = [
  { id: "hub", label: "Home Hub", icon: Home },
  { id: "live-events", label: "Live Events", badge: 3, icon: MapPin },
  { id: "my-team", label: "My Team", icon: Users },
  { id: "sets", label: "Sets", badge: 1, icon: Layers },
  { id: "store", label: "Store & Packs", icon: ShoppingBag },
  { id: "auctions", label: "Auction House", icon: Gavel },
  { id: "h2h", label: "Head-to-Head", badge: 2, icon: Swords },
  { id: "seasons", label: "Seasons", icon: Calendar },
  { id: "trophy-room", label: "Trophy Room", icon: Trophy },
  { id: "settings", label: "Settings", icon: Settings },
];

export interface SidebarNavProps {
  items?: SidebarNavItem[];
  activeId: string;
  onSelect?: (id: string) => void;
}

export function SidebarNav({
  items = DEFAULT_NAV_ITEMS,
  activeId,
  onSelect,
}: SidebarNavProps) {
  return (
    <nav
      aria-label="Primary"
      className="flex w-64 flex-col gap-1 rounded-lg border border-border bg-surface p-3"
    >
      {items.map((item) => {
        const Icon = item.icon;
        const isActive = item.id === activeId;
        return (
          <button
            key={item.id}
            type="button"
            onClick={() => onSelect?.(item.id)}
            aria-current={isActive ? "page" : undefined}
            className={`flex min-h-[44px] w-full items-center justify-between rounded-md px-3 py-2 text-sm font-semibold transition duration-fast ease-standard ${
              isActive
                ? "border-l-4 border-accent-text bg-surface-raised text-text"
                : "text-text-muted hover:bg-surface-raised hover:text-text"
            }`}
          >
            <span className="flex items-center gap-3">
              <Icon
                className={`h-4 w-4 ${isActive ? "text-accent-text" : "text-text-muted"}`}
                aria-hidden="true"
              />
              <span>{item.label}</span>
            </span>
            {item.badge !== undefined && item.badge > 0 && (
              <span className="inline-flex min-w-[20px] items-center justify-center rounded-pill bg-accent px-1.5 py-0.5 font-mono text-[10px] font-bold text-on-accent">
                {item.badge}
              </span>
            )}
          </button>
        );
      })}
    </nav>
  );
}
