# ------------------------------------------------------------------------------
# zlib-ng - unaltered, original
set(INTEL_EXTRA_FLAGS "")
if (CMAKE_C_COMPILER_ID MATCHES "IntelLLVM")
  set(INTEL_EXTRA_FLAGS "-Wno-overriding-option")
endif()
set(ZLIB_NG_VER "2.3.3")
ExternalProject_Add(zlib-ng
  PREFIX ${PROJECT_NAME}/zlib-ng
  GIT_REPOSITORY https://github.com/zlib-ng/zlib-ng.git
  GIT_TAG ${ZLIB_NG_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DBUILD_SHARED_LIBS=OFF"
  "-DBUILD_TESTING=OFF"
  "-DZLIB_COMPAT=ON"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${INTEL_EXTRA_FLAGS}" # no IPO with IntelLLVM
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(zlib-ng VERSION ${ZLIB_NG_VER}
  KIND DEPENDENCY LICENSE Zlib
  URL https://github.com/zlib-ng/zlib-ng
  DESCRIPTION "zlib compression")
