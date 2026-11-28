FROM node:22-bookworm-slim
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY backend ./backend
EXPOSE 8787
CMD ["node","backend/server.mjs"]
