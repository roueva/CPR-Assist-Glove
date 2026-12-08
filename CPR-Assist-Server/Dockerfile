FROM node:22-bookworm-slim

# Python 3.11 + deps for scripts/parse_aed_data.py (spawned by availabilityParser.js)
# Deps come from requirements.txt, not apt, so the pinned versions are what ships.
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 python3-pip ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt ./
RUN pip3 install --no-cache-dir --break-system-packages -r requirements.txt

COPY package.json package-lock.json ./
RUN npm ci --omit=dev

COPY . .

ENV NODE_ENV=production
CMD ["node", "server.js"]
