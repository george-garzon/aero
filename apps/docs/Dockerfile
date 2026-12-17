# Aero docs site as a static nginx image, with the Flutter live previews built in.
# Build context: the repository root (the docs read registry/, packages/aero_kit and the showcase demos).
#   docker build -f apps/docs/Dockerfile -t aero-docs .
# Used by docker-compose.coolify.yml.

# ---- 1. Flutter web build of the showcase, served by the docs at /preview/ ----
FROM debian:bookworm-slim AS flutter
ARG FLUTTER_VERSION=3.44.9
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
# Pinned SDK tag from the official repository (the same version CI uses).
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" \
    FLUTTER_SUPPRESS_ANALYTICS=true \
    PUB_CACHE=/opt/pub-cache
RUN flutter config --no-analytics --enable-web && flutter precache --web

WORKDIR /src
# The pub workspace needs every member's pubspec to resolve.
COPY pubspec.yaml pubspec.lock ./
COPY packages ./packages
COPY apps/showcase ./apps/showcase
WORKDIR /src/apps/showcase
RUN flutter pub get \
 && flutter build web --release --base-href /preview/ --no-web-resources-cdn

# ---- 2. Docs site: generate, build, prerender ----
FROM node:22-bookworm-slim AS docs
ARG PNPM_VERSION=10.5.0
# Set to the public origin (e.g. https://aero.example.com) for absolute canonical URLs, sitemap and llms.txt links.
ARG SITE_ORIGIN=""
ENV SITE_ORIGIN=${SITE_ORIGIN}
RUN corepack enable && corepack prepare "pnpm@${PNPM_VERSION}" --activate

WORKDIR /src/apps/docs
COPY apps/docs/package.json apps/docs/pnpm-lock.yaml apps/docs/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

WORKDIR /src
COPY registry ./registry
COPY packages/aero_kit/lib ./packages/aero_kit/lib
COPY apps/showcase/lib ./apps/showcase/lib
COPY apps/docs ./apps/docs
COPY --from=flutter /src/apps/showcase/build/web ./apps/docs/public/preview
WORKDIR /src/apps/docs
RUN pnpm build

# ---- 3. Serve ----
FROM nginx:1.27-alpine
COPY apps/docs/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=docs /src/apps/docs/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD wget -q --spider http://127.0.0.1/ || exit 1
