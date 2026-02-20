FROM rockylinux/rockylinux:9-minimal as base

FROM base as download
RUN useradd -m builder
RUN microdnf install -y curl tar xz
RUN install -d -o builder /usr/src/atheme
USER builder
ARG ATHEME_URL="https://github.com/atheme/atheme/releases/download/v7.2.11/atheme-services-v7.2.11.tar.xz"
RUN curl -L "${ATHEME_URL}" | tar -xvJ -C /usr/src/atheme --strip-components 1

FROM base as build
RUN useradd -m builder
RUN microdnf install -y gcc openssl-devel
USER builder
WORKDIR /home/builder/src
COPY --chown=builder --from=download /usr/src/atheme /home/builder/src
RUN ./configure --prefix=/opt/atheme --disable-nls
RUN make
USER root
RUN make install

FROM base as runtime
RUN microdnf install -y openssl && \
    microdnf clean all
COPY --from=build /opt/atheme /opt/atheme
RUN useradd -m -d /opt/atheme/var atheme && \
    chown -R root:atheme /opt/atheme && \
    chmod -R  u=rwX,g=rX,o= /opt/atheme && \
    chown -R atheme: /opt/atheme/var
ENV PATH="${PATH}:/opt/atheme/bin"
USER atheme
WORKDIR /opt/atheme/var
VOLUME /opt/atheme/var
CMD ["/opt/atheme/bin/atheme-services", "-n", "-D", "/opt/atheme/var"]
