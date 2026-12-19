"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { SCHOOL_ACTIONS } from "@/config/school-actions";
import { useChangeSchoolStatus } from "@/hooks/use-schools";
import type { AdminSchool, SchoolAction } from "@/types/school";

export interface PendingAction {
  school: AdminSchool;
  action: SchoolAction;
}

/** Confirms an approve / reject / activate / deactivate; asks for a reason where one is required. */
export function SchoolActionDialog({ value, onClose }: { value: PendingAction | null; onClose: () => void }) {
  if (!value) return null;
  // keyed so the reason field resets for every new action
  return <ActionDialogContent key={`${value.school.id}:${value.action}`} value={value} onClose={onClose} />;
}

function ActionDialogContent({ value, onClose }: { value: PendingAction; onClose: () => void }) {
  const [reason, setReason] = useState("");
  const [reasonError, setReasonError] = useState("");
  const change = useChangeSchoolStatus(value.school.name);
  const config = SCHOOL_ACTIONS[value.action];

  function confirm() {
    if (config.needsReason && !reason.trim()) {
      setReasonError("A reason is required.");
      return;
    }
    change.mutate(
      { id: value.school.id, action: value.action, reason: reason.trim() || undefined },
      { onSuccess: onClose },
    );
  }

  return (
    <Dialog open onOpenChange={(open) => !open && onClose()}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{config.title}</DialogTitle>
          <DialogDescription>
            {value.school.name} ({value.school.schoolId}). {config.effect}
          </DialogDescription>
        </DialogHeader>
        {config.needsReason && (
          <div className="grid gap-1.5">
            <Label htmlFor="reason">Reason</Label>
            <Textarea
              id="reason"
              value={reason}
              maxLength={500}
              aria-invalid={!!reasonError}
              onChange={(e) => setReason(e.target.value)}
            />
            {reasonError && <p className="text-xs text-destructive">{reasonError}</p>}
          </div>
        )}
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>
            Cancel
          </Button>
          <Button variant={config.destructive ? "destructive" : "default"} disabled={change.isPending} onClick={confirm}>
            {change.isPending ? "Saving..." : config.button}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
