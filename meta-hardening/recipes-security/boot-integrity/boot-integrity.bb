SUMMARY = "Boot-time integrity verification"
DESCRIPTION = "Runs integrity-check automatically during boot."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://boot-integrity"

S = "${WORKDIR}"

do_install() {
    install -d ${D}${sysconfdir}/init.d
    install -m 0755 ${WORKDIR}/boot-integrity \
        ${D}${sysconfdir}/init.d/boot-integrity
}

inherit update-rc.d

INITSCRIPT_NAME = "boot-integrity"
INITSCRIPT_PARAMS = "defaults 99"
