# ------------------------------------------------------------------------------
# zstd - unaltered, original
set(ZSTD_VER "v1.5.7")
ExternalProject_Add(zstd
  PREFIX ${PROJECT_NAME}/zstd
  GIT_REPOSITORY https://github.com/facebook/zstd.git
  GIT_TAG ${ZSTD_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  SOURCE_SUBDIR "build/cmake"
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DZSTD_BUILD_SHARED=OFF"
  "-DCMAKE_POLICY_DEFAULT_CMP0091=NEW"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(zstd VERSION ${ZSTD_VER}
  KIND DEPENDENCY LICENSE "BSD-3-Clause OR GPL-2.0-only"
  URL https://github.com/facebook/zstd
  DESCRIPTION "Zstandard compression")
olp_license_files(zstd LICENSE)
