"use client";

import * as React from "react";
import * as Dialog from "@radix-ui/react-dialog";
import { X, Trophy } from "lucide-react";

export type ModalVariant = "info" | "confirm" | "celebration";
export type ModalSize = "sm" | "md" | "lg";

export interface ModalDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  title: string;
  description?: string;
  variant?: ModalVariant;
  size?: ModalSize;
  children: React.ReactNode;
  footer?: React.ReactNode;
}

const SIZE_CLASSES: Record<ModalSize, string> = {
  sm: "max-w-sm",
  md: "max-w-lg",
  lg: "max-w-2xl",
};

export function ModalDialog({
  open,
  onOpenChange,
  title,
  description,
  variant = "info",
  size = "md",
  children,
  footer,
}: ModalDialogProps) {
  return (
    <Dialog.Root open={open} onOpenChange={onOpenChange}>
      <Dialog.Portal>
        <Dialog.Overlay className="fixed inset-0 z-50 bg-bg/80 backdrop-blur-sm" />
        <Dialog.Content
          className={`fixed left-1/2 top-1/2 z-50 w-[calc(100%-2rem)] -translate-x-1/2 -translate-y-1/2 rounded-lg border bg-surface-raised p-6 text-text shadow-pop ${
            variant === "celebration" ? "border-tier-gold" : "border-border"
          } ${SIZE_CLASSES[size]}`}
        >
          <div className="flex items-start justify-between gap-4">
            <div className="flex items-center gap-2.5">
              {variant === "celebration" && (
                <span className="inline-flex h-9 w-9 items-center justify-center rounded-md bg-tier-gold text-on-tier-gold">
                  <Trophy className="h-5 w-5" aria-hidden="true" />
                </span>
              )}
              <div>
                <Dialog.Title className="font-display text-xl uppercase tracking-tight text-text">
                  {title}
                </Dialog.Title>
                {description && (
                  <Dialog.Description className="mt-1 text-sm text-text-muted">
                    {description}
                  </Dialog.Description>
                )}
              </div>
            </div>
            <Dialog.Close
              aria-label="Close modal"
              className="inline-flex h-10 w-10 items-center justify-center rounded-md text-text-muted hover:bg-surface hover:text-text"
            >
              <X className="h-5 w-5" aria-hidden="true" />
            </Dialog.Close>
          </div>
          <div className="mt-4">{children}</div>
          {footer && (
            <div className="mt-6 flex flex-wrap items-center justify-end gap-3 border-t border-border pt-4">
              {footer}
            </div>
          )}
        </Dialog.Content>
      </Dialog.Portal>
    </Dialog.Root>
  );
}
