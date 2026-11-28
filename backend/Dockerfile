FROM node:22-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production
COPY package*.json ./
RUN npm install --omit=dev --no-audit --no-fund
COPY --chown=node:node backend ./backend
RUN mkdir -p /app/backend/data && chown node:node /app/backend/data
USER node
EXPOSE 8787
CMD ["node","backend/server.mjs"]
