import { Card, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Brand } from "@/components/common/brand";
import { cn } from "@/lib/utils";

/** Centered card with the brand above it, shared by sign-in and registration. */
export function AuthCard({
  title,
  description,
  wide,
  children,
}: {
  title: string;
  description: string;
  wide?: boolean;
  children: React.ReactNode;
}) {
  return (
    <main className="grid flex-1 place-items-center p-4">
      <div className={cn("w-full space-y-6 py-6", wide ? "max-w-lg" : "max-w-sm")}>
        <Brand className="w-full justify-center text-lg" />
        <Card>
          <CardHeader>
            <CardTitle>{title}</CardTitle>
            <CardDescription>{description}</CardDescription>
          </CardHeader>
          {children}
        </Card>
      </div>
    </main>
  );
}
