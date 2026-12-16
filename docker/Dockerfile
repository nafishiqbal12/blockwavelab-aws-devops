# syntax=docker/dockerfile:1

# ---- build: the BlockWaveLab React/Vite site (checked out into ./app by CI) ----
# slim (glibc) instead of alpine because the build uses sharp for OG images
FROM node:20-slim AS build
WORKDIR /src

COPY app/package.json app/package-lock.json ./
RUN npm ci

COPY app/ ./
ARG VITE_SUPABASE_URL=""
ARG VITE_SUPABASE_ANON_KEY=""
ENV VITE_SUPABASE_URL=$VITE_SUPABASE_URL \
    VITE_SUPABASE_ANON_KEY=$VITE_SUPABASE_ANON_KEY
RUN npm run build

# ---- runtime: nginx as a non-root user, listening on 8080 ----
FROM nginxinc/nginx-unprivileged:1.27-alpine

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/healthz || exit 1
