import { Alert, AlertDescription } from "@/components/ui/alert";
import { errorMessage } from "@/utils/errors";

/** Consistent loading / error / empty states. */

export function PageLoader() {
  return (
    <div className="grid flex-1 place-items-center p-10 text-sm text-muted-foreground" role="status">
      Loading...
    </div>
  );
}

export function InlineLoader() {
  return (
    <p className="py-6 text-center text-sm text-muted-foreground" role="status">
      Loading...
    </p>
  );
}

export function EmptyState({ text }: { text: string }) {
  return <p className="py-6 text-center text-sm text-muted-foreground">{text}</p>;
}

export function ErrorState({ error }: { error: unknown }) {
  return <p className="py-6 text-center text-sm text-destructive">{errorMessage(error)}</p>;
}

export function ErrorAlert({ error }: { error: unknown }) {
  return (
    <Alert variant="destructive">
      <AlertDescription>{errorMessage(error)}</AlertDescription>
    </Alert>
  );
}
