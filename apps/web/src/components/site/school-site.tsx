"use client";

import { createContext, useContext } from "react";
import { PageLoader } from "@/components/common/states";
import { useSchoolAtAddress, useSiteAddress } from "@/hooks/use-school-address";
import type { SchoolAtAddress } from "@/types/school-address";
import { SchoolNotFound } from "./school-not-found";

const SchoolSiteContext = createContext<SchoolAtAddress | null>(null);

/** The school whose address the page is opened on. Only inside <SchoolSite>. */
export function useSchoolSite(): SchoolAtAddress {
  const school = useContext(SchoolSiteContext);
  if (!school) throw new Error("useSchoolSite must be used inside <SchoolSite>");
  return school;
}

/** Resolves the school from the address in the browser's host name; shows "not found" for an unknown address. */
export function SchoolSite({ children }: { children: React.ReactNode }) {
  const address = useSiteAddress();
  const school = useSchoolAtAddress(address);

  if (address === null || (address && school.isPending)) return <PageLoader />;
  if (!address || !school.data) return <SchoolNotFound address={address} />;
  return <SchoolSiteContext.Provider value={school.data}>{children}</SchoolSiteContext.Provider>;
}
