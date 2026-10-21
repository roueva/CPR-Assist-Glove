FROM node:22-bookworm-slim

# Python 3.11 + deps for scripts/parse_aed_data.py (spawned by availabilityParser.js)
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 python3-requests python3-psycopg2 ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --omit=dev

COPY . .

ENV NODE_ENV=production
CMD ["node", "server.js"]
