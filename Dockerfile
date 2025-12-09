# Multi-stage Dockerfile for SKS App

# -------------------------
# Stage 1: Build backend
# -------------------------
    FROM node:20-alpine AS backend-builder
    WORKDIR /app/backend
    
    # Copy package files and install ALL dependencies (including devDeps)
    COPY sks-backend/package*.json ./
    RUN npm ci --include=dev && npm cache clean --force
    
    # Copy the entire backend source
    COPY sks-backend/ .
    
    # Build backend (dist/)
    RUN npm run build
    
    
    # -------------------------
    # Stage 2: Build frontend
    # -------------------------
    FROM node:20-alpine AS frontend-builder
    WORKDIR /app/frontend
    
    COPY sks-frontend/package*.json ./
    RUN npm ci --legacy-peer-deps && npm cache clean --force
    
    COPY sks-frontend/ .
    RUN npm run build
    
    
    # -------------------------
    # Stage 3: Runtime image
    # -------------------------
    FROM node:20-alpine AS runtime
    WORKDIR /app
    
    # Install dumb-init for proper signal handling
    RUN apk add --no-cache dumb-init
    
    # --- Backend files needed for running code + migrations ---
    COPY --from=backend-builder /app/backend/dist ./backend/dist
    COPY --from=backend-builder /app/backend/node_modules ./backend/node_modules
    COPY --from=backend-builder /app/backend/package*.json ./backend/
    COPY --from=backend-builder /app/backend/src ./backend/src
    COPY --from=backend-builder /app/backend/tsconfig.json ./backend/
    
    # --- Frontend build ---
    COPY --from=frontend-builder /app/frontend/dist ./frontend/dist
    
    # Create non-root user
    RUN addgroup -g 1001 -S nodejs && \
        adduser -S nestjs -u 1001
    
    # Fix ownership
    RUN chown -R nestjs:nodejs /app
    USER nestjs
    
    EXPOSE 3000
    
    ENTRYPOINT ["dumb-init", "--"]
    CMD ["node", "backend/dist/main.js"]
    