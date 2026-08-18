FROM "quay.io/centos/centos:stream9"

RUN dnf -y --setopt="tsflags=nodocs" upgrade && \
  dnf -y --setopt="tsflags=nodocs" install wget
# https://www.redhat.com/en/blog/rhel-security-sha-1-package-signatures-distrusted-rhel-9
RUN update-crypto-policies --set DEFAULT:SHA1
RUN wget --progress=dot:giga -O bootstrap.cgi \
  https://linux.dell.com/repo/hardware/dsu/bootstrap.cgi && \
  bash bootstrap.cgi && rm -f bootstrap.cgi
RUN dnf -y install dell-system-update -y && \
  dnf clean all && dnf -y --setopt="tsflags=nodocs" upgrade && \
  dnf clean all
RUN dnf -y install srvadmin-idrac dmidecode openssl-devel && \
  dnf -y --setopt="tsflags=nodocs" --disablerepo=* \
  --enablerepo=dell-system-update_dependent upgrade
RUN dnf clean all && dnf -y --setopt="tsflags=nodocs" upgrade && \
  dnf clean all && rm -rf "/var/cache/dnf"
RUN ln -s /opt/dell/srvadmin/sbin/racadm /usr/bin/racadm