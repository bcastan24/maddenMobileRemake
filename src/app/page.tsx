import Link from "next/link";
import { ArrowRight, Palette } from "lucide-react";

export default function HomePage() {
  return (
    <main className="mx-auto flex min-h-screen max-w-3xl flex-col items-center justify-center gap-6 px-6 text-center">
      <div className="inline-flex items-center gap-2 rounded-pill border border-border bg-surface px-4 py-1.5 text-xs font-semibold uppercase tracking-wider text-accent-text">
        <Palette className="h-4 w-4" aria-hidden="true" />
        Design System Ready
      </div>
      <h1 className="font-display text-display uppercase tracking-tight text-text">
        Gridiron Classic Mobile
      </h1>
      <p className="max-w-lg text-base text-text-muted">
        Clean-room tokens, accessible primitives, and football UI components
        are staged for review before screen assembly.
      </p>
      <Link
        href="/design"
        className="inline-flex min-h-[44px] items-center gap-2 rounded-md bg-accent px-5 py-2.5 text-sm font-semibold text-on-accent transition duration-fast ease-standard hover:opacity-90"
      >
        Open Design System Showcase
        <ArrowRight className="h-4 w-4" aria-hidden="true" />
      </Link>
    </main>
  );
}
