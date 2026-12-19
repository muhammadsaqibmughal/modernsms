import type { Metadata } from "next";
import { LoginForm } from "@/components/auth/login-form";

export const metadata: Metadata = { title: "Sign in - ModernSMS" };

// Rendered in the browser only (the school comes from the host name), so opted out of instant-navigation validation.
export const instant = false;

export default function SchoolLoginPage() {
  return <LoginForm />;
}
