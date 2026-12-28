import type { Config } from "tailwindcss";

const config: Config = {
  content: [
    "./src/pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/components/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        bg: "var(--color-bg)",
        surface: "var(--color-surface)",
        "surface-raised": "var(--color-surface-raised)",
        border: "var(--color-border)",
        "border-input": "var(--color-border-input)",
        text: "var(--color-text)",
        "text-muted": "var(--color-text-muted)",
        accent: "var(--color-accent)",
        "on-accent": "var(--color-on-accent)",
        "accent-text": "var(--color-accent-text)",
        danger: "var(--color-danger)",
        "on-danger": "var(--color-on-danger)",
        "danger-text": "var(--color-danger-text)",
        success: "var(--color-success)",
        "on-success": "var(--color-on-success)",
        "success-text": "var(--color-success-text)",
        warning: "var(--color-warning)",
        "on-warning": "var(--color-on-warning)",
        "warning-text": "var(--color-warning-text)",
        turf: "var(--color-turf)",
        "on-turf": "var(--color-on-turf)",
        "tier-bronze": "var(--color-tier-bronze)",
        "on-tier-bronze": "var(--color-on-tier-bronze)",
        "tier-silver": "var(--color-tier-silver)",
        "on-tier-silver": "var(--color-on-tier-silver)",
        "tier-gold": "var(--color-tier-gold)",
        "on-tier-gold": "var(--color-on-tier-gold)",
        "tier-elite": "var(--color-tier-elite)",
        "on-tier-elite": "var(--color-on-tier-elite)",
        "tier-master": "var(--color-tier-master)",
        "on-tier-master": "var(--color-on-tier-master)",
      },
      fontFamily: {
        sans: ["var(--font-sans)"],
        display: ["var(--font-display)"],
        mono: ["var(--font-mono)"],
      },
      fontSize: {
        xs: ["var(--text-xs)", { lineHeight: "var(--leading-xs)" }],
        sm: ["var(--text-sm)", { lineHeight: "var(--leading-sm)" }],
        base: ["var(--text-base)", { lineHeight: "var(--leading-base)" }],
        lg: ["var(--text-lg)", { lineHeight: "var(--leading-lg)" }],
        xl: ["var(--text-xl)", { lineHeight: "var(--leading-xl)" }],
        display: ["var(--text-display)", { lineHeight: "var(--leading-display)" }],
      },
      borderRadius: {
        sm: "var(--radius-sm)",
        md: "var(--radius-md)",
        lg: "var(--radius-lg)",
        pill: "var(--radius-pill)",
      },
      boxShadow: {
        card: "var(--shadow-card)",
        pop: "var(--shadow-pop)",
        "glow-elite": "var(--shadow-glow-elite)",
        "glow-master": "var(--shadow-glow-master)",
      },
      transitionDuration: {
        fast: "var(--motion-fast)",
        base: "var(--motion-base)",
        flip: "var(--motion-flip)",
      },
      transitionTimingFunction: {
        standard: "var(--ease-standard)",
      },
    },
  },
  plugins: [],
};

export default config;
