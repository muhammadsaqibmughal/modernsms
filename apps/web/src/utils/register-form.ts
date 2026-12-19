import type { RegisterSchoolInput } from "@/types/auth";
import { ADDRESS_FORMAT_MESSAGE, ADDRESS_PATTERN } from "./school-address";

/** Reads the registration form; returns field errors for checks that need no server (address format, password confirmation). */
export function readRegisterForm(form: FormData): { input: RegisterSchoolInput; errors: Record<string, string> } {
  const value = (name: string) => String(form.get(name) ?? "");
  const students = value("estimatedStudents");
  const input: RegisterSchoolInput = {
    schoolName: value("schoolName"),
    slug: value("slug"),
    city: value("city"),
    address: value("address"),
    schoolPhone: value("schoolPhone"),
    estimatedStudents: students ? Number(students) : undefined,
    adminName: value("adminName"),
    adminEmail: value("adminEmail"),
    password: value("password"),
  };
  const errors: Record<string, string> = {};
  if (!ADDRESS_PATTERN.test(input.slug)) errors.slug = ADDRESS_FORMAT_MESSAGE;
  if (input.password !== value("confirmPassword")) errors.confirmPassword = "Passwords do not match.";
  return { input, errors };
}
