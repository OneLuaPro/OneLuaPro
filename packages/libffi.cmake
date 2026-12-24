# ------------------------------------------------------------------------------
# libffi
set(LIBFFI_VER "v3.8.3-28-g9b7ab7d9")
ExternalProject_Add(libffi
  PREFIX ${PROJECT_NAME}/libffi
  GIT_REPOSITORY https://github.com/OneLuaPro/libffi.git
  # GIT_TAG "origin/master"
  GIT_TAG ${LIBFFI_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(libffi VERSION ${LIBFFI_VER}
  KIND DEPENDENCY LICENSE MIT
  URL https://github.com/OneLuaPro/libffi
  DESCRIPTION "Foreign function interface")
olp_license_files(libffi LICENSE)
