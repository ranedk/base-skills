---
name: deployment
description: Deploying Nuxt applications to various hosting platforms
---

# Deployment

## Static (SPA or prerendered)

`nuxt generate` writes `.output/public/`; serve it from any static host or from the Go server. Point unknown paths at `200.html` (SPA fallback) or `404.html`. A plain `nuxt build` emits neither. Runtime config is fixed at build time in this mode.

## Node server (SSR or server routes)

```bash
nuxt build
node .output/server/index.mjs   # PORT/NITRO_PORT, HOST/NITRO_HOST
```

Set `NUXT_*` variables at runtime to override `runtimeConfig`. Nuxt 5 needs Node 22.19+ (or 24.11+), including in Docker:

```dockerfile
FROM node:24-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:24-alpine
WORKDIR /app
COPY --from=build /app/.output .output
ENV PORT=3000
EXPOSE 3000
CMD ["node", ".output/server/index.mjs"]
```

## Presets and prerender

Pick a target with `nitro.preset` or `NITRO_PRESET` (`vercel`, `netlify`, `cloudflare-pages`, ...; Vercel and Netlify are auto-detected). Full list: https://nitro.build/deploy.

Prerender settings are top-level, not under `nitro`; only `concurrency` and `failOnError` stay in `nitro.prerender`:

```ts
export default defineNuxtConfig({
  prerender: { crawlLinks: true, routes: ['/sitemap.xml'], ignore: ['/dynamic'] },
})
```
