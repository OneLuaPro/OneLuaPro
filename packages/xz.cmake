# ------------------------------------------------------------------------------
# xz - unaltered, original. Only the source code: liblzma is compiled by
# minizip-ng (see there), the only package that needs it. It is not installed on
# purpose, libtiff would find it in ONELUAPRO_BUILDROOT and depend on it
set(XZ_VER "v5.8.5")
ExternalProject_Add(xz
  PREFIX ${PROJECT_NAME}/xz
  GIT_REPOSITORY https://github.com/tukaani-project/xz.git
  GIT_TAG ${XZ_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CONFIGURE_COMMAND ""
  BUILD_COMMAND ""
  INSTALL_COMMAND ""
)
# Package registration
olp_package(xz VERSION ${XZ_VER}
  KIND DEPENDENCY LICENSE 0BSD
  URL https://github.com/tukaani-project/xz
  DESCRIPTION "LZMA and XZ compression (liblzma)")
# The other COPYING files are for the programs and scripts of xz
olp_license_files(xz COPYING.0BSD)
