export interface AdminUser {
  kind: "admin";
  id: string;
  name: string;
  email: string;
}

export interface LoginInput {
  email: string;
  password: string;
}
