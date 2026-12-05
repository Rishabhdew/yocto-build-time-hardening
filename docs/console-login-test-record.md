# Console-login test record

Run this test independently on the baseline image and the rebuilt hardened image, using the same QEMU console and kernel settings. Do not infer successful authentication from \`debug-tweaks\`, an empty password field, or the presence of \`/etc/shadow\`; record an actual login attempt.

## Procedure

1. Start the selected image in QEMU using the same serial/console method for both images.
2. At the login prompt, enter username \`root\`.
3. For the baseline, test the configured baseline credentials exactly as the image presents them. Record whether a password is requested and whether login succeeds.
4. For the hardened image, enter the new lab password configured for the rebuilt image. Record whether a password is requested and whether login succeeds.
5. After a successful login, run \`id\`, \`whoami\`, and \`scripts/check-root-auth.sh\` (or the equivalent commands below) and save the output. Never record or share the password or the contents of \`/etc/shadow\`.
6. Log out and repeat once to confirm the observation.

## Results table

| Image | Password requested? | Login result | Notes |
|---|---|---|---|
| Baseline | To be measured | To be measured | Use the baseline image's actual console prompt |
| Hardened | To be measured | To be measured | Use the new configured lab password |

## Hardened-account checks

After logging in to the rebuilt hardened image as root:

\`\`\`sh
chage -l root
passwd -S root
awk -F: '$1 == "root" { split($2, a, /\$/); print "hash_id=" a[2]; if (a[3] ~ /^rounds=/) { sub(/^rounds=/, "", a[3]); print "hash_rounds=" a[3] } else { print "hash_rounds=crypt-default" } }' /etc/shadow
\`\`\`

Expected target configuration: SHA-512crypt (\`hash_id=6\`) with explicitly encoded \`hash_rounds=100000\`; minimum age 1 day, maximum age 90 days, warning age 7 days; root password state should be active (not locked). These are expected checks, not results until observed on the rebuilt guest.
