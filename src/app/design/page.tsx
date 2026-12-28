"use client";

import * as React from "react";
import {
  ArrowLeft,
  Banknote,
  Check,
  ChevronsLeft,
  ChevronsRight,
  Coins,
  Flame,
  HelpCircle,
  Info,
  Mail,
  Menu,
  MoreVertical,
  Pause,
  RefreshCw,
  Trash2,
  Trophy,
  X,
} from "lucide-react";
import { PlayerCard, type PlayerCardData } from "@/components/domain/PlayerCard";
import { Button } from "@/components/ui/Button";

type PreviewTab =
  | "splash"
  | "team"
  | "lineup"
  | "store"
  | "playcall"
  | "gameplay"
  | "kicking"
  | "h2h";

const DEFENSE_TOP_ROW: PlayerCardData[] = [
  { id: "cb1", firstName: "Jimmy", lastName: "Smith", name: "Jimmy Smith", position: "CB", teamAbbr: "BAL", jerseyNumber: 22, program: "Base Gold", tier: "gold", baseOvr: 83 },
  { id: "fs", firstName: "Nate", lastName: "Allen", name: "Nate Allen", position: "S", teamAbbr: "OAK", jerseyNumber: 20, program: "Base Gold", tier: "gold", baseOvr: 83 },
  { id: "olb1", firstName: "Elvis", lastName: "Dumervil", name: "Elvis Dumervil", position: "LB", teamAbbr: "BAL", jerseyNumber: 58, program: "Base Gold", tier: "gold", baseOvr: 83 },
  { id: "mlb1", firstName: "Kiko", lastName: "Alonso", name: "Kiko Alonso", position: "MLB", teamAbbr: "PHI", jerseyNumber: 50, program: "Base Gold", tier: "gold", baseOvr: 82 },
  { id: "mlb2", firstName: "Connor", lastName: "Barwin", name: "Connor Barwin", position: "LB", teamAbbr: "PHI", jerseyNumber: 98, program: "Base Gold", tier: "gold", baseOvr: 82 },
  { id: "olb2", firstName: "Pernell", lastName: "McPhee", name: "Pernell McPhee", position: "LB", teamAbbr: "CHI", jerseyNumber: 92, program: "Base Gold", tier: "gold", baseOvr: 83 },
  { id: "ss", firstName: "Darian", lastName: "Stewart", name: "Darian Stewart", position: "S", teamAbbr: "DEN", jerseyNumber: 26, program: "Base Gold", tier: "gold", baseOvr: 82 },
  { id: "cb2", firstName: "Brent", lastName: "Grimes", name: "Brent Grimes", position: "CB", teamAbbr: "MIA", jerseyNumber: 21, program: "Base Gold", tier: "gold", baseOvr: 83 },
];

const DEFENSE_BOTTOM_ROW: { badge?: string; player: PlayerCardData }[] = [
  { badge: "NICKEL", player: { id: "nickel", firstName: "Rashean", lastName: "Mathis", name: "Rashean Mathis", position: "CB", teamAbbr: "DET", jerseyNumber: 31, program: "Base Gold", tier: "gold", baseOvr: 82 } },
  { player: { id: "de1", firstName: "Frostee", lastName: "Rucker", name: "Frostee Rucker", position: "DE", teamAbbr: "ARI", jerseyNumber: 98, program: "Base Elite", tier: "elite", baseOvr: 86, stats: { SPD: 79, STR: 89, PWM: 91, BSH: 90, TAK: 88, AWR: 85 } } },
  { badge: "4 - 3", player: { id: "dt1", firstName: "Dan", lastName: "Williams", name: "Dan Williams", position: "DT", teamAbbr: "OAK", jerseyNumber: 92, program: "Base Gold", tier: "gold", baseOvr: 84 } },
  { player: { id: "dt2", firstName: "Terrance", lastName: "Knighton", name: "Terrance Knighton", position: "DT", teamAbbr: "WAS", jerseyNumber: 98, program: "Base Gold", tier: "gold", baseOvr: 83 } },
  { player: { id: "de2", firstName: "Mike", lastName: "Daniels", name: "Mike Daniels", position: "DE", teamAbbr: "GB", jerseyNumber: 76, program: "Base Gold", tier: "gold", baseOvr: 83 } },
  { badge: "DIME", player: { id: "dime", firstName: "Darius", lastName: "Slay", name: "Darius Slay", position: "CB", teamAbbr: "DET", jerseyNumber: 23, program: "Base Gold", tier: "gold", baseOvr: 82 } },
];

const TEAM_PICK_CARDS = [
  { city: "CHICAGO", name: "BEARS", abbr: "CHI", color: "#0B162A", accent: "#C83803" },
  { city: "CINCINNATI", name: "BENGALS", abbr: "CIN", color: "#FB4F14", accent: "#101820" },
  { city: "BUFFALO", name: "BILLS", abbr: "BUF", color: "#00338D", accent: "#C60C30" },
  { city: "DENVER", name: "BRONCOS", abbr: "DEN", color: "#002244", accent: "#FB4F14" },
];

const PLAYCALL_CARDS = [
  { name: "HAIL MARY", tag: "PASS", suggested: false },
  { name: "SEAM 678", tag: "PASS", suggested: true },
  { name: "TE CORNER", tag: "PASS", suggested: false },
  { name: "HB ANGLE", tag: "PASS", suggested: false },
  { name: "DOUBLE HITCH", tag: "PASS", suggested: false },
  { name: "SLOT IN DRAG", tag: "PASS", suggested: false },
];

export default function DesignSystemPage() {
  const [tab, setTab] = React.useState<PreviewTab>("lineup");
  const [loginModal, setLoginModal] = React.useState(true);

  return (
    <div className="min-h-screen bg-bg px-4 py-6 text-text">
      <div className="mx-auto mb-5 flex max-w-[920px] flex-wrap items-center justify-between gap-3">
        <div>
          <p className="font-mono text-[11px] font-bold uppercase tracking-widest text-accent-text">
            27-Frame MM16 Design Check · Landscape iPhone (844×390)
          </p>
          <h1 className="font-display text-2xl font-extrabold uppercase tracking-tight text-text">
            Gridiron Classic iOS UI &amp; Card Artwork
          </h1>
        </div>
        <div className="flex flex-wrap gap-1.5">
          {(
            [
              ["splash", "S01 Splash/Login"],
              ["team", "S02 Pick Team"],
              ["lineup", "S07 Lineup + Pictures"],
              ["store", "S11 Store"],
              ["playcall", "S21 Playcall"],
              ["gameplay", "S22 3D Passing"],
              ["kicking", "S22 Kick Wedge"],
              ["h2h", "S16 H2H Map"],
            ] as [PreviewTab, string][]
          ).map(([id, label]) => (
            <button
              key={id}
              type="button"
              onClick={() => setTab(id)}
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

      {/* Landscape iPhone 844x390 */}
      <div className="mx-auto w-full max-w-[868px] rounded-[28px] border-[6px] border-border bg-bg p-2 shadow-pop">
        <div className="relative h-[390px] w-full overflow-hidden rounded-[20px] border border-border/80 bg-bg">
          {/* S01 / S01b STARTING SPLASH + LOGIN MODAL */}
          {tab === "splash" && (
            <div className="relative flex h-full w-full items-center justify-between bg-gradient-to-br from-[#335c81] via-[#1b3652] to-bg p-6">
              <div className="flex flex-col items-start gap-3">
                <div className="rounded-sm border border-border bg-bg/75 px-3 py-1.5 text-[10px]">
                  <span className="block font-bold uppercase text-accent-text">
                    USE MULTIPLE DEVICES
                  </span>
                  <span className="text-text">Play across devices · Get 250 FREE Coins</span>
                </div>
                <div className="mt-4">
                  <p className="font-display text-4xl font-extrabold italic tracking-tight text-text">
                    GRIDIRON
                  </p>
                  <p className="font-display text-2xl font-extrabold italic text-danger-text">
                    MOBILE 16
                  </p>
                </div>
                <Button variant="secondary" onClick={() => setLoginModal(true)}>
                  TAP TO PLAY
                </Button>
              </div>

              {/* Right Hero Player Cutout */}
              <div className="mr-6 flex flex-col items-center">
                <PlayerCard
                  player={{
                    id: "obj",
                    firstName: "Odell",
                    lastName: "Beckham Jr.",
                    name: "Odell Beckham Jr.",
                    position: "WR",
                    teamAbbr: "NYG",
                    jerseyNumber: 13,
                    program: "Mobile Master",
                    tier: "master",
                    baseOvr: 99,
                  }}
                  variant="full"
                  flippable
                />
              </div>

              {loginModal && (
                <div className="absolute inset-0 flex items-center justify-center bg-bg/65">
                  <div className="w-[440px] border-4 border-modal-chrome bg-bg shadow-pop">
                    <div className="flex items-center justify-between bg-modal-chrome px-4 py-2 text-on-modal-chrome">
                      <span className="font-display text-lg font-extrabold uppercase">
                        SELECT AN ACCOUNT
                      </span>
                      <button
                        type="button"
                        onClick={() => setLoginModal(false)}
                        aria-label="Close"
                        className="flex h-7 w-7 items-center justify-center border border-border-input bg-text text-danger"
                      >
                        <X className="h-4 w-4" />
                      </button>
                    </div>
                    <div className="p-4 text-center">
                      <p className="font-display text-base font-bold uppercase text-text">
                        LOG IN TO CONTINUE
                      </p>
                      <p className="mt-1 text-xs text-text-muted">
                        Play locally as Guest or link your profile ID.
                      </p>
                      <div className="mt-4 grid grid-cols-2 gap-3">
                        <button
                          type="button"
                          onClick={() => setLoginModal(false)}
                          className="border border-border-input bg-modal-chrome py-2.5 font-display text-xs font-extrabold uppercase text-on-modal-chrome"
                        >
                          CREATE GUEST ACCOUNT
                        </button>
                        <button
                          type="button"
                          onClick={() => setLoginModal(false)}
                          className="relative border border-border-input bg-modal-chrome py-2.5 font-display text-xs font-extrabold uppercase text-on-modal-chrome"
                        >
                          LINK PROFILE ID
                          <span className="absolute inset-x-0 bottom-0 h-[3px] bg-accent-text" />
                        </button>
                      </div>
                    </div>
                  </div>
                </div>
              )}
            </div>
          )}

          {/* S02 SELECT YOUR TEAM (4-column horizontal cards) */}
          {tab === "team" && (
            <div className="mm-stadium-turf flex h-full flex-col">
              <div className="mm-gunmetal-bar flex h-[44px] items-center gap-3 px-6">
                <span className="rounded-sm bg-accent px-1.5 py-0.5 font-mono text-[10px] font-bold text-on-accent">
                  NFL
                </span>
                <span className="font-display text-lg font-extrabold uppercase text-text">
                  SELECT YOUR TEAM
                </span>
              </div>
              <div className="grid flex-1 grid-cols-4 gap-3 px-6 py-4">
                {TEAM_PICK_CARDS.map((t) => (
                  <div
                    key={t.abbr}
                    className="flex flex-col overflow-hidden rounded-sm border border-border-input bg-bg shadow-card"
                  >
                    <div
                      className="flex flex-1 items-center justify-center"
                      style={{ backgroundColor: t.color }}
                    >
                      <div
                        className="flex h-20 w-20 items-center justify-center rounded-pill border-4 font-display text-2xl font-extrabold text-text shadow-card"
                        style={{ borderColor: t.accent }}
                      >
                        {t.abbr}
                      </div>
                    </div>
                    <div className="bg-bg px-3 py-2 leading-tight">
                      <span className="block font-display text-[10px] font-bold uppercase text-text-muted">
                        {t.city}
                      </span>
                      <span className="font-display text-base font-extrabold uppercase text-text">
                        {t.name}
                      </span>
                    </div>
                    <div className="bg-bg px-2.5 pb-2.5">
                      <button
                        type="button"
                        className="w-full border border-border-input bg-surface py-1.5 font-display text-xs font-extrabold uppercase text-text hover:border-accent-text"
                      >
                        SELECT
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* S07 MANAGE LINEUP (with Uniformed Player Cutouts + Jersey #) */}
          {tab === "lineup" && (
            <div className="mm-stadium-turf flex h-full flex-col">
              <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between border-b-2 border-accent-text px-6">
                <div className="flex items-center gap-3">
                  <ArrowLeft className="h-4 w-4 text-text" />
                  <span className="font-display text-lg font-extrabold uppercase text-text">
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

              <div className="flex h-[34px] items-center justify-between border-b border-border bg-surface px-6">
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

              <div className="flex flex-1 flex-col justify-evenly px-6 py-2">
                <div className="flex items-end justify-center gap-2">
                  {DEFENSE_TOP_ROW.map((p, idx) => (
                    <div key={p.id} className="flex flex-col items-center">
                      {idx === 3 && (
                        <span className="mb-1 rounded-sm border border-border bg-bg/90 px-2 py-0.5 font-mono text-[9px] font-bold text-text">
                          3 - 4
                        </span>
                      )}
                      <PlayerCard player={p} variant="slot" flippable />
                    </div>
                  ))}
                </div>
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

          {/* S11 STORE (Ribbon sashes, [i] button, dual Cash/Coins buttons) */}
          {tab === "store" && (
            <div className="mm-stadium-turf flex h-full flex-col">
              <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between px-6">
                <div className="flex items-center gap-3">
                  <ArrowLeft className="h-4 w-4 text-text" />
                  <span className="font-display text-lg font-extrabold uppercase text-text">
                    STORE
                  </span>
                </div>
                <div className="flex items-center gap-4 text-xs font-mono">
                  <span className="text-warning-text">COINS 289,378</span>
                  <span className="text-success-text">CASH 91</span>
                </div>
              </div>
              <div className="flex h-[32px] items-center justify-between border-b border-border bg-surface px-6">
                <div className="flex items-center gap-6 font-display text-xs font-bold uppercase">
                  <span className="text-accent-text">■ Featured</span>
                  <span className="text-text-muted">▪ Player Packs</span>
                  <span className="text-text-muted">▪ Bundles</span>
                </div>
                <span className="border border-border px-2.5 py-0.5 font-display text-[10px] font-bold uppercase text-text">
                  SEND A GIFT
                </span>
              </div>
              <div className="grid flex-1 grid-cols-3 gap-4 px-8 py-3">
                {[
                  { ribbon: "NEW", ribbonCls: "bg-warning text-on-warning", title: "ALL-ERA LEGENDS", limit: "0/4", desc: "Guaranteed Elite across 2025-26, 2015-16 & Legends.", cash: "500", coins: "50,000" },
                  { ribbon: "NEW", ribbonCls: "bg-warning text-on-warning", title: "ULTIMATE FREEZE", limit: "0/2", desc: "Winter Stars + Frozen Collectibles toward 99 Bo.", cash: "550", coins: "50,000" },
                  { ribbon: "#1 ITEM", ribbonCls: "bg-accent text-on-accent", title: "PRO PACK", limit: "", desc: "1 Gold or Better + 2 Silver + 2 Bronze + Trophy.", cash: "150", coins: "7,500" },
                ].map((pack) => (
                  <div
                    key={pack.title}
                    className="relative flex flex-col justify-between overflow-hidden rounded-sm border border-border bg-bg/95 p-3"
                  >
                    <span className={`absolute -left-6 top-2 -rotate-45 px-7 py-0.5 font-display text-[9px] font-extrabold ${pack.ribbonCls}`}>
                      {pack.ribbon}
                    </span>
                    <span className="absolute right-2 top-2 flex h-5 w-5 items-center justify-center bg-modal-chrome text-on-modal-chrome">
                      <Info className="h-3 w-3" />
                    </span>
                    <div className="mt-4 flex h-24 items-center justify-center rounded-sm border border-border bg-gradient-to-br from-surface-raised to-bg">
                      <span className="font-display text-lg font-extrabold uppercase text-warning-text">
                        {pack.title}
                      </span>
                    </div>
                    <div>
                      <div className="flex justify-between font-display text-xs font-extrabold uppercase text-text">
                        <span>{pack.title}</span>
                        <span className="text-text-muted">{pack.limit}</span>
                      </div>
                      <p className="mt-1 line-clamp-2 text-[10px] text-text-muted">{pack.desc}</p>
                    </div>
                    <div className="grid grid-cols-2 gap-2">
                      <button
                        type="button"
                        className="relative border border-border bg-surface-raised py-1.5 font-mono text-[11px] font-bold text-danger-text"
                      >
                        $ {pack.cash}
                        <span className="absolute inset-x-0 bottom-0 h-[2px] bg-success-text" />
                      </button>
                      <button
                        type="button"
                        className="relative border border-border bg-surface-raised py-1.5 font-mono text-[11px] font-bold text-text"
                      >
                        C {pack.coins}
                        <span className="absolute inset-x-0 bottom-0 h-[2px] bg-warning" />
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* S21 PLAYCALL MODAL (Silver Header/Footer + 2x3 Black Cards + Yardage Ruler) */}
          {tab === "playcall" && (
            <div className="flex h-full flex-col bg-turf/60 p-4">
              <div className="mx-auto flex h-full w-full max-w-[680px] flex-col border-4 border-modal-chrome bg-bg shadow-pop">
                <div className="flex items-center justify-between bg-modal-chrome px-3 py-1.5 text-on-modal-chrome">
                  <div className="flex items-center gap-2">
                    <span className="border border-border-input bg-text px-2 py-0.5 font-mono text-xs font-bold">
                      &laquo;
                    </span>
                    <span className="font-display text-lg font-extrabold uppercase">
                      LONG PASS
                    </span>
                  </div>
                  <div className="flex items-center gap-2">
                    <div className="flex items-center gap-2 border border-border-input bg-text px-2 py-0.5 font-display text-xs font-bold">
                      <span>FLIP</span>
                      <span className="h-4 w-4 bg-bg" />
                    </div>
                    <HelpCircle className="h-5 w-5" />
                  </div>
                </div>
                <div className="grid flex-1 grid-cols-3 gap-2 p-2.5">
                  {PLAYCALL_CARDS.map((pl) => (
                    <div
                      key={pl.name}
                      className="relative flex flex-col justify-between overflow-hidden border border-border bg-bg"
                    >
                      {pl.suggested && (
                        <span className="absolute -left-5 top-1.5 -rotate-45 bg-warning px-5 py-0.5 font-display text-[8px] font-extrabold text-on-warning">
                          SUGGESTED
                        </span>
                      )}
                      <svg viewBox="0 0 120 60" className="h-16 w-full" aria-hidden="true">
                        <path d="M22 48 L22 14" stroke="#facc15" strokeWidth="2" fill="none" />
                        <path d="M60 48 L84 18 L96 10" stroke="#ef4444" strokeWidth="2" fill="none" />
                        <path d="M60 52 Q78 44 88 28" stroke="#38bdf8" strokeWidth="1.5" fill="none" />
                        <rect x="44" y="42" width="32" height="3" fill="#f8fafc" />
                      </svg>
                      <div className="flex items-center justify-between bg-surface px-2 py-1">
                        <span className="font-display text-[11px] font-extrabold text-text">
                          {pl.name}
                        </span>
                        <span className="font-display text-[10px] font-bold text-accent-text">
                          {pl.tag}
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
                <div className="flex items-center justify-between bg-modal-chrome px-3 py-1 text-on-modal-chrome">
                  <span className="font-display text-xs font-extrabold">1st &amp; 10</span>
                  <div className="flex items-center gap-4 font-mono text-[10px] font-bold">
                    <span>10</span>
                    <span>20</span>
                    <span className="border-x-2 border-warning px-2">30</span>
                    <span className="text-accent">40 ◀</span>
                  </div>
                  <span className="font-display text-[10px] font-bold">
                    ★ 3 WR · 1 TE · 1 RB
                  </span>
                </div>
              </div>
            </div>
          )}

          {/* S22 3D PASSING GAMEPLAY (Turf Stripes, Hash Marks, Y/X/B/A/LB, Throw Away, Skill Move) */}
          {tab === "gameplay" && (
            <div className="relative flex h-full flex-col justify-between overflow-hidden bg-gradient-to-b from-[#0b0d10] via-[#1c592d] to-[#134621] p-3">
              {/* Top Broadcast Scorebug */}
              <div className="relative z-10 flex items-center justify-between gap-2">
                <div className="mm-gunmetal-bar flex flex-1 items-center justify-between border border-border px-3 py-1">
                  <span className="font-display text-xs font-extrabold text-danger-text">
                    GRIDIRON
                  </span>
                  <div className="flex items-center gap-4 font-mono text-xs font-bold">
                    <span>SEA 0 <span className="text-warning-text">▮▮▮</span></span>
                    <span>NE 24 <span className="text-warning-text">▮▮▮</span></span>
                  </div>
                  <span className="font-mono text-xs text-text">3RD · 00:55</span>
                </div>
                <div className="flex h-8 w-8 items-center justify-center bg-modal-chrome text-on-modal-chrome">
                  <Pause className="h-4 w-4" />
                </div>
              </div>

              {/* Blue LOS & Orange 1st Down Line */}
              <div className="pointer-events-none absolute inset-x-0 top-[46%] h-1 bg-warning" />
              <div className="pointer-events-none absolute inset-x-0 top-[62%] h-1 bg-accent" />

              {/* 5 Colored Receiver Badges */}
              <div className="relative z-10 flex items-center justify-around px-10">
                {[
                  ["Y", "Hester", "border-warning-text text-warning-text"],
                  ["X", "Ginn Jr.", "border-accent-text text-accent-text"],
                  ["B", "Tomlinson", "border-danger-text text-danger-text"],
                  ["A", "Gronkowski", "border-success-text text-success-text"],
                  ["LB", "Holmes", "border-[#FB923C] text-[#FB923C]"],
                ].map(([btn, name, cls]) => (
                  <div key={btn} className="flex flex-col items-center gap-1">
                    <span
                      className={`flex h-10 w-10 items-center justify-center rounded-pill border-2 bg-bg/70 font-display text-sm font-extrabold ${cls}`}
                    >
                      {btn}
                    </span>
                    <span className="bg-bg/60 px-1 font-display text-[10px] font-bold text-text">
                      {name}
                    </span>
                  </div>
                ))}
              </div>

              {/* Bottom Controls */}
              <div className="relative z-10 flex items-end justify-between px-4">
                <div className="flex h-20 w-20 items-center justify-center rounded-pill border-2 border-text/40 bg-bg/45">
                  <div className="h-9 w-9 rounded-pill bg-bg/85 ring-2 ring-text/50" />
                </div>
                <div className="flex items-end gap-3">
                  <div className="flex h-14 w-14 items-center justify-center rounded-pill border-2 border-modal-chrome bg-bg/70 font-display text-xs font-extrabold text-text">
                    SKILL
                  </div>
                  <div className="mb-6 flex h-11 w-11 items-center justify-center rounded-pill border-2 border-modal-chrome bg-bg/70 text-text">
                    <Trash2 className="h-4 w-4" />
                  </div>
                </div>
              </div>
            </div>
          )}

          {/* S22 FAN-WEDGE KICKING METER */}
          {tab === "kicking" && (
            <div className="relative flex h-full flex-col justify-between bg-gradient-to-b from-[#0b0d10] via-[#1b572b] to-[#134621] p-4">
              <div className="mm-gunmetal-bar flex h-8 items-center justify-between border border-border px-3 font-mono text-xs">
                <span className="text-text">MIA 0 · NE 14</span>
                <span className="text-warning-text">4TH · 00:24</span>
              </div>
              <div className="flex items-center justify-between px-8">
                <div className="flex flex-col items-center text-text">
                  <ChevronsLeft className="h-10 w-10" />
                  <span className="font-display text-xs font-extrabold">DRAG TO AIM</span>
                </div>
                <svg viewBox="0 0 220 130" className="h-44 w-72" aria-label="Fan-wedge swipe kicking meter">
                  <path d="M110 124 L25 36 A122 122 0 0 1 195 36 Z" fill="rgba(22,163,74,0.65)" stroke="#e2e8f0" strokeWidth="3" />
                  <line x1="110" y1="124" x2="96" y2="16" stroke="#ffffff" strokeWidth="4" />
                  <ellipse cx="94" cy="14" rx="7" ry="11" fill="#e2e8f0" stroke="#0b0d10" strokeWidth="1.5" />
                </svg>
                <div className="flex flex-col items-center text-text">
                  <ChevronsRight className="h-10 w-10" />
                  <span className="font-display text-xs font-extrabold">DRAG TO AIM</span>
                </div>
              </div>
              <div />
            </div>
          )}

          {/* S16 H2H MAP (Crimson-edged map + 4-button rail) */}
          {tab === "h2h" && (
            <div className="mm-carbon-bg relative flex h-full flex-col">
              <div className="mm-gunmetal-bar flex h-[44px] items-center justify-between border-b-2 border-danger px-6">
                <div className="flex items-center gap-3">
                  <Menu className="h-4 w-4 text-text" />
                  <span className="font-display text-lg font-extrabold uppercase text-text">
                    HEAD TO HEAD
                  </span>
                </div>
                <div className="flex items-center gap-4 text-xs font-mono">
                  <span className="text-warning-text">COINS 3,524,230</span>
                  <span className="text-success-text">CASH 291</span>
                  <Mail className="h-4 w-4 text-text" />
                  <Trophy className="h-4 w-4 text-text" />
                  <MoreVertical className="h-4 w-4 text-text" />
                </div>
              </div>
              <div className="relative flex-1 p-4">
                <svg viewBox="0 0 800 320" className="h-full w-full" aria-hidden="true">
                  <path
                    d="M70,70 L185,55 L320,62 L495,58 L625,75 L715,52 L735,92 L675,148 L642,218 L662,272 L635,280 L608,225 L510,226 L445,258 L398,292 L352,248 L242,226 L120,208 L65,142 Z"
                    fill="#0a0b0d"
                    stroke="#dc2626"
                    strokeWidth="3.5"
                  />
                </svg>
                <div className="absolute right-4 top-3 flex flex-col gap-1.5">
                  {["STRATEGY", "RIVALS (8)", "FRIENDS", "LEADERS"].map((btn) => (
                    <span
                      key={btn}
                      className="border border-border-input bg-surface-raised px-3 py-1.5 text-center font-display text-[11px] font-bold text-text"
                    >
                      {btn}
                    </span>
                  ))}
                </div>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
