"use client";

import * as React from "react";
import {
  ArrowLeft,
  Banknote,
  Check,
  Coins,
  Flame,
  Mail,
  Menu,
  MoreVertical,
  Pause,
  RefreshCw,
  Shield,
  Timer,
  Trophy,
} from "lucide-react";
import { PlayerCard, type PlayerCardData } from "@/components/domain/PlayerCard";
import { Button } from "@/components/ui/Button";
import { Input, Select } from "@/components/ui/Input";
import { ModalDialog } from "@/components/ui/ModalDialog";
import { ToastBanner } from "@/components/ui/ToastBanner";
import { PlayDiagramCard } from "@/components/domain/PlayDiagramCard";

type PreviewTab = "lineup" | "map" | "auctions" | "pack" | "gameplay" | "tokens";

const DEFENSE_TOP_ROW: { label?: string; player: PlayerCardData }[] = [
  {
    player: {
      id: "cb1",
      firstName: "Jimmy",
      lastName: "Smith",
      name: "Jimmy Smith",
      position: "CB",
      teamAbbr: "BAL",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    player: {
      id: "fs",
      firstName: "Nate",
      lastName: "Allen",
      name: "Nate Allen",
      position: "S",
      teamAbbr: "OAK",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    label: "3 - 4",
    player: {
      id: "olb1",
      firstName: "Elvis",
      lastName: "Dumervil",
      name: "Elvis Dumervil",
      position: "LB",
      teamAbbr: "BAL",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    player: {
      id: "mlb1",
      firstName: "Kiko",
      lastName: "Alonso",
      name: "Kiko Alonso",
      position: "MLB",
      teamAbbr: "PHI",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 82,
    },
  },
  {
    player: {
      id: "mlb2",
      firstName: "Connor",
      lastName: "Barwin",
      name: "Connor Barwin",
      position: "LB",
      teamAbbr: "PHI",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 82,
    },
  },
  {
    player: {
      id: "olb2",
      firstName: "Pernell",
      lastName: "McPhee",
      name: "Pernell McPhee",
      position: "LB",
      teamAbbr: "CHI",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    player: {
      id: "ss",
      firstName: "Darian",
      lastName: "Stewart",
      name: "Darian Stewart",
      position: "S",
      teamAbbr: "DEN",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 82,
    },
  },
  {
    player: {
      id: "cb2",
      firstName: "Brent",
      lastName: "Grimes",
      name: "Brent Grimes",
      position: "CB",
      teamAbbr: "MIA",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
];

const DEFENSE_BOTTOM_ROW: { badge?: string; player: PlayerCardData }[] = [
  {
    badge: "NICKEL",
    player: {
      id: "nickel",
      firstName: "Rashean",
      lastName: "Mathis",
      name: "Rashean Mathis",
      position: "CB",
      teamAbbr: "DET",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 82,
    },
  },
  {
    player: {
      id: "de1",
      firstName: "Frostee",
      lastName: "Rucker",
      name: "Frostee Rucker",
      position: "DE",
      teamAbbr: "ARI",
      program: "Base Elite",
      tier: "elite",
      baseOvr: 86,
      stats: { SPD: 79, STR: 89, PWM: 91, BSH: 90, TAK: 88, AWR: 85 },
    },
  },
  {
    badge: "4 - 3",
    player: {
      id: "dt1",
      firstName: "Dan",
      lastName: "Williams",
      name: "Dan Williams",
      position: "DT",
      teamAbbr: "OAK",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 84,
    },
  },
  {
    player: {
      id: "dt2",
      firstName: "Terrance",
      lastName: "Knighton",
      name: "Terrance Knighton",
      position: "DT",
      teamAbbr: "WAS",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    player: {
      id: "de2",
      firstName: "Mike",
      lastName: "Daniels",
      name: "Mike Daniels",
      position: "DE",
      teamAbbr: "GB",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
  },
  {
    badge: "DIME",
    player: {
      id: "dime",
      firstName: "Darius",
      lastName: "Slay",
      name: "Darius Slay",
      position: "CB",
      teamAbbr: "DET",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 82,
    },
  },
];

const AUCTION_CARDS: {
  player: PlayerCardData;
  sold?: boolean;
  timer?: string;
  start: string;
  bid: string;
  bin: string;
}[] = [
  {
    player: {
      id: "ah1",
      firstName: "Tom",
      lastName: "Brady",
      name: "Tom Brady",
      position: "QB",
      teamAbbr: "NE",
      program: "Base Elite",
      tier: "elite",
      baseOvr: 90,
      stats: { THP: 94, THA: 96, TAS: 95, TAM: 93, TAD: 89, AWR: 97 },
    },
    sold: true,
    start: "100",
    bid: "1,000",
    bin: "1,000",
  },
  {
    player: {
      id: "ah2",
      firstName: "Chris",
      lastName: "Ivory",
      name: "Chris Ivory",
      position: "HB",
      teamAbbr: "NYJ",
      program: "TOTW",
      tier: "gold",
      baseOvr: 83,
    },
    timer: "03:50:53",
    start: "1,000",
    bid: "3,000",
    bin: "3,000",
  },
  {
    player: {
      id: "ah3",
      firstName: "Alfred",
      lastName: "Morris",
      name: "Alfred Morris",
      position: "HB",
      teamAbbr: "WAS",
      program: "Base Gold",
      tier: "gold",
      baseOvr: 83,
    },
    sold: true,
    start: "3,000",
    bid: "7,000",
    bin: "7,000",
  },
  {
    player: {
      id: "ah4",
      firstName: "Brandon",
      lastName: "Marshall",
      name: "Brandon Marshall",
      position: "WR",
      teamAbbr: "NYJ",
      program: "Base Elite",
      tier: "elite",
      baseOvr: 86,
    },
    timer: "01:12:08",
    start: "12,000",
    bid: "18,500",
    bin: "24,000",
  },
];

const PACK_CARDS: PlayerCardData[] = [
  {
    id: "p1",
    firstName: "Jeff",
    lastName: "Linkenbach",
    name: "Jeff Linkenbach",
    position: "OG",
    teamAbbr: "IND",
    program: "Base Silver",
    tier: "silver",
    baseOvr: 67,
    showHighUpgrade: true,
  },
  {
    id: "p2",
    firstName: "Bronze",
    lastName: "Trophy",
    name: "Bronze Trophy",
    position: "SET",
    teamAbbr: "TR",
    program: "Collectible",
    tier: "bronze",
    baseOvr: 50,
  },
  {
    id: "p3",
    firstName: "Mitchell",
    lastName: "Van Dyk",
    name: "Mitchell Van Dyk",
    position: "OT",
    teamAbbr: "PIT",
    program: "Base Bronze",
    tier: "bronze",
    baseOvr: 60,
    showHighUpgrade: true,
  },
  {
    id: "p4",
    firstName: "Brandon",
    lastName: "Marshall",
    name: "Brandon Marshall",
    position: "WR",
    teamAbbr: "NYJ",
    program: "Base Elite",
    tier: "elite",
    baseOvr: 86,
    showHighUpgrade: true,
    stats: { SPD: 88, CAT: 94, CIT: 95, RTE: 91, STR: 84, AWR: 90 },
  },
  {
    id: "p5",
    firstName: "Brenton",
    lastName: "Bersin",
    name: "Brenton Bersin",
    position: "WR",
    teamAbbr: "CAR",
    program: "Base Silver",
    tier: "silver",
    baseOvr: 66,
  },
];

export default function DesignSystemPage() {
  const [tab, setTab] = React.useState<PreviewTab>("lineup");
  const [drawerOpen, setDrawerOpen] = React.useState(false);
  const [modalOpen, setModalOpen] = React.useState(false);

  return (
    <div className="min-h-screen bg-bg px-4 py-6 text-text">
      {/* Harness Bar */}
      <div className="mx-auto mb-5 flex max-w-[920px] flex-wrap items-center justify-between gap-3">
        <div>
          <p className="font-mono text-[11px] font-bold uppercase tracking-widest text-accent-text">
            iOS SwiftUI Design Preview · Landscape iPhone (844×390)
          </p>
          <h1 className="font-display text-2xl font-extrabold uppercase tracking-tight text-text">
            2015–2016 Madden Mobile UI Check
          </h1>
        </div>
        <div className="flex flex-wrap gap-1.5">
          {(
            [
              ["lineup", "S07 Manage Lineup"],
              ["map", "S05 Live Events"],
              ["auctions", "S13 Auctions"],
              ["pack", "S12 Pack Open"],
              ["gameplay", "S22 3D HUD"],
              ["tokens", "Tokens & States"],
            ] as [PreviewTab, string][]
          ).map(([id, label]) => (
            <button
              key={id}
              type="button"
              onClick={() => {
                setTab(id);
                setDrawerOpen(false);
              }}
              className={`rounded-sm border px-2.5 py-1.5 font-display text-xs font-bold uppercase tracking-wide transition ${
                tab === id
                  ? "border-accent-text bg-surface-raised text-accent-text"
                  : "border-border bg-surface text-text-muted hover:text-text"
              }`}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      {/* Landscape iPhone Bezel (844x390) */}
      {tab !== "tokens" ? (
        <div className="mx-auto w-full max-w-[868px] rounded-[28px] border-[6px] border-border bg-bg p-2 shadow-pop">
          <div className="relative h-[390px] w-full overflow-hidden rounded-[20px] border border-border/80 bg-bg">
            {/* Dynamic Island (left safe-area pill in landscape) */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute left-2 top-1/2 z-40 h-20 w-4 -translate-y-1/2 rounded-pill bg-bg/95 ring-1 ring-border/50"
            />

            {/* VIEW 1: S07 MANAGE LINEUP */}
            {tab === "lineup" && (
              <div className="mm-stadium-turf flex h-full flex-col">
                {/* Gunmetal Top Header */}
                <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between px-6 pl-8">
                  <div className="flex items-center gap-3">
                    <ArrowLeft className="h-4 w-4 text-text" aria-hidden="true" />
                    <span className="font-display text-lg font-extrabold uppercase tracking-wide text-text">
                      MANAGE LINEUP
                    </span>
                  </div>
                  <div className="flex items-center gap-5">
                    <div className="flex items-center gap-2">
                      <div className="flex h-7 w-7 items-center justify-center rounded-sm border border-tier-elite bg-surface-raised font-mono text-xs font-bold text-text">
                        82
                      </div>
                      <div className="w-24">
                        <div className="flex justify-between font-mono text-[9px] text-text-muted">
                          <span className="font-bold text-text">LV 28</span>
                          <span>339/1,250</span>
                        </div>
                        <div className="mt-0.5 h-1.5 w-full bg-bg">
                          <div className="h-full w-1/3 bg-success-text" />
                        </div>
                      </div>
                    </div>
                    <div className="flex items-center gap-4 text-center leading-none">
                      <div>
                        <span className="block font-display text-sm font-extrabold text-text">82</span>
                        <span className="font-display text-[9px] uppercase text-text-muted">OFFENSE</span>
                      </div>
                      <div>
                        <span className="block font-display text-sm font-extrabold text-text">82</span>
                        <span className="font-display text-[9px] uppercase text-text-muted">DEFENSE</span>
                      </div>
                      <div>
                        <span className="block font-display text-sm font-extrabold text-text">80</span>
                        <span className="font-display text-[9px] uppercase text-text-muted">SPECIAL</span>
                      </div>
                    </div>
                  </div>
                </div>

                {/* Sub-bar */}
                <div className="flex h-[34px] items-center justify-between border-b border-border bg-surface px-6 pl-8">
                  <div className="flex items-center gap-6 font-display text-xs font-bold uppercase">
                    <span className="text-text-muted">▪ Offense</span>
                    <span className="text-accent-text">■ Defense</span>
                    <span className="text-text-muted">▪ Special</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      className="mm-gunmetal-bar relative border border-border px-3 py-1 font-display text-[11px] font-bold uppercase text-text"
                    >
                      VIEW ITEMS
                      <span className="absolute inset-x-0 bottom-0 h-[2px] bg-accent-text" />
                    </button>
                    <button
                      type="button"
                      className="mm-gunmetal-bar border border-border px-3 py-1 font-display text-[11px] font-bold uppercase text-text"
                    >
                      BEST LINEUP
                    </button>
                  </div>
                </div>

                {/* Formation Grid */}
                <div className="flex flex-1 flex-col justify-evenly px-7 py-2">
                  {/* Top Row: CB - FS - 3-4 Linebackers - SS - CB */}
                  <div className="relative flex items-end justify-center gap-2">
                    {DEFENSE_TOP_ROW.map((item, idx) => (
                      <div key={item.player.id} className="relative flex flex-col items-center">
                        {idx === 3 && (
                          <span className="mb-1 rounded-sm border border-border bg-bg/90 px-2 py-0.5 font-mono text-[9px] font-bold text-text">
                            3 - 4
                          </span>
                        )}
                        <PlayerCard player={item.player} variant="slot" flippable />
                      </div>
                    ))}
                  </div>
                  {/* Bottom Row: NICKEL - 4-3 Line - DIME */}
                  <div className="flex items-end justify-center gap-3">
                    {DEFENSE_BOTTOM_ROW.map((item) => (
                      <div key={item.player.id} className="flex flex-col items-center">
                        {item.badge && (
                          <span className="mb-1 rounded-sm border border-border bg-bg/90 px-2 py-0.5 font-mono text-[9px] font-bold text-text">
                            {item.badge}
                          </span>
                        )}
                        <PlayerCard player={item.player} variant="slot" flippable />
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            )}

            {/* VIEW 2: S05 LIVE EVENTS MAP + S03 SIDEBAR */}
            {tab === "map" && (
              <div className="mm-carbon-bg relative flex h-full flex-col">
                {/* Top Gunmetal Bar */}
                <div className="mm-gunmetal-bar flex h-[46px] items-center justify-between px-4 pl-8">
                  <div className="flex items-center gap-3">
                    <button
                      type="button"
                      onClick={() => setDrawerOpen((v) => !v)}
                      aria-label="Toggle MM16 Sidebar Drawer"
                      className="flex h-9 w-9 items-center justify-center rounded-sm border border-border bg-surface text-text hover:border-accent-text"
                    >
                      <Menu className="h-4 w-4" />
                    </button>
                    <span className="font-display text-lg font-extrabold uppercase tracking-wide text-text">
                      LIVE EVENTS
                    </span>
                  </div>
                  <div className="flex items-center gap-4">
                    <div className="w-28">
                      <div className="flex items-center justify-between font-mono text-[10px]">
                        <span className="inline-flex items-center gap-1 font-bold text-text-muted">
                          <Flame className="h-3 w-3 text-warning-text" /> STAMINA
                        </span>
                        <span className="font-bold text-text">33/33</span>
                      </div>
                      <div className="mt-0.5 h-1.5 w-full bg-bg">
                        <div className="h-full w-full bg-warning" />
                      </div>
                    </div>
                    <div className="flex items-center gap-1.5">
                      <Coins className="h-4 w-4 text-warning-text" />
                      <div className="leading-none">
                        <span className="block text-[9px] font-bold text-text-muted">COINS</span>
                        <span className="font-mono text-xs font-bold text-text">176,485</span>
                      </div>
                    </div>
                    <div className="flex items-center gap-1.5">
                      <Banknote className="h-4 w-4 text-success-text" />
                      <div className="leading-none">
                        <span className="block text-[9px] font-bold text-text-muted">CASH</span>
                        <span className="font-mono text-xs font-bold text-success-text">450</span>
                      </div>
                    </div>
                    <div className="flex items-center gap-1 text-text-muted">
                      <Mail className="h-4 w-4" />
                      <Trophy className="h-4 w-4" />
                      <MoreVertical className="h-4 w-4" />
                    </div>
                  </div>
                </div>

                {/* US Extruded Map Silhouette + Event Pins */}
                <div className="relative flex-1 overflow-hidden">
                  <svg
                    viewBox="0 0 800 320"
                    className="h-full w-full"
                    aria-label="United States Live Events Map"
                  >
                    <path
                      d="M70,70 L185,55 L320,62 L495,58 L625,75 L715,52 L735,92 L675,148 L642,218 L662,272 L635,280 L608,225 L510,226 L445,258 L398,292 L352,248 L242,226 L120,208 L65,142 Z"
                      fill="#181c22"
                      stroke="#eab308"
                      strokeWidth="3.5"
                      strokeLinejoin="round"
                    />
                    <path
                      d="M210,60 L210,220 M355,62 L355,248 M495,62 L495,226 M120,145 L675,145"
                      stroke="#2a303a"
                      strokeWidth="1"
                    />
                  </svg>

                  {/* Map Pins */}
                  <div className="absolute left-[18%] top-[44%] flex items-center gap-2">
                    <div className="flex h-12 w-12 items-center justify-center rounded-sm border-2 border-danger bg-surface-raised shadow-card">
                      <Shield className="h-6 w-6 text-danger-text" />
                    </div>
                    <div className="leading-tight">
                      <span className="block font-display text-[10px] font-extrabold uppercase text-warning-text">
                        NEW
                      </span>
                      <span className="block font-display text-xs font-bold text-text">
                        NFL Domination
                      </span>
                      <span className="font-mono text-[10px] text-text-muted">33:19</span>
                    </div>
                  </div>

                  <div className="absolute left-[36%] top-[18%] flex items-center gap-2">
                    <div className="flex h-11 w-11 items-center justify-center rounded-sm border-2 border-text bg-surface-raised shadow-card">
                      <span className="font-display text-xs font-extrabold text-text-muted">GP</span>
                    </div>
                    <div className="leading-tight">
                      <span className="block font-display text-xs font-bold text-text">
                        NFL Gameplan
                      </span>
                      <span className="font-mono text-[10px] text-text-muted">3 Days 33 Mins</span>
                    </div>
                  </div>

                  <div className="absolute left-[63%] top-[55%] flex items-center gap-2">
                    <div className="flex h-12 w-12 items-center justify-center rounded-sm border-2 border-text bg-danger shadow-card">
                      <Timer className="h-6 w-6 text-on-danger" />
                    </div>
                    <div className="leading-tight">
                      <span className="block font-display text-[10px] font-extrabold uppercase text-warning-text">
                        NEW
                      </span>
                      <span className="block font-display text-xs font-bold text-text">
                        Daily Warm-up
                      </span>
                    </div>
                  </div>

                  {/* Toggleable MM16 Left Sidebar Drawer */}
                  {drawerOpen && (
                    <aside className="absolute inset-y-0 left-0 z-30 flex w-[215px] flex-col border-r border-border bg-surface/95 pl-5 shadow-pop">
                      <div className="flex items-center gap-2 border-b border-border p-2.5">
                        <div className="flex h-8 w-8 items-center justify-center rounded-sm bg-accent font-mono text-xs font-bold text-on-accent">
                          82
                        </div>
                        <div className="min-w-0 flex-1">
                          <p className="truncate font-display text-xs font-bold uppercase text-text">
                            GRIDIRON_16
                          </p>
                          <p className="font-mono text-[9px] text-success-text">LV 28 · 339/1,250</p>
                        </div>
                      </div>
                      <div className="flex flex-1 flex-col divide-y divide-border/50 text-xs font-bold uppercase">
                        {[
                          ["LIVE EVENTS", "border-l-warning-text", true],
                          ["HEAD TO HEAD", "border-l-accent-text", false],
                          ["SEASON", "border-l-success-text", false],
                          ["LEAGUES", "border-l-tier-master", false],
                          ["MY TEAM", "border-l-transparent", false],
                          ["SETS", "border-l-transparent", false],
                          ["STORE", "border-l-transparent", false],
                          ["AUCTIONS", "border-l-transparent", false],
                        ].map(([label, stripe, active]) => (
                          <button
                            key={String(label)}
                            type="button"
                            onClick={() => setDrawerOpen(false)}
                            className={`flex items-center justify-between border-l-4 px-3 py-2 text-left font-display ${stripe} ${
                              active ? "bg-surface-raised text-text" : "text-text-muted hover:text-text"
                            }`}
                          >
                            <span>{label}</span>
                          </button>
                        ))}
                      </div>
                    </aside>
                  )}
                </div>
              </div>
            )}

            {/* VIEW 3: S13 AUCTION HOUSE */}
            {tab === "auctions" && (
              <div className="mm-stadium-turf flex h-full flex-col">
                <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between px-6 pl-8">
                  <div className="flex items-center gap-3">
                    <ArrowLeft className="h-4 w-4 text-text" />
                    <span className="font-display text-lg font-extrabold uppercase text-text">
                      AUCTIONS
                    </span>
                  </div>
                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      onClick={() => setModalOpen(true)}
                      className="mm-gunmetal-bar relative border border-border px-4 py-1 font-display text-xs font-bold uppercase text-text"
                    >
                      SEARCH
                      <span className="absolute inset-x-0 bottom-0 h-[2px] bg-accent-text" />
                    </button>
                    <button
                      type="button"
                      className="mm-gunmetal-bar relative border border-border px-4 py-1 font-display text-xs font-bold uppercase text-text"
                    >
                      SELL
                      <span className="absolute inset-x-0 bottom-0 h-[2px] bg-accent-text" />
                    </button>
                    <div className="ml-2 flex items-center gap-1.5">
                      <Coins className="h-4 w-4 text-warning-text" />
                      <span className="font-mono text-xs font-bold text-text">1,463,457</span>
                    </div>
                  </div>
                </div>

                {/* Browse / My Auctions / My Bids */}
                <div className="flex h-[34px] items-center justify-between border-b border-border bg-surface px-6 pl-8">
                  <div className="flex items-center gap-8 font-display text-xs font-bold uppercase">
                    <span className="text-accent-text">■ Browse</span>
                    <span className="text-text-muted">▪ My Auctions</span>
                    <span className="text-text-muted">▪ My Bids</span>
                  </div>
                  <button
                    type="button"
                    aria-label="Refresh listings"
                    className="flex h-6 w-6 items-center justify-center rounded-sm bg-text text-bg"
                  >
                    <RefreshCw className="h-3.5 w-3.5" />
                  </button>
                </div>

                {/* Horizontal Card Strip */}
                <div className="flex flex-1 items-center gap-4 overflow-x-auto px-8 py-2">
                  {AUCTION_CARDS.map((lot) => (
                    <div
                      key={lot.player.id}
                      className="flex w-[144px] shrink-0 flex-col items-center rounded-sm border border-border bg-surface/95 p-2 shadow-card"
                    >
                      <PlayerCard player={lot.player} variant="strip" />
                      <div className="mt-1.5 w-full border-t border-border pt-1.5 text-center">
                        {lot.sold ? (
                          <div className="mb-1 leading-tight">
                            <span className="inline-flex items-center gap-1 font-display text-xs font-extrabold uppercase text-success-text">
                              <Check className="h-3.5 w-3.5" /> ITEM SOLD
                            </span>
                            <span className="block font-display text-[9px] uppercase text-text-muted">
                              AUCTION COMPLETE
                            </span>
                          </div>
                        ) : (
                          <div className="mb-1 leading-none">
                            <span className="block font-mono text-sm font-bold tracking-wider text-success-text">
                              {lot.timer}
                            </span>
                            <span className="font-mono text-[8px] uppercase text-text-muted">
                              HOUR MIN SEC
                            </span>
                          </div>
                        )}
                        <div className="space-y-0.5 text-[10px]">
                          <div className="flex justify-between text-text-muted">
                            <span>Start Price</span>
                            <span className="font-mono font-bold text-text">{lot.start}</span>
                          </div>
                          <div className="flex justify-between text-text-muted">
                            <span>Current Bid</span>
                            <span className="font-mono font-bold text-text">{lot.bid}</span>
                          </div>
                          <div className="flex justify-between text-text-muted">
                            <span>Buy Now</span>
                            <span className="font-mono font-bold text-warning-text">{lot.bin}</span>
                          </div>
                        </div>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* VIEW 4: S12 PACK OPENING */}
            {tab === "pack" && (
              <div className="mm-carbon-bg flex h-full flex-col">
                <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between px-6 pl-8">
                  <span className="font-display text-lg font-extrabold uppercase text-text">
                    ALL-PRO PACK
                  </span>
                  <div className="flex h-7 w-7 items-center justify-center rounded-sm border border-accent-text bg-surface-raised font-mono text-xs font-bold text-text">
                    70
                  </div>
                </div>
                <div className="border-b border-border bg-surface py-1 text-center text-xs font-semibold text-text-muted">
                  Tap each item to reveal/view details. Swipe to scroll.
                </div>
                <div className="flex flex-1 items-center justify-center gap-3 overflow-x-auto px-6">
                  {PACK_CARDS.map((card) => (
                    <PlayerCard key={card.id} player={card} variant="strip" flippable />
                  ))}
                </div>
                <div className="flex h-[46px] items-center justify-between border-t border-border bg-surface px-8">
                  <Button variant="secondary" size="sm">
                    GO TO SETS
                  </Button>
                  <div className="flex gap-3">
                    <button
                      type="button"
                      className="mm-gunmetal-bar relative border border-border px-5 py-1.5 font-display text-xs font-bold uppercase text-text"
                    >
                      UPDATE TEAM
                      <span className="absolute inset-x-0 bottom-0 h-[2.5px] bg-success-text" />
                    </button>
                    <Button variant="secondary" size="sm">
                      CONTINUE
                    </Button>
                  </div>
                </div>
              </div>
            )}

            {/* VIEW 5: S22 3D GAMEPLAY HUD */}
            {tab === "gameplay" && (
              <div className="relative flex h-full flex-col justify-between overflow-hidden bg-gradient-to-b from-bg via-turf to-turf p-3 pl-8">
                {/* Yard lines perspective hint */}
                <div
                  aria-hidden="true"
                  className="pointer-events-none absolute inset-x-0 bottom-0 top-14 opacity-30"
                  style={{
                    backgroundImage:
                      "repeating-linear-gradient(0deg, transparent, transparent 36px, #f8fafc 36px, #f8fafc 38px)",
                  }}
                />
                {/* Top Broadcast Scorebug */}
                <div className="relative z-10 flex items-center justify-between gap-2">
                  <div className="mm-gunmetal-bar flex flex-1 items-center justify-between rounded-sm border border-border px-3 py-1.5">
                    <span className="font-display text-xs font-extrabold uppercase tracking-wider text-danger-text">
                      GRIDIRON
                    </span>
                    <div className="flex items-center gap-4 font-mono text-sm font-bold">
                      <span className="flex items-center gap-1.5 text-text">
                        DAL <span className="rounded-sm bg-bg px-2 py-0.5">6</span>
                        <span className="text-[10px] text-warning-text">▮▮▮</span>
                      </span>
                      <span className="flex items-center gap-1.5 text-text">
                        WAS <span className="rounded-sm bg-bg px-2 py-0.5">0</span>
                        <span className="text-[10px] text-warning-text">▮▮▮</span>
                      </span>
                    </div>
                    <div className="flex items-center gap-3 font-mono text-xs text-text-muted">
                      <span className="font-bold text-text">DRIVE 1</span>
                      <span>1ST &amp; 10</span>
                      <span className="text-warning-text">0:45</span>
                    </div>
                  </div>
                  <button
                    type="button"
                    aria-label="Pause game"
                    className="flex h-9 w-9 items-center justify-center rounded-sm bg-text text-bg shadow-card"
                  >
                    <Pause className="h-4 w-4" />
                  </button>
                </div>

                {/* Floating Receiver Pass Badges */}
                <div className="relative z-10 flex items-center justify-around px-16">
                  {["Y", "X", "LB", "A"].map((btn) => (
                    <span
                      key={btn}
                      className="flex h-9 w-9 items-center justify-center rounded-pill border-2 border-text bg-bg/70 font-mono text-xs font-bold text-text"
                    >
                      {btn}
                    </span>
                  ))}
                </div>

                {/* Bottom Touch Controls */}
                <div className="relative z-10 flex items-end justify-between px-4 pb-1">
                  <div className="flex h-20 w-20 items-center justify-center rounded-pill border-2 border-text/40 bg-bg/50">
                    <div className="h-9 w-9 rounded-pill bg-text/80" />
                  </div>
                  <div className="flex items-center gap-3">
                    <button
                      type="button"
                      className="flex h-16 w-16 items-center justify-center rounded-pill border-2 border-warning-text bg-bg/70 font-display text-xs font-extrabold uppercase text-text"
                    >
                      SKILL
                    </button>
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>
      ) : (
        /* TOKENS & PRIMITIVES CHECK */
        <div className="mx-auto grid max-w-[920px] grid-cols-1 gap-5 md:grid-cols-2">
          <div className="rounded-md border border-border bg-surface p-4">
            <h2 className="font-display text-lg font-bold uppercase text-text">
              Buttons &amp; Inputs
            </h2>
            <div className="mt-3 flex flex-wrap gap-2">
              <Button variant="primary">Primary</Button>
              <Button variant="secondary">Secondary</Button>
              <Button variant="success">Claim</Button>
              <Button variant="danger">Forfeit</Button>
              <Button variant="primary" loading>
                Wait
              </Button>
            </div>
            <div className="mt-4 grid grid-cols-2 gap-3">
              <Input label="Start Price" type="number" defaultValue="1000" />
              <Select label="Duration" defaultValue="4">
                <option value="4">4 Hours</option>
                <option value="8">8 Hours</option>
              </Select>
            </div>
            <div className="mt-4">
              <ToastBanner
                variant="warning"
                title="Outbid on 90 OVR Tom Brady"
                message="1,000 Coins returned to your balance."
              />
            </div>
          </div>
          <div className="rounded-md border border-border bg-surface p-4">
            <h2 className="font-display text-lg font-bold uppercase text-text">
              Playbook Diagram &amp; Full Flippable Card
            </h2>
            <div className="mt-3 flex items-center gap-4">
              <PlayerCard
                player={AUCTION_CARDS[0].player}
                variant="full"
                flippable
              />
              <PlayDiagramCard
                name="PA Crossers"
                formation="Singleback Ace"
                category="pa"
                selected
                countered
              />
            </div>
          </div>
        </div>
      )}

      {/* Auction Search Modal Preview */}
      <ModalDialog
        open={modalOpen}
        onOpenChange={setModalOpen}
        title="Auction Search"
        description="Filter active market listings by player, rating, team, and position."
        footer={
          <>
            <Button variant="secondary" onClick={() => setModalOpen(false)}>
              Reset
            </Button>
            <Button variant="primary" onClick={() => setModalOpen(false)}>
              Search
            </Button>
          </>
        }
      >
        <div className="grid grid-cols-2 gap-3">
          <Input label="Player Name" placeholder="e.g. Brady" />
          <Input label="OVR Rating" placeholder="90 - 99" />
          <Select label="Position">
            <option>All Positions</option>
            <option>QB</option>
            <option>HB</option>
            <option>WR</option>
          </Select>
          <Select label="Tier">
            <option>All Tiers</option>
            <option>Elite</option>
            <option>Gold</option>
          </Select>
        </div>
      </ModalDialog>
    </div>
  );
}
