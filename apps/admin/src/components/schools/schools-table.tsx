"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { OnboardingBar } from "@/components/common/onboarding-progress";
import { EmptyState, ErrorState, InlineLoader } from "@/components/common/states";
import { StatusBadge } from "@/components/common/status-badge";
import { ACTIONS_FOR_STATUS, SCHOOL_ACTIONS, SCHOOL_FILTERS } from "@/config/school-actions";
import { useDebouncedValue } from "@/hooks/use-debounced-value";
import { useSchools } from "@/hooks/use-schools";
import type { AdminSchool, SchoolAction, SchoolFilter } from "@/types/school";
import { formatDate } from "@/utils/format";

interface SchoolsTableProps {
  filter: SchoolFilter;
  onAction: (school: AdminSchool, action: SchoolAction) => void;
  onDetails: (id: string) => void;
}

/** All schools (filtered by status), with search and the actions each status allows. */
export function SchoolsTable({ filter, onAction, onDetails }: SchoolsTableProps) {
  const [search, setSearch] = useState("");
  const schools = useSchools(filter, useDebouncedValue(search.trim()));
  const title = SCHOOL_FILTERS.find((f) => f.key === filter)?.label;

  return (
    <Card>
      <CardHeader className="flex flex-row flex-wrap items-center justify-between gap-3">
        <CardTitle>{title}</CardTitle>
        <Input
          type="search"
          placeholder="Search name, School ID, city, email"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full sm:w-72"
          aria-label="Search schools"
        />
      </CardHeader>
      <CardContent>
        {schools.isPending ? (
          <InlineLoader />
        ) : schools.isError ? (
          <ErrorState error={schools.error} />
        ) : schools.data.length === 0 ? (
          <EmptyState text="No schools found." />
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>School ID</TableHead>
                <TableHead>School</TableHead>
                <TableHead>City</TableHead>
                <TableHead>Status</TableHead>
                <TableHead>Onboarding</TableHead>
                <TableHead>Registered</TableHead>
                <TableHead className="text-right">Actions</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {schools.data.map((school) => (
                <SchoolRow key={school.id} school={school} onAction={onAction} onDetails={onDetails} />
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}

function SchoolRow({ school, onAction, onDetails }: { school: AdminSchool } & Omit<SchoolsTableProps, "filter">) {
  return (
    <TableRow>
      <TableCell className="font-mono text-xs">{school.schoolId}</TableCell>
      <TableCell>
        <div className="font-medium">{school.name}</div>
        <div className="text-xs text-muted-foreground">{school.admin?.email ?? school.email}</div>
      </TableCell>
      <TableCell>{school.city ?? "-"}</TableCell>
      <TableCell>
        <StatusBadge status={school.status} />
      </TableCell>
      <TableCell>
        <OnboardingBar onboarding={school.onboarding} />
      </TableCell>
      <TableCell className="whitespace-nowrap">{formatDate(school.registeredAt)}</TableCell>
      <TableCell>
        <div className="flex justify-end gap-2">
          <Button size="sm" variant="ghost" onClick={() => onDetails(school.id)}>
            Details
          </Button>
          {(ACTIONS_FOR_STATUS[school.status] ?? []).map((action) => (
            <Button
              key={action}
              size="sm"
              variant={SCHOOL_ACTIONS[action].destructive ? "outline" : "default"}
              onClick={() => onAction(school, action)}
            >
              {SCHOOL_ACTIONS[action].button}
            </Button>
          ))}
        </div>
      </TableCell>
    </TableRow>
  );
}
