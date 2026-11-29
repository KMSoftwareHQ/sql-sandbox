# Build the static site.
FROM node:20-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Serve it with nginx. Asset paths are relative, so a reverse proxy can mount it under any subpath.
FROM nginx:1.28-alpine
# 1.27 is a finished mainline and its image froze with openssl 3.3.3 and brotli 1.1.0
# (CVE-2026-31789, CVE-2026-111497). The 1.28 image still lags its own Alpine release,
# so upgrade the OS packages at build time too.
RUN apk upgrade --no-cache
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
