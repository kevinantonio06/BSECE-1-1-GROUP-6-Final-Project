FROM node:20-alpine
WORKDIR /app
COPY package.json server.js erpnext.js erp-setup.js ./
ENV NODE_ENV=production
EXPOSE 4000
CMD ["node", "server.js"]
