import { SchoolSite } from "@/components/site/school-site";

/** Pages of one school, served on its own address (the proxy rewrites <address>.<root>/... here). */
export default function SchoolSiteLayout({ children }: LayoutProps<"/site">) {
  return <SchoolSite>{children}</SchoolSite>;
}
