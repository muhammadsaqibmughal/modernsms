"use client";

import { LogOut } from "lucide-react";
import { Button } from "@/components/ui/button";
import { useLogout } from "@/hooks/use-auth";
import type { SchoolUser } from "@/types/auth";
import { Brand } from "./brand";

/** Top bar with the brand, who is signed in and a Sign out button. No menus. */
export function TopBar({ user }: { user: SchoolUser }) {
  const logout = useLogout();
  return (
    <header className="border-b bg-background">
      <div className="mx-auto flex h-14 max-w-6xl items-center justify-between gap-4 px-4">
        <Brand />
        <div className="flex items-center gap-3">
          <span className="hidden text-sm text-muted-foreground sm:inline">{user.name}</span>
          <Button variant="outline" size="sm" onClick={() => logout.mutate()} disabled={logout.isPending}>
            <LogOut /> Sign out
          </Button>
        </div>
      </div>
    </header>
  );
}
