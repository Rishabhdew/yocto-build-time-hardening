SUMMARY = "Kernel hardening startup script"
LICENSE = "MIT"

LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://99-hardening.sh"

S = "${WORKDIR}"

do_install() {

    install -d ${D}${sysconfdir}/init.d
    install -m 0755 ${WORKDIR}/99-hardening.sh \
        ${D}${sysconfdir}/init.d/99-hardening

    install -d ${D}${sysconfdir}/rcS.d

    ln -sf ../init.d/99-hardening \
        ${D}${sysconfdir}/rcS.d/S99hardening
}

FILES:${PN} += " \
    ${sysconfdir}/init.d/99-hardening \
    ${sysconfdir}/rcS.d/S99hardening \
"
