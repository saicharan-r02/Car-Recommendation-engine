FROM node:22-bookworm-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-venv \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install Node.js dependencies
COPY backend/package*.json ./backend/
RUN cd backend && npm ci --omit=dev

# Install Python dependencies in an isolated environment
COPY backend/requirements.txt ./backend/requirements.txt

RUN python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir --upgrade pip \
    && /opt/venv/bin/pip install --no-cache-dir -r backend/requirements.txt

ENV PATH="/opt/venv/bin:${PATH}"
ENV PYTHON=python3

# Copy backend source, database and CSV
COPY backend/ ./backend/

WORKDIR /app/backend

EXPOSE 5001

CMD ["node", "server.js"]