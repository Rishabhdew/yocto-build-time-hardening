FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += " \
    file://issue \
    file://sysctl.conf \
"

do_install:append() {

    # Install login banner
    install -m 0644 ${WORKDIR}/issue ${D}${sysconfdir}/issue

    # Disable core dumps
    install -d ${D}${sysconfdir}/security

    cat > ${D}${sysconfdir}/security/limits.conf << 'LIMITS_EOF'
* hard core 0
* soft core 0
LIMITS_EOF

    # Install hardened sysctl configuration
    install -m 0644 ${WORKDIR}/sysctl.conf ${D}${sysconfdir}/sysctl.conf
}
