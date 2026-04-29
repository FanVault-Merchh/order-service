# FROM node:18-alpine AS deps

# WORKDIR /app

# COPY package*.json ./

# RUN npm ci --only=production && npm cache clean --force

# FROM node:18-alpine AS runtime

# RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# WORKDIR /app

# COPY --from=deps /app/node_modules ./node_modules

# COPY --from=deps /app/package*.json ./

# COPY src/ ./src/

# RUN chown -R appuser:appgroup /app

# USER appuser

# EXPOSE 3004

# CMD ["node", "src/index.js"]
# ─────────────────────────────────────────────
# Stage 1: Install dependencies
# ─────────────────────────────────────────────
FROM node:18-alpine AS deps

WORKDIR /app

# Upgrade Alpine OS packages to fix:
# - libcrypto3/libssl3: CVE-2025-15467, CVE-2026-31789, CVE-2025-69419,
#                       CVE-2025-69421, CVE-2026-28387, CVE-2026-28388,
#                       CVE-2026-28389, CVE-2026-28390
# - musl/musl-utils:    CVE-2026-40200
# - zlib:               CVE-2026-22184
RUN apk update && apk upgrade --no-cache && rm -rf /var/cache/apk/*

COPY package*.json ./

# Install production dependencies
RUN npm install --omit=dev && npm cache clean --force

# ─────────────────────────────────────────────
# Stage 2: Runtime image
# ─────────────────────────────────────────────
FROM node:18-alpine AS runtime

# Upgrade OS packages in the runtime image too
# CRITICAL: Both stages need upgrading independently
RUN apk update && apk upgrade --no-cache && rm -rf /var/cache/apk/*

RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /app/package*.json ./
COPY src/ ./src/

RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 3004
#
CMD ["node", "src/index.js"]