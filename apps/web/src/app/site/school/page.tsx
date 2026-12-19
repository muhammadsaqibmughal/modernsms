import type { Metadata } from "next";
import { SchoolPage } from "@/components/school/school-page";

export const metadata: Metadata = { title: "My school - ModernSMS" };

// Rendered in the browser only (depends on the address in the host name and on the session), so it is opted out
// of instant-navigation validation.
export const instant = false;

export default function Page() {
  return <SchoolPage />;
}
