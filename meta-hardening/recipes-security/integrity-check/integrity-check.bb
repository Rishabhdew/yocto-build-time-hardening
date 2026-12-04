SUMMARY = "Runtime Integrity Checker"
DESCRIPTION = "Lightweight runtime file integrity verification"
LICENSE = "MIT"

LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://integrity-check.sh"

S = "${WORKDIR}"

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${WORKDIR}/integrity-check.sh ${D}${bindir}/integrity-check
}

FILES:${PN} += "${bindir}/integrity-check"
