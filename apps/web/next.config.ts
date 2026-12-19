import type { NextConfig } from "next";

// The browser talks only to the web app; /api/* is proxied to the NestJS API, so the session cookie is
// same-origin (httpOnly, SameSite=Lax) and no CORS is needed.
const API_URL = process.env.API_URL ?? "http://localhost:4000";

const nextConfig: NextConfig = {
  cacheComponents: true,
  agentRules: false,
  experimental: { agentUpgrade: false },
  partialPrefetching: true,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
  async rewrites() {
    // Only the school part of the API is reachable through this app.
    return [
      { source: "/api/auth/school/:path*", destination: `${API_URL}/api/auth/school/:path*` },
      { source: "/api/school/:path*", destination: `${API_URL}/api/school/:path*` },
      // public address checks and lookups (registration, "enter your school's address", school sign-in page)
      { source: "/api/public/schools/:path*", destination: `${API_URL}/api/public/schools/:path*` },
      { source: "/api/health", destination: `${API_URL}/api/health` },
    ];
  },
};

export default nextConfig;
