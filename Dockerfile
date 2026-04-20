# ── Stage 1: Build ───────────────────────────────────────
FROM node:20-alpine AS builder
WORKDIR /app

# Install dependencies
COPY package*.json ./
RUN npm install

# Copy source and build
COPY . .
RUN npm run build --if-present

# ── Stage 2: Serve ───────────────────────────────────────
FROM nginx:alpine AS runtime
WORKDIR /usr/share/nginx/html
RUN rm -rf ./*

COPY --from=builder /app/dist ./dist-check 2>/dev/null || true
COPY --from=builder /app/build ./build-check 2>/dev/null || true
RUN if [ -d "./dist-check" ]; then \
      cp -r ./dist-check/. . && rm -rf ./dist-check ./build-check; \
    elif [ -d "./build-check" ]; then \
      cp -r ./build-check/. . && rm -rf ./dist-check ./build-check; \
    fi

RUN printf 'server {\n\
    listen 80;\n\
    root /usr/share/nginx/html;\n\
    index index.html;\n\
    location / {\n\
        try_files $uri $uri/ /index.html;\n\
    }\n\
}\n' > /etc/nginx/conf.d/default.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]