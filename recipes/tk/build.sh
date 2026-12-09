PKG_CODE="SSTtk"
VERSION="8.6.17"
URL="https://prdownloads.sourceforge.net/tcl/tk${VERSION}-src.tar.gz"
SHA256="e4982df6f969c08bf9dd858a6891059b4a3f50dc6c87c10abadbbe2fc4838946"

build_tk() {
    banner "Building: tk ${VERSION}"
    local dest="${STAGING}/tk"
    rm -rf "$dest" "${WORK}/tk${VERSION}"

    ensure_deps tk

    download "${URL}" "${SOURCES}/tk${VERSION}-src.tar.gz"
    verify_sha256 "${SOURCES}/tk${VERSION}-src.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/tk${VERSION}-src.tar.gz"

    # OpenWindows can dispatch XIM instantiation callbacks through a null
    # function pointer. Keep the initial XOpenIM path and skip registration.
    patch -d "${WORK}/tk${VERSION}" -p1 < "${PACKAGES_DIR}/tk/openwindows-xim.patch" || return 1
    cd "${WORK}/tk${VERSION}/unix"

    log "  Configuring tk..."
    source_sst_cache
    ./configure \
        --prefix="${PREFIX}" \
        --host="${TARGET}" \
        --build="$(gcc -dumpmachine)" \
        --enable-threads \
        --enable-shared \
        --disable-static \
        --with-tcl="${SYSROOT}${PREFIX}/lib" \
        --with-x \
        --x-includes="${X11_INCLUDE}" \
        --x-libraries="${X11_LIB}" \
        CC="${CC}" \
        CXX="${CXX}" \
        CPPFLAGS="${COMMON_CPPFLAGS} -DSST_SOLARIS7_NO_XIM_CALLBACKS" \
        CFLAGS="${COMMON_CFLAGS}" \
        LDFLAGS="${COMMON_LDFLAGS} ${COMMON_X11_LDFLAGS}" \
        LIBS="${COMMON_LIBS}" \
        > "${LOGS}/tk-configure.log" 2>&1 \
    || { log "  tk configure FAILED:"; tail -30 "${LOGS}/tk-configure.log"; return 1; }

    log "  Building tk..."
    logged_make "${LOGS}/tk-make.log" -j1

    log "  Installing tk..."
    logged_make "${LOGS}/tk-install.log" install DESTDIR="${dest}"

    # Stage headers and libs for downstream
    cp -rP "${dest}${PREFIX}/lib"/libtk*.* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${dest}${PREFIX}/lib"/tkConfig.sh "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -r  "${dest}${PREFIX}/include"/* "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/tk"
}
