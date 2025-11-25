ARG VERSION_NODE=20

FROM node:${VERSION_NODE}-alpine

WORKDIR /app

COPY package*.json .

RUN npm install

COPY . .

ENV PORT=4000

EXPOSE $PORT

CMD [ "npm" ,"run" ,"dev" ] 

