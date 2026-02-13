FROM node:20-alpine

WORKDIR /app

# Install dependencies first (cached layer)
COPY package*.json ./
RUN npm ci --omit=dev

# Copy application code
COPY . .

# Create upload directories
RUN mkdir -p public/covers public/flyers public/videos public/news

# Expose port
EXPOSE 3001

# Start server (auto-migrates on startup)
CMD ["node", "server.js"]
