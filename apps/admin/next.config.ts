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
    // Only the Super Admin part of the API is reachable through this app.
    return [
      { source: "/api/auth/admin/:path*", destination: `${API_URL}/api/auth/admin/:path*` },
      { source: "/api/admin/:path*", destination: `${API_URL}/api/admin/:path*` },
      { source: "/api/health", destination: `${API_URL}/api/health` },
    ];
  },
};

export default nextConfig;
