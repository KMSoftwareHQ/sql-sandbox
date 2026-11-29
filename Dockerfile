# Build the static site.
FROM node:20-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Serve it with nginx. Asset paths are relative, so a reverse proxy can mount it under any subpath.
FROM nginx:1.29-alpine
# Mainline, which nginx recommends for production. 1.27 is a finished mainline whose image
# froze with openssl 3.3.3 and brotli 1.1.0 (CVE-2026-31789, CVE-2026-111497), and stable 1.28.3
# from nginx.org still carries five CRITICAL nginx CVEs (fixed in Alpine's 1.28.3-r8, which the
# official image doesn't use). The image also lags its Alpine release, so upgrade the OS
# packages at build time too. trivy, 2026-11-29: 0 CRITICAL, 0 HIGH.
RUN apk upgrade --no-cache
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
