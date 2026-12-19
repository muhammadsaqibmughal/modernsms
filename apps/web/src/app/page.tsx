import Link from "next/link";
import { Brand } from "@/components/common/brand";
import { buttonVariants } from "@/components/ui/button";
import { ROUTES } from "@/config/routes";

export default function Home() {
  return (
    <main className="grid flex-1 place-items-center p-4">
      <div className="w-full max-w-md space-y-8 text-center">
        <Brand className="text-xl" />
        <div className="space-y-2">
          <h1 className="text-2xl font-semibold tracking-tight">School management made simple</h1>
          <p className="text-muted-foreground">Register your school, or sign in to your account.</p>
        </div>
        <div className="grid gap-3 sm:grid-cols-2">
          <Link href={ROUTES.register} className={buttonVariants({ size: "lg" })}>
            Register your school
          </Link>
          <Link href={ROUTES.login} className={buttonVariants({ size: "lg", variant: "outline" })}>
            Sign in to your school
          </Link>
        </div>
      </div>
    </main>
  );
}
