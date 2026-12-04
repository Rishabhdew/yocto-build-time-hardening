FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://login.defs"

do_install:append() {
    # Remove unnecessary SUID privileges before packaging.
    chmod u-s ${D}${bindir}/chage || true
    chmod u-s ${D}${bindir}/chfn || true
    chmod u-s ${D}${bindir}/chsh || true
    chmod u-s ${D}${bindir}/expiry || true
    chmod u-s ${D}${bindir}/newuidmap || true
    chmod u-s ${D}${bindir}/newgidmap || true
    chmod u-s ${D}${bindir}/newgrp || true

    install -m 0644 ${WORKDIR}/login.defs ${D}${sysconfdir}/login.defs
}
