import type { Metadata } from "next";
import { FindSchoolForm } from "@/components/site/find-school-form";

export const metadata: Metadata = { title: "Sign in to your school - ModernSMS" };

export default function FindSchoolPage() {
  return <FindSchoolForm />;
}
