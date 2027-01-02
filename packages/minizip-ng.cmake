# ------------------------------------------------------------------------------
# minizip-ng - zip library, static, without encryption
# Needed by luazipfile and by duckdb's excel extension: find_package(minizip-ng
# CONFIG) and target MINIZIP::minizip-ng
if(WIN32)
  # Windows 7: with the default (newest) target, minizip-ng calls CreateFile2(),
  # which Windows 7 does not have; with 0x0601 it uses CreateFileW()
  set(EXTRA_MINIZIP_DEFS "/D_WIN32_WINNT=0x0601")
else()
  set(EXTRA_MINIZIP_DEFS "")
endif()
# minizip-ng always compiles PPMd itself, and on Windows also bzip2 and liblzma if
# they are not installed. It would download them, two of them without a fixed
# version, so it gets the source code of our packages instead. Its output still
# says "Fetching bzip2 ... master", but nothing is downloaded
set(MINIZIP_NG_SOURCES "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}")
set(MINIZIP_NG_VER "4.2.2")
ExternalProject_Add(minizip-ng
  PREFIX ${PROJECT_NAME}/minizip-ng
  GIT_REPOSITORY https://github.com/zlib-ng/minizip-ng.git
  GIT_TAG ${MINIZIP_NG_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  # Install path
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"

  "-DBUILD_SHARED_LIBS=OFF"
  # No encryption, like DuckDB's own builds: duckdb-excel does not use it, and
  # luazipfile refuses encrypted entries. This also leaves out the check of hash
  # fields, which has a stack overflow in 4.2.2 (issue 1023) that a crafted .xlsx
  # file reaches through read_xlsx()
  "-DMZ_PKCRYPT=OFF"
  "-DMZ_WZAES=OFF"
  "-DMZ_OPENSSL=OFF"
  # Only without the compat layer the project gets the "-ng" suffix, i.e.
  # package minizip-ng and target MINIZIP::minizip-ng, as asked for by
  # duckdb-excel
  "-DMZ_COMPAT=OFF"
  "-DFETCHCONTENT_SOURCE_DIR_BZIP2=${MINIZIP_NG_SOURCES}/bzip2/src/bzip2"
  "-DFETCHCONTENT_SOURCE_DIR_LIBLZMA=${MINIZIP_NG_SOURCES}/xz/src/xz"
  "-DFETCHCONTENT_SOURCE_DIR_PPMD=${MINIZIP_NG_SOURCES}/ppmd/src/ppmd"
  # Never use a bzip2 or liblzma that happens to be installed on the computer
  "-DCMAKE_DISABLE_FIND_PACKAGE_BZip2=ON"
  "-DCMAKE_DISABLE_FIND_PACKAGE_LibLZMA=ON"
  # minizip-ng requires: cmake_minimum_required(VERSION 3.13)
  # -DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY} will be
  # ignored silently, therefore enforce policy CMP0091
  "-DCMAKE_POLICY_DEFAULT_CMP0091=NEW"

  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${EXTRA_MINIZIP_DEFS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(minizip-ng bzip2 ppmd xz zlib-ng zstd)
# Package registration
olp_package(minizip-ng VERSION ${MINIZIP_NG_VER}
  KIND DEPENDENCY LICENSE Zlib
  URL https://github.com/zlib-ng/minizip-ng
  DESCRIPTION "ZIP archives")
