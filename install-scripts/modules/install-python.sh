#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

install_packages \
    base-devel \
    openssl \
    openssl-3 \
    zlib \
    xz \
    tk \
    pyenv
install_aur pyenv-virtualenv

info "Installing Python 3.12.11 via pyenv..."
# Python 3.12's _ssl module doesn't compile against OpenSSL 4, so build it
# against Arch's openssl-3 compat package (its libssl.so.3 is in /usr/lib).
run_quiet env PKG_CONFIG_PATH=/usr/lib/openssl-3/pkgconfig \
    pyenv install 3.12.11 --skip-existing
ok "Python 3.12.11 ready"
