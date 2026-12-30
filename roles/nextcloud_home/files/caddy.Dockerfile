# Caddy with the deSEC DNS module, built with xcaddy (Caddy's documented way to add modules).
ARG CADDY_VERSION
FROM caddy:${CADDY_VERSION}-builder AS builder
ARG DESEC_VERSION
RUN xcaddy build --with github.com/caddy-dns/desec@${DESEC_VERSION}

FROM caddy:${CADDY_VERSION}
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
