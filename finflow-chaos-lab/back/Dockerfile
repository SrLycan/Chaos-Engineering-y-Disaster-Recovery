FROM node:20-alpine

WORKDIR /app

COPY package.json ./
RUN npm install --omit=dev

COPY server.js ./

# Cliente psql + bash para poder ejecutar backup.sh / restore.sh dentro del contenedor
RUN apk add --no-cache postgresql-client bash

EXPOSE 4000

CMD ["node", "server.js"]
