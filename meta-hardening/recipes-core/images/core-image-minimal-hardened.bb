require recipes-core/images/core-image-minimal.bb

IMAGE_INSTALL:append = " shadow"

IMAGE_INSTALL:remove = "openssl-ossl-module-legacy"
BAD_RECOMMENDATIONS += "openssl-ossl-module-legacy"

# Remove development/debug image features from the hardened image
IMAGE_FEATURES:remove = "debug-tweaks"
EXTRA_IMAGE_FEATURES:remove = "debug-tweaks"
EXTRA_IMAGE_FEATURES:remove = "allow-empty-password empty-root-password"

INHERIT += "rm_work"

IMAGE_INSTALL:append = " integrity-check"
IMAGE_INSTALL += " boot-integrity"
IMAGE_INSTALL += " hardening-scripts"

# ------------------------------------------------------------
# Account hardening at final rootfs stage
# ------------------------------------------------------------

harden_rootfs_accounts() {
    passwd_file="${IMAGE_ROOTFS}${sysconfdir}/passwd"
    shadow_file="${IMAGE_ROOTFS}${sysconfdir}/shadow"

    # Lock password fields for unused system accounts.
    for user in daemon bin sys sync games lp mail news uucp proxy www-data backup list irc gnats nobody; do
        if [ -f "$shadow_file" ]; then
            sed -i -E "s#^(${user}:)([^!*:][^:]*):#\1!\2:#" "$shadow_file"
        fi
    done

    # Prevent the sync account from having a usable login shell.
    if [ -f "$passwd_file" ]; then
        sed -i -E \
            's#^(sync:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:).*#\1/sbin/nologin#' \
            "$passwd_file"
    fi
}

ROOTFS_POSTPROCESS_COMMAND += "harden_rootfs_accounts; "
# Apply password-aging values to the existing root entry as well as to
# defaults used when accounts are created. The root password hash itself
# is supplied only through the untracked, image-specific local.conf.
set_root_password_aging() {
    shadow_file="${IMAGE_ROOTFS}${sysconfdir}/shadow"
    if [ -f "$shadow_file" ]; then
        tmp_file="${shadow_file}.aging-tmp"
        awk -F: 'BEGIN { OFS = ":" } $1 == "root" { $4 = 1; $5 = 90; $6 = 7 } { print }' \
            "$shadow_file" > "$tmp_file"
        cat "$tmp_file" > "$shadow_file"
        rm -f "$tmp_file"
    fi
}

ROOTFS_POSTPROCESS_COMMAND += "set_root_password_aging; "


# Root credentials are supplied by the local build configuration, not this public layer.
inherit extrausers
