import type { Metadata } from "next";
import { LoginForm } from "@/components/auth/login-form";

export const metadata: Metadata = { title: "Sign in - ModernSMS Admin" };

export default function AdminLoginPage() {
  return <LoginForm />;
}
