import * as React from "react";
import { AlertCircle, CheckCircle2, Info, AlertTriangle, X } from "lucide-react";

export type ToastVariant = "info" | "success" | "warning" | "danger";

export interface ToastBannerProps {
  variant?: ToastVariant;
  title: string;
  message?: string;
  onDismiss?: () => void;
}

const VARIANT_STYLES: Record<
  ToastVariant,
  { border: string; iconColor: string; Icon: React.ComponentType<{ className?: string }> }
> = {
  info: { border: "border-l-accent-text", iconColor: "text-accent-text", Icon: Info },
  success: { border: "border-l-success-text", iconColor: "text-success-text", Icon: CheckCircle2 },
  warning: { border: "border-l-warning-text", iconColor: "text-warning-text", Icon: AlertTriangle },
  danger: { border: "border-l-danger-text", iconColor: "text-danger-text", Icon: AlertCircle },
};

export function ToastBanner({
  variant = "info",
  title,
  message,
  onDismiss,
}: ToastBannerProps) {
  const { border, iconColor, Icon } = VARIANT_STYLES[variant];
  const liveMode = variant === "danger" || variant === "warning" ? "assertive" : "polite";

  return (
    <div
      role="status"
      aria-live={liveMode}
      className={`flex max-w-md items-start gap-3 rounded-md border border-border border-l-4 ${border} bg-surface-raised p-3.5 text-text shadow-pop`}
    >
      <Icon className={`mt-0.5 h-5 w-5 shrink-0 ${iconColor}`} aria-hidden="true" />
      <div className="min-w-0 flex-1">
        <p className="text-sm font-semibold text-text">{title}</p>
        {message && <p className="mt-0.5 text-xs text-text-muted">{message}</p>}
      </div>
      {onDismiss && (
        <button
          type="button"
          onClick={onDismiss}
          aria-label="Dismiss notification"
          className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-sm text-text-muted hover:bg-surface hover:text-text"
        >
          <X className="h-4 w-4" aria-hidden="true" />
        </button>
      )}
    </div>
  );
}
