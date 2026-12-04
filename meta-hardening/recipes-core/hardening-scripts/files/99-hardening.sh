#!/bin/sh

echo "[Hardening] Applying kernel security settings..."

# Network hardening
echo 0 > /proc/sys/net/ipv4/ip_forward
echo 0 > /proc/sys/net/ipv4/conf/all/accept_redirects
echo 0 > /proc/sys/net/ipv4/conf/default/accept_redirects
echo 0 > /proc/sys/net/ipv4/conf/all/send_redirects
echo 0 > /proc/sys/net/ipv4/conf/default/send_redirects
echo 0 > /proc/sys/net/ipv4/conf/all/accept_source_route
echo 0 > /proc/sys/net/ipv4/conf/default/accept_source_route

# Kernel hardening
echo 2 > /proc/sys/kernel/kptr_restrict
echo 1 > /proc/sys/kernel/dmesg_restrict
echo 2 > /proc/sys/kernel/randomize_va_space

# Core-dump protection
echo 0 > /proc/sys/fs/suid_dumpable
echo '|/bin/false' > /proc/sys/kernel/core_pattern

exit 0
