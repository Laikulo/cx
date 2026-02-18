FROM rockylinux/rockylinux:9-minimal as base
RUN microdnf upgrade -y && microdnf clean all

FROM base as build 
RUN microdnf --enablerepo crb install -y make gcc automake libtool sqlite-devel autoconf libtool-ltdl-devel bison flex openssl-devel
RUN useradd -m builder
USER builder
WORKDIR /home/builder
RUN curl -L https://github.com/solanum-ircd/solanum/archive/refs/heads/main.tar.gz | tar -xz --strip-components 1
RUN ./autogen.sh
RUN ./configure --prefix /opt/solanum
RUN make
USER root
RUN make install

FROM base as runtime
RUN microdnf install -y openssl sqlite-libs && microdnf clean all
RUN useradd -d /var/lib/solanum -m solanum
COPY --from=build /opt/solanum /opt/solanum
RUN chown -R root:solanum /opt/solanum && \
    chmod u=rwX,g=rX,o= -R /opt/solanum && \
    chmod g+w /opt/solanum/logs
RUN ln -s /data/ban.db /opt/solanum/etc/ban.db && \
    rm /opt/solanum/etc/ircd.motd && \
    ln -s /conf/ircd.motd /opt/solanum/etc/ircd.motd
USER solanum
WORKDIR /opt/solanum
