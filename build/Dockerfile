ARG VERSION

# build image for monitor & wizard
FROM node:18.20.8-bookworm as builder

# build wizard
WORKDIR /usr/src/wizard
COPY wizard .
RUN rm -Rf node_modules
RUN rm -f yarn.lock
RUN yarn add react-scripts 
RUN yarn 
RUN yarn run build

# Monitor
WORKDIR /usr/src/monitor
COPY monitor .
RUN yarn --frozen-lockfile
RUN rm -Rf build && yarn run build
RUN rm -Rf node_modules
RUN yarn --production

FROM --platform=linux/amd64 gcr.io/prysmaticlabs/prysm/validator:${VERSION} as validator
FROM --platform=linux/amd64 gcr.io/prysmaticlabs/prysm/cmd/prysmctl:${VERSION} as prysmctl
 
FROM --platform=linux/amd64 node:18.20.8-bookworm

RUN apt update && \
    apt install -y \
    ca-certificates \
    jq \
    nginx \
    supervisor \
    openssl\
    && rm -rf /var/lib/apt/lists/*

WORKDIR  /usr/share/nginx
COPY files/nginx.conf files/page-locations.conf https/https.conf.template /etc/nginx/
COPY https/https-cert.sh /opt/

# copy wizard & monitor
COPY --from=builder /usr/src/wizard/build /usr/share/nginx/wizard
COPY --from=builder /usr/src/monitor/ /usr/local/monitor

COPY --from=validator /app/cmd/validator/validator /bin/validator
COPY --from=prysmctl /app/cmd/prysmctl/prysmctl /bin/prysmctl

COPY monitor/settings/defaultsettings.json /defaultsettings.json

COPY files/start.sh /scripts/start.sh
RUN chmod +x /scripts/start.sh

COPY supervisord.conf /etc/supervisord.conf

# The page's own name is the only one its https server answers to
COPY wizard/src/consts.js /tmp/consts.js
RUN HOST=$(sed -n 's#.*validator_url = "http://\([^:"]*\).*#\1#p' /tmp/consts.js) \
    && echo "${HOST}" | grep -Eq '^[a-z0-9-]+\.my\.ava\.do$' \
    && sed -i "s/@HOST@/${HOST}/g" /etc/nginx/https.conf.template \
    && rm /tmp/consts.js \
    && chmod a+x /opt/https-cert.sh && nginx -t -q

WORKDIR /
ENTRYPOINT ["supervisord", "--nodaemon", "--configuration", "/etc/supervisord.conf"]

