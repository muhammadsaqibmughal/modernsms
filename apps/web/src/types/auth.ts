export interface SchoolUser {
  kind: "school";
  id: string;
  name: string;
  email: string;
  schoolId: string;
  /** The school's web address; must match the address the app is opened on. */
  schoolAddress: string;
}

export interface LoginInput {
  email: string;
  password: string;
  /** The address the school signs in on. */
  schoolAddress: string;
}

export interface RegisterSchoolInput {
  schoolName: string;
  /** The school's web address (letters only). */
  slug: string;
  city: string;
  address?: string;
  schoolPhone: string;
  estimatedStudents?: number;
  adminName: string;
  adminEmail: string;
  password: string;
}

export interface RegisteredSchool {
  ok: true;
  schoolCode: string;
  address: string;
  hostname: string;
}
