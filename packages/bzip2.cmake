# ------------------------------------------------------------------------------
# bzip2 - unaltered, original. Only the source code: it has no CMake build and
# is compiled by minizip-ng (see there), the only package that needs it
set(BZIP2_VER "bzip2-1.0.8")
ExternalProject_Add(bzip2
  PREFIX ${PROJECT_NAME}/bzip2
  GIT_REPOSITORY https://sourceware.org/git/bzip2.git
  GIT_TAG ${BZIP2_VER}
  GIT_PROGRESS FALSE
  CONFIGURE_COMMAND ""
  BUILD_COMMAND ""
  INSTALL_COMMAND ""
)
# Package registration
olp_package(bzip2 VERSION ${BZIP2_VER}
  KIND DEPENDENCY LICENSE bzip2-1.0.6
  URL https://sourceware.org/bzip2/
  DESCRIPTION "BZip2 compression")
